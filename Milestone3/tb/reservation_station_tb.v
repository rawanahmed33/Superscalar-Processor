`timescale 1ns/1ps
module reservation_station_tb;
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
    wire [31:0] issue_src1;
    wire [31:0] issue_src2;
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

    initial begin
        #12;
        reset = 0;
        #1;

        $display("Starting Reservation Station tests...");
        insert_en = 1;
        insert_op = 4'd1;
        insert_dst = 35;

        insert_src1_ready = 1;
        insert_src1 = 10;
        insert_src1_tag = 32;

        insert_src2_ready = 0;
        insert_src2 = 0;
        insert_src2_tag = 33;

        #10;
        insert_en = 0;
        $display("Instruction inserted into reservation station.");
        #1;

        if (!issue_valid)
            $display("PASS: Instruction waits for missing operand");
        else
            $display("FAIL: Instruction issued before operand was ready");
      
        broadcast_en = 1;
        broadcast_tag = 33;
        broadcast_value = 20;

        #10;
        broadcast_en = 0;
        #1;

        if (issue_valid &&
            issue_dst == 35 &&
            issue_src1 == 10 &&
            issue_src2 == 20)
            $display("PASS: Broadcast wakes up instruction correctly");
        else
            $display("FAIL: Operand wakeup failed");

        issue_ready = 1;
        #10;
        issue_ready = 0;
        #1;
        if (!issue_valid)
            $display("PASS: Issued instruction was removed");
        else
            $display("FAIL: Issued instruction was not removed");

        $display("Reservation Station tests completed.");
        $finish;
    end
endmodule
