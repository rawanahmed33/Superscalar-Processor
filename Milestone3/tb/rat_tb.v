`timescale 1ns/1ps
module rat_tb;
  reg clk = 0, reset = 1, flush = 0;
  always #5 clk = ~clk;
  reg [4:0] rs1 = 0, rt1 = 0, rd1 = 0, rs2 = 0, rt2 = 0, rd2 = 0, crd1 = 0, crd2 = 0;
  reg en1 = 0, en2 = 0, ce1 = 0, ce2 = 0;
  reg [5:0] n1 = 0, n2 = 0, ct1 = 0, ct2 = 0;
  wire [5:0] ps1, pt1, ps2, pt2, o1, o2;
  integer errors = 0;

  register_alias_table dut(.clk(clk), .reset(reset), .flush(flush),
    .rs1(rs1), .rt1(rt1), .rd1(rd1), .rename_en1(en1), .new_tag1(n1),
    .rs2(rs2), .rt2(rt2), .rd2(rd2), .rename_en2(en2), .new_tag2(n2),
    .ps1(ps1), .pt1(pt1), .ps2(ps2), .pt2(pt2), .old_tag1(o1), .old_tag2(o2),
    .commit_en1(ce1), .commit_en2(ce2), .commit_rd1(crd1), .commit_rd2(crd2),
    .commit_tag1(ct1), .commit_tag2(ct2));

  task check(input ok, input [255:0] name);
    begin
      if (ok) $display("PASS: %0s", name);
      else begin $display("FAIL: %0s", name); errors = errors + 1; end
    end
  endtask

  initial begin
    @(negedge clk); reset = 0;
    // ADD R1,R2,R3  and  SUB R4,R1,R5 in the same cycle
    rd1 = 1; rs1 = 2; rt1 = 3; en1 = 1; n1 = 32;
    rd2 = 4; rs2 = 1; rt2 = 5; en2 = 1; n2 = 33; #1;
    check(ps1 == 2 && pt1 == 3 && o1 == 1, "instruction 1 renamed");
    check(ps2 == 32 && pt2 == 5 && o2 == 4, "RAW inside the pair");
    // two writes to R1 in the same cycle
    @(negedge clk); rd1 = 1; n1 = 34; rd2 = 1; rs2 = 4; n2 = 35; #1;
    check(o1 == 32 && o2 == 34 && ps2 == 33, "WAW inside the pair");
    @(negedge clk); en1 = 0; en2 = 0; rs1 = 1; rt1 = 4; #1;
    check(ps1 == 35 && pt1 == 33, "younger write wins");
    // the first two instructions commit while a flush happens
    ce1 = 1; crd1 = 1; ct1 = 32; ce2 = 1; crd2 = 4; ct2 = 33; flush = 1;
    @(negedge clk); ce1 = 0; ce2 = 0; flush = 0; #1;
    check(ps1 == 32 && pt1 == 33, "flush restores committed map");
    rd1 = 0; en1 = 1; n1 = 40;
    @(negedge clk); en1 = 0; rs1 = 0; #1;
    check(ps1 == 0, "R0 is never renamed");
    $display("Errors: %0d", errors);
    $finish;
  end
endmodule
