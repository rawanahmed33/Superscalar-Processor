
`timescale 1ns/1ps

module reservation_station_full_tb;

 reg clk = 0;
 reg reset = 1;
 always #5 clk = ~clk;

 reg insert_en = 0;
 reg [3:0] insert_op = 0;
 reg [5:0] insert_dst = 0;

 reg insert_src1_ready = 0;
 reg [31:0] insert_src1 = 0;
 reg insert_src2_ready = 0;
 reg [31:0] insert_src2 = 0;

 reg [5:0] insert_src1_tag = 0;
 reg [5:0] insert_src2_tag = 0;

 reg broadcast_en = 0;
 reg [5:0] broadcast_tag = 0;
 reg [31:0] broadcast_value = 0;

 reg issue_ready = 0;

 wire issue_valid;
 wire [1:0] issue_index;
 wire [3:0] issue_op;
 wire [5:0] issue_dst;
 wire [31:0] issue_src1, issue_src2;

 reg clear_en = 0;
 reg [1:0] clear_index = 0;

 wire full;

 reservation_station rs (
  .clk(clk),
  .reset(reset),

  .insert_en(insert_en),
  .insert_op(insert_op),
  .insert_dst(insert_dst),

  .insert_src1_ready(insert_src1_ready),
  .insert_src1(insert_src1),
  .insert_src2_ready(insert_src2_ready),
  .insert_src2(insert_src2),

  .insert_src1_tag(insert_src1_tag),
  .insert_src2_tag(insert_src2_tag),

  .broadcast_en(broadcast_en),
  .broadcast_tag(broadcast_tag),
  .broadcast_value(broadcast_value),

  .issue_ready(issue_ready),
  .issue_valid(issue_valid),
  .issue_index(issue_index),
  .issue_op(issue_op),
  .issue_dst(issue_dst),
  .issue_src1(issue_src1),
  .issue_src2(issue_src2),

  .clear_en(clear_en),
  .clear_index(clear_index),
  .full(full)
 );

 // Insert one instruction while keeping its operands unavailable.
 task insert_instruction;
  input [5:0] destination;
  begin
   @(negedge clk);
   insert_en = 1;
   insert_dst = destination;
   insert_src1_ready = 0;
   insert_src2_ready = 0;

   @(negedge clk);
   insert_en = 0;
  end
 endtask

 initial begin

  // Reset.
  #12;
  reset = 0;

  // Insert four instructions.
  insert_instruction(32);
  insert_instruction(33);
  insert_instruction(34);
  insert_instruction(35);

  #1;
  if (full)
   $display("PASS: Reservation station is full after four insertions");
  else
   $display("FAIL: Reservation station should be full");

  // Try to insert a fifth instruction.
  insert_instruction(36);

  #1;
  if (full)
   $display("PASS: Fifth instruction was rejected");
  else
   $display("FAIL: Reservation station should remain full");

  // Clear entry zero.
  @(negedge clk);
  clear_en = 1;
  clear_index = 0;

  @(negedge clk);
  clear_en = 0;

  #1;
  if (!full)
   $display("PASS: Clearing an entry makes space available");
  else
   $display("FAIL: Reservation station is still full after clearing");

  // Insert another instruction into the available space.
  insert_instruction(36);

  #1;
  if (full)
   $display("PASS: New instruction inserted into the freed entry");
  else
   $display("FAIL: Reservation station should be full again");

  $display("Reservation Station full tests completed.");
  $finish;

 end

endmodule
