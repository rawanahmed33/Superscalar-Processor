`timescale 1ns/1ps
// Superscalar & VLIW Sheet, question 2: the 8-instruction renaming program.
// R0 is hardwired to zero in our ISA, so the sheet's R0 is written as R9 here.
module renaming_program_tb;
  reg clk = 0, reset = 1;
  always #5 clk = ~clk;

  reg in_valid = 0, use_imm = 0;
  reg [31:0] pc = 0, imm = 0;
  reg [3:0] op = 0;
  reg [4:0] rs = 0, rt = 0, rd = 0;
  wire in_ready, commit, flush;
  wire [4:0] commit_rd;
  wire [31:0] commit_value, redirect_pc;

  policy_c_core dut(.clk(clk), .reset(reset), .in_valid(in_valid), .in_ready(in_ready),
    .pc(pc), .op(op), .rs(rs), .rt(rt), .rd(rd), .use_imm(use_imm), .imm(imm),
    .commit(commit), .commit_rd(commit_rd), .commit_value(commit_value),
    .flush(flush), .redirect_pc(redirect_pc));

  reg [5:0] src1 [1:8], src2 [1:8], dest [1:8];
  integer errors = 0, committed = 0, k = 0;

  always @(posedge clk) if (!reset && commit) committed = committed + 1;

  // Rename one instruction and record the physical registers it was given
  task send(input [3:0] o, input [4:0] d, input [4:0] s, input [4:0] t,
            input ui, input [31:0] value);
    begin
      @(negedge clk);
      k = k + 1;
      in_valid = 1; op = o; rd = d; rs = s; rt = t; use_imm = ui; imm = value; pc = k - 1;
      #1;
      while (!in_ready) begin @(negedge clk); #1; end
      src1[k] = dut.ps; src2[k] = ui ? 6'd0 : dut.pt; dest[k] = dut.new_tag;
      if (ui) $display("I%0d: R%0d <- R%0d, #%0d   becomes  P%0d <- P%0d, #%0d",
                       k, d, s, value, dest[k], src1[k], value);
      else    $display("I%0d: R%0d <- R%0d, R%0d    becomes  P%0d <- P%0d, P%0d",
                       k, d, s, t, dest[k], src1[k], src2[k]);
    end
  endtask

  task check(input ok, input [8*60-1:0] message);
    begin
      if (ok) $display("PASS: %0s", message);
      else begin $display("FAIL: %0s", message); errors = errors + 1; end
    end
  endtask

  function [31:0] value_of(input [4:0] r);
    value_of = dut.prf.data[dut.rat.committed[r]];
  endfunction

  initial begin
    repeat (3) @(negedge clk);
    reset = 0;
    // starting values
    dut.prf.data[1] = 10; dut.prf.data[2] = 3; dut.prf.data[3] = 4;
    dut.prf.data[9] = 100; dut.prf.data[10] = 5;

    //    op    rd  rs  rt  use_imm imm        (0 = ADD, 5 = MUL)
    send(4'd0,   5,  1,  0, 1,  3);
    send(4'd0,   7,  5,  0, 1,  1);
    send(4'd0,   8,  9,  7, 0,  0);
    send(4'd5,   7,  3,  0, 1,  2);
    send(4'd0,  11,  1,  0, 1,  7);
    send(4'd0,  12, 11, 10, 0,  0);
    send(4'd0,   6, 12,  7, 0,  0);
    send(4'd0,   9,  2,  0, 1, 66);
    @(negedge clk) in_valid = 0;
    repeat (30) @(negedge clk);

    check(committed == 8, "all 8 instructions committed");
    check(src1[2] == dest[1] && src2[3] == dest[2] && src1[6] == dest[5] &&
          src1[7] == dest[6] && src2[7] == dest[4], "RAW dependencies are kept");
    check(dest[4] != dest[2], "WAW on R7 (I2, I4) removed");
    check(dest[4] != src2[3], "WAR on R7 (I3, I4) removed");
    check(dest[8] != src1[3], "WAR on R0/R9 (I3, I8) removed");
    check(value_of(5) == 13 && value_of(8) == 114 && value_of(7) == 8 &&
          value_of(11) == 17 && value_of(12) == 22 && value_of(6) == 30 &&
          value_of(9) == 69, "final register values are correct");
    if (errors == 0) $display("RENAMING PROGRAM TEST PASSED");
    else $display("TEST FAILED: %0d errors", errors);
    $finish;
  end
endmodule
