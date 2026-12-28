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
    wire [31:0] issue_src1, issue_src2;

    reg clear_en = 0;
    reg [1:0] clear_index = 0;
    wire full;

    integer errors = 0;
    integer i;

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

    task check;
        input condition;
        input [255:0] message;
        begin
            if (condition)
                $display("PASS: %0s", message);
            else begin
                $display("FAIL: %0s", message);
                errors = errors + 1;
            end
        end
    endtask

    task insert_instruction;
        input [3:0] op_in;
        input [5:0] dst_in;
        input ready1;
        input [31:0] value1;
        input [5:0] tag1;
        input ready2;
        input [31:0] value2;
        input [5:0] tag2;
        begin
            @(negedge clk);
            insert_en = 1;
            insert_op = op_in;
            insert_dst = dst_in;
            insert_src1_ready = ready1;
            insert_src1 = value1;
            insert_src1_tag = tag1;
            insert_src2_ready = ready2;
            insert_src2 = value2;
            insert_src2_tag = tag2;

            @(posedge clk);
            #1;
            insert_en = 0;
        end
    endtask

    task broadcast;
        input [5:0] tag_in;
        input [31:0] value_in;
        begin
            @(negedge clk);
            broadcast_en = 1;
            broadcast_tag = tag_in;
            broadcast_value = value_in;

            @(posedge clk);
            #1;
            broadcast_en = 0;
        end
    endtask

    task consume_instruction;
        begin
            @(negedge clk);
            issue_ready = 1;

            @(posedge clk);
            #1;
            issue_ready = 0;
        end
    endtask

    task clear_entry;
        input [1:0] index_in;
        begin
            @(negedge clk);
            clear_en = 1;
            clear_index = index_in;

            @(posedge clk);
            #1;
            clear_en = 0;
        end
    endtask

    initial begin
        $display("Starting Reservation Station tests...");
        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 0;
        #1;

        check(!full && !issue_valid, "Reset clears the station");
        insert_instruction(1, 10, 1, 11, 0, 1, 22, 0);
        #1;

        check(issue_valid &&
              issue_dst == 10 &&
              issue_src1 == 11 &&
              issue_src2 == 22,
              "Both ready operands are accepted at insertion");

        consume_instruction();
        #1;
        check(!issue_valid, "Issued instruction is removed");
        insert_instruction(2, 20, 0, 0, 40, 0, 0, 41);
        #1;

        check(!issue_valid, "Instruction waits for both operands");

        broadcast(40, 100);
        #1;
        check(!issue_valid, "Instruction still waits for second operand");

        broadcast(41, 200);
        #1;

        check(issue_valid &&
              issue_dst == 20 &&
              issue_src1 == 100 &&
              issue_src2 == 200,
              "Two broadcasts wake up both operands");

        consume_instruction();
        insert_instruction(3, 30, 1, 5, 0, 1, 6, 0);
        insert_instruction(4, 40, 1, 7, 0, 1, 8, 0);
        #1;

        check(issue_valid && issue_index == 0 && issue_dst == 30,
              "Lowest-index ready instruction is selected first");

        consume_instruction();
        #1;

        check(issue_valid && issue_index == 1 && issue_dst == 40,
              "Next ready instruction is selected after the first");

        consume_instruction();

        for (i = 0; i < 4; i = i + 1)
            insert_instruction(1, 50+i, 0, 0, 10+i, 0, 0, 20+i);

        #1;
        check(full, "Station becomes full after four insertions");
        insert_instruction(1, 59, 1, 1, 0, 1, 2, 0);
        #1;

        check(full && !issue_valid,
              "Insertion is rejected when the station is full");
        clear_entry(1);
        #1;

        check(rs.valid[1] == 0 && !full,
              "Clearing entry 1 makes space available");

        insert_instruction(2, 57, 1, 123, 0, 1, 456, 0);
        #1;

        check(rs.valid[1] == 1 &&
              rs.dst[1] == 57,
              "New instruction is inserted into cleared entry");

        check(issue_valid &&
              issue_index == 1 &&
              issue_dst == 57,
              "New instruction can be issued from cleared entry");

        @(negedge clk);
        reset = 1;
        @(posedge clk);
        #1;
        reset = 0;
        #1;

        check(!full && !issue_valid,
              "Reset clears all reservation station entries");

        $display("--------------------------------");

        if (errors == 0)
            $display("ALL TESTS PASSED. Errors: 0");
        else
            $display("TESTS FAILED. Errors: %0d", errors);

        $finish;
    end

endmodule
