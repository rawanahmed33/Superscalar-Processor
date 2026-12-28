
`timescale 1ns/1ps

module flush_recovery_tb;

  reg clk, reset, flush;

  // Free List signals
  reg alloc_en, alloc_en2;
  wire alloc_valid, alloc_valid2;
  wire [5:0] alloc_tag, alloc_tag2;

  reg free_en, free_en2;
  reg [5:0] free_tag, free_tag2;
  reg [5:0] used_tag, used_tag2;

  // RAT signals
  reg [4:0] rs1, rt1, rd1;
  reg rename_en1;
  reg [5:0] new_tag1;

  reg [4:0] rs2, rt2, rd2;
  reg rename_en2;
  reg [5:0] new_tag2;

  wire [5:0] ps1, pt1, ps2, pt2;
  wire [5:0] old_tag1, old_tag2;

  reg commit_en1, commit_en2;
  reg [4:0] commit_rd1, commit_rd2;
  reg [5:0] commit_tag1, commit_tag2;

  integer errors;

  // Free List
  free_list FL (
    .clk(clk),
    .reset(reset),
    .alloc_en(alloc_en),
    .alloc_en2(alloc_en2),
    .alloc_valid(alloc_valid),
    .alloc_valid2(alloc_valid2),
    .alloc_tag(alloc_tag),
    .alloc_tag2(alloc_tag2),
    .free_en(free_en),
    .free_en2(free_en2),
    .free_tag(free_tag),
    .free_tag2(free_tag2),
    .used_tag(used_tag),
    .used_tag2(used_tag2),
    .flush(flush)
  );

  // Register Alias Table
  register_alias_table RAT (
    .clk(clk),
    .reset(reset),
    .flush(flush),

    .rs1(rs1),
    .rt1(rt1),
    .rd1(rd1),
    .rename_en1(rename_en1),
    .new_tag1(new_tag1),

    .rs2(rs2),
    .rt2(rt2),
    .rd2(rd2),
    .rename_en2(rename_en2),
    .new_tag2(new_tag2),

    .ps1(ps1),
    .pt1(pt1),
    .ps2(ps2),
    .pt2(pt2),
    .old_tag1(old_tag1),
    .old_tag2(old_tag2),

    .commit_en1(commit_en1),
    .commit_en2(commit_en2),
    .commit_rd1(commit_rd1),
    .commit_rd2(commit_rd2),
    .commit_tag1(commit_tag1),
    .commit_tag2(commit_tag2)
  );

  // Clock
  always #5 clk = ~clk;

  // Check task
  task check;
    input condition;
    input [8*100-1:0] message;
    begin
      if (condition) begin
        $display("PASS: %0s", message);
      end else begin
        $display("FAIL: %0s", message);
        errors = errors + 1;
      end
    end
  endtask

  initial begin

    clk = 0;
    reset = 1;
    flush = 0;
    errors = 0;

    alloc_en = 0;
    alloc_en2 = 0;

    free_en = 0;
    free_en2 = 0;
    free_tag = 0;
    free_tag2 = 0;
    used_tag = 0;
    used_tag2 = 0;

    rs1 = 1;
    rt1 = 2;
    rd1 = 1;
    rename_en1 = 0;
    new_tag1 = 0;

    rs2 = 1;
    rt2 = 2;
    rd2 = 2;
    rename_en2 = 0;
    new_tag2 = 0;

    commit_en1 = 0;
    commit_en2 = 0;
    commit_rd1 = 0;
    commit_rd2 = 0;
    commit_tag1 = 0;
    commit_tag2 = 0;

    // =================================
    // TEST 1: RESET
    // =================================

    repeat (2) @(posedge clk);
    #1;
    reset = 0;

    check(ps1 == 1, "R1 initially maps to P1");
    check(ps2 == 1, "R1 initially maps to P1 for instruction 2");

    check(alloc_valid && alloc_tag == 32,
          "First free physical register is P32");

    // =================================
    // TEST 2: COMMIT R1 -> P32
    // =================================

    @(negedge clk);

    alloc_en = 1;
    rename_en1 = 1;
    new_tag1 = 32;

    @(posedge clk);
    #1;

    alloc_en = 0;
    rename_en1 = 0;

    // Commit R1 -> P32.
    // P1 is returned to the free list.
    @(negedge clk);

    commit_en1 = 1;
    commit_rd1 = 1;
    commit_tag1 = 32;

    free_en = 1;
    free_tag = 1;
    used_tag = 32;

    @(posedge clk);
    #1;

    commit_en1 = 0;
    free_en = 0;

    check(ps1 == 32,
          "Committed mapping: R1 maps to P32");

    check(alloc_valid && alloc_tag == 1,
          "Old physical register P1 returned to the free list");

    // =================================
    // TEST 3: SPECULATIVE RENAME
    // R1 -> P1
    // =================================

    @(negedge clk);

    alloc_en = 1;
    rename_en1 = 1;
    new_tag1 = alloc_tag;

    @(posedge clk);
    #1;

    alloc_en = 0;
    rename_en1 = 0;

    check(ps1 == 1,
          "Speculative rename changes R1 to P1");

    check(alloc_valid && alloc_tag == 33,
          "P1 allocated and P33 is now the next free register");

    // =================================
    // TEST 4: FLUSH RECOVERY
    // =================================

    @(negedge clk);

    flush = 1;

    @(posedge clk);
    #1;

    flush = 0;

    check(ps1 == 32,
          "Flush restores committed R1 mapping to P32");

    check(alloc_valid && alloc_tag == 1,
          "Flush restores P1 to the free list");

    // =================================
    // TEST 5: ALLOCATION AFTER FLUSH
    // =================================

    @(negedge clk);

    alloc_en = 1;

    @(posedge clk);
    #1;

    alloc_en = 0;

    check(alloc_valid && alloc_tag == 33,
          "P1 allocated again and P33 is the next free register");

    // =================================
    // FINAL RESULTS
    // =================================

    $display("");
    $display("======================================");

    if (errors == 0)
      $display("ALL FLUSH RECOVERY TESTS PASSED!");
    else
      $display("TESTS FAILED: %0d errors", errors);

    $display("======================================");

    $finish;

  end

endmodule
