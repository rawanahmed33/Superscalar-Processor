`timescale 1ns/1ps
// Self-checking tests for the cases in programs/basic_tests.md
module processor_tb;
  reg clk = 0, rst = 1;
  scalar_cpu dut(.clk(clk), .rst(rst));
  always #5 clk = ~clk;

  integer n, i, cycles, stalls, flushes, errors = 0;

  function [31:0] R(input [5:0] f, input [4:0] d, s, t); R = {6'h00, s, t, d, 5'd0, f}; endfunction
  function [31:0] I(input [5:0] o, input [4:0] t, s, input [15:0] imm); I = {o, s, t, imm}; endfunction
  task emit(input [31:0] w); begin dut.imem[n] = w; n = n + 1; end endtask

  task start; begin
    rst = 1; n = 0;
    for (i = 0; i < 256; i = i + 1) begin dut.imem[i] = 32'hFC000000; dut.dmem[i] = 0; end
  end endtask

  task run; begin
    repeat (2) @(negedge clk);
    rst = 0; cycles = 0; stalls = 0; flushes = 0;
    while (!dut.halted && cycles < 500) begin
      stalls = stalls + dut.stall_load_use; flushes = flushes + dut.branch_taken;
      @(negedge clk); cycles = cycles + 1;
    end
    check("halted", dut.halted, 1);
  end endtask

  task check(input [255:0] name, input [31:0] got, exp);
    if (got !== exp) begin
      errors = errors + 1;
      $display("FAIL %0s: got %h, expected %h", name, got, exp);
    end
  endtask
  task reg_is(input [4:0] r, input [31:0] exp); check("register", dut.rf.regs[r], exp); endtask

  initial begin
    // Arithmetic, logic, signed immediates, both forwarding paths
    start;
    emit(I(6'h08, 1, 0, 16'd12));
    emit(I(6'h08, 2, 0, -16'sd5));
    emit(R(6'h20, 3, 1, 2));     // 7
    emit(R(6'h22, 4, 1, 3));     // 5
    emit(R(6'h24, 5, 1, 3));
    emit(R(6'h25, 6, 1, 3));
    emit(R(6'h26, 7, 1, 3));
    emit(I(6'h08, 8, 0, 16'd1));
    emit(I(6'h08, 8, 8, 16'd1));
    emit(R(6'h20, 8, 8, 8));     // newest value must win: 4
    run;
    reg_is(3, 7); reg_is(4, 5); reg_is(5, 4); reg_is(6, 15); reg_is(7, 11); reg_is(8, 4);
    check("no stalls", stalls, 0);
    check("cycle count", cycles, 15);

    // Store/load and load-use stall
    start;
    emit(I(6'h08, 1, 0, 16'd99));
    emit(I(6'h2B, 1, 0, 16'd8));
    emit(I(6'h23, 2, 0, 16'd8));
    emit(R(6'h20, 3, 2, 2));        // load-use
    emit(I(6'h23, 4, 0, 16'd8));
    emit(I(6'h2B, 4, 0, 16'd12));   // load-use on store data
    emit(I(6'h23, 5, 0, 16'd12));
    run;
    reg_is(2, 99); reg_is(3, 198); reg_is(5, 99);
    check("dmem[3]", dut.dmem[3], 99);
    check("load-use stalls", stalls, 2);

    // Taken and not-taken branches
    start;
    emit(I(6'h08, 1, 0, 16'd1));
    emit(I(6'h04, 1, 1, 16'd2));    // taken
    emit(I(6'h08, 2, 0, 16'd50));   // flushed
    emit(I(6'h2B, 1, 0, 16'd0));    // flushed
    emit(I(6'h04, 0, 1, 16'd1));    // not taken
    emit(I(6'h08, 3, 0, 16'd7));
    run;
    reg_is(2, 0); reg_is(3, 7);
    check("no flushed store", dut.dmem[0], 0);
    check("taken branches", flushes, 1);

    // Backward branch loop
    start;
    dut.dmem[0] = 3;
    emit(I(6'h23, 1, 0, 16'd0));
    emit(I(6'h04, 0, 1, 16'd3));    // exit when r1 == 0
    emit(I(6'h08, 2, 2, 16'd10));
    emit(I(6'h08, 1, 1, -16'sd1));
    emit(I(6'h04, 0, 0, -16'sd4));
    run;
    reg_is(1, 0); reg_is(2, 30);

    // R0 stays zero; nothing after HALT takes effect
    start;
    emit(I(6'h08, 0, 0, 16'd5));
    emit(R(6'h20, 1, 0, 0));
    emit(32'hFC000000);
    emit(I(6'h08, 2, 0, 16'd9));
    emit(I(6'h2B, 2, 0, 16'd0));
    run;
    reg_is(0, 0); reg_is(1, 0); reg_is(2, 0);

    // HALT on a wrong path must be ignored
    start;
    emit(I(6'h04, 0, 0, 16'd1));
    emit(32'hFC000000);
    emit(I(6'h08, 1, 0, 16'd4));
    run;
    reg_is(1, 4);

    if (errors == 0) $display("ALL TESTS PASSED");
    else $display("%0d CHECK(S) FAILED", errors);
    $finish;
  end
endmodule
