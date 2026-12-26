`timescale 1ns/1ps
module processor_tb;
  reg clk=0, rst=1;
  scalar_cpu dut(.clk(clk), .rst(rst));
  always #5 clk=~clk;
  initial begin
    repeat(2) @(posedge clk); rst=0;
    repeat(30) @(posedge clk);
    $display("Milestone 1 scaffold test completed; inspect waveforms and add assertions.");
    $finish;
  end
endmodule
