`timescale 1ns/1ps
module free_list_tb;
  reg clk = 0, reset = 1;
  always #5 clk = ~clk;
  reg a1 = 0, a2 = 0, f1 = 0, f2 = 0;
  reg [5:0] t1 = 0, t2 = 0, u1 = 0, u2 = 0;
  reg flush = 0;
  wire v1, v2;
  wire [5:0] n1, n2;
  integer errors = 0, i;

  free_list dut(.clk(clk), .reset(reset),
    .alloc_en(a1), .alloc_en2(a2), .alloc_valid(v1), .alloc_valid2(v2),
    .alloc_tag(n1), .alloc_tag2(n2),
    .free_en(f1), .free_en2(f2), .free_tag(t1), .free_tag2(t2),
    .used_tag(u1), .used_tag2(u2), .flush(flush));

  task check(input ok, input [255:0] name);
    begin
      if (ok) $display("PASS: %0s", name);
      else begin $display("FAIL: %0s", name); errors = errors + 1; end
    end
  endtask

  // one clock cycle; inputs change on the falling edge
  task tick; begin @(negedge clk); end endtask

  initial begin
    tick; reset = 0;
    check(v1 && v2 && n1 == 32 && n2 == 33, "first pair is P32 P33");
    a1 = 1; a2 = 1; tick;
    check(n1 == 34 && n2 == 35, "next pair is P34 P35");
    for (i = 0; i < 15; i = i + 1) tick;
    a1 = 0; a2 = 0;
    check(!v1 && !v2, "empty after 32 allocations");
    f1 = 1; t1 = 0; tick;
    check(!v1, "P0 is never freed");
    t1 = 5; tick; f1 = 0;
    check(v1 && n1 == 5 && !v2, "P5 is recycled, only one free");
    f1 = 1; t1 = 40; f2 = 1; t2 = 7; a1 = 1; tick;
    a1 = 0; f1 = 0; f2 = 0;
    check(v1 && v2 && n1 == 7 && n2 == 40, "allocate and free in same cycle");
    reset = 1; tick; reset = 0;
    check(n1 == 32 && n2 == 33, "reset restores the list");
    // allocate P32 P33, commit only P32 (old register P1), then flush
    a1 = 1; a2 = 1; tick; a1 = 0; a2 = 0;
    f1 = 1; t1 = 1; u1 = 32; tick; f1 = 0;
    flush = 1; tick; flush = 0;
    check(n1 == 1 && n2 == 33, "flush recovery works");
    $display("Errors: %0d", errors);
    $finish;
  end
endmodule
