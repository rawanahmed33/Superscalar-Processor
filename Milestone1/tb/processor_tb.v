`timescale 1ns/1ps

module processor_tb;
  reg clk = 0;
  reg rst = 1;

  scalar_cpu dut(.clk(clk), .rst(rst));

  always #5 clk = ~clk;

  // Helper encoders
  function [31:0] R_TYPE(input [4:0] rs, input [4:0] rt, input [4:0] rd, input [5:0] funct);
    R_TYPE = {6'h00, rs, rt, rd, 5'd0, funct};
  endfunction

  function [31:0] I_TYPE(input [5:0] op, input [4:0] rs, input [4:0] rt, input [15:0] imm);
    I_TYPE = {op, rs, rt, imm};
  endfunction

  integer i;
  initial begin
    // Clear memories
    for (i = 0; i < 256; i = i + 1) begin
      dut.imem[i] = 32'd0;
      dut.dmem[i] = 32'd0;
    end

    // Program testing:
    // 0: ADDI r1, r0, 5        (r1 = 5)
    // 1: ADDI r2, r0, 10       (r2 = 10)
    // 2: ADD  r3, r1, r2       (EX/MEM forwarding -> r3 = 15)
    // 3: SW   r3, 0(r0)        (dmem[0] = 15)
    // 4: LW   r4, 0(r0)        (r4 = 15)
    // 5: ADD  r5, r4, r1       (load-use stall -> r5 = 20)
    // 6: ADDI r0, r0, 99       (x0 stays 0)
    // 7: BEQ  r1, r1, +1       (taken, skips index 8)
    // 8: ADDI r6, r0, 77       (flushed!)
    // 9: ADDI r6, r0, 42       (r6 = 42)
    // 10: HALT

    dut.imem[0]  = I_TYPE(6'h08, 5'd0, 5'd1, 16'd5);
    dut.imem[1]  = I_TYPE(6'h08, 5'd0, 5'd2, 16'd10);
    dut.imem[2]  = R_TYPE(5'd1,  5'd2, 5'd3, 6'h20);
    dut.imem[3]  = I_TYPE(6'h2b, 5'd0, 5'd3, 16'd0);
    dut.imem[4]  = I_TYPE(6'h23, 5'd0, 5'd4, 16'd0);
    dut.imem[5]  = R_TYPE(5'd4,  5'd1, 5'd5, 6'h20);
    dut.imem[6]  = I_TYPE(6'h08, 5'd0, 5'd0, 16'd99);
    dut.imem[7]  = I_TYPE(6'h04, 5'd1, 5'd1, 16'd1);
    dut.imem[8]  = I_TYPE(6'h08, 5'd0, 5'd6, 16'd77);
    dut.imem[9]  = I_TYPE(6'h08, 5'd0, 5'd6, 16'd42);
    dut.imem[10] = 32'hFC000000; // HALT

    #12 rst = 0;

    // Wait for halt or timeout
    repeat (40) @(posedge clk);

    $display("---- RESULTS ----");
    $display("halted = %b", dut.halted);
    $display("r0 = %0d (expected 0)",  dut.rf.regs[0]);
    $display("r1 = %0d (expected 5)",  dut.rf.regs[1]);
    $display("r2 = %0d (expected 10)", dut.rf.regs[2]);
    $display("r3 = %0d (expected 15)", dut.rf.regs[3]);
    $display("r4 = %0d (expected 15)", dut.rf.regs[4]);
    $display("r5 = %0d (expected 20)", dut.rf.regs[5]);
    $display("r6 = %0d (expected 42)", dut.rf.regs[6]);
    $display("dmem[0] = %0d (expected 15)", dut.dmem[0]);
    $finish;
  end
endmodule
