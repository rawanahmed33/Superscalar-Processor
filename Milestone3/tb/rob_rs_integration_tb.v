`timescale 1ns/1ps
module integration_tb;

    reg clk = 0;
    reg reset = 1;
    always #5 clk = ~clk;

    integer errors = 0;
    reg alloc_en = 0;
    reg [5:0] alloc_arch_dst = 0;
    reg [5:0] alloc_phys_dst = 0;
    wire alloc_ready;
    wire [2:0] alloc_id;

    reg complete_en = 0;
    reg [2:0] complete_id = 0;
    reg [31:0] complete_value = 0;

    reg commit_ready = 0;
    wire commit_valid;
    wire [2:0] commit_id;
    wire [31:0] commit_value;
    wire [5:0] commit_arch_dst;
    wire [5:0] commit_phys_dst;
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
    wire rs_full;

    reg [2:0] rob_map [0:3];

    reorder_buffer rob (
        .flush(1'b0),
        .clk(clk),
        .reset(reset),
        .alloc_en(alloc_en),
        .alloc_arch_dst(alloc_arch_dst),
        .alloc_phys_dst(alloc_phys_dst),
        .alloc_ready(alloc_ready),
        .alloc_id(alloc_id),
        .complete_en(complete_en),
        .complete_id(complete_id),
        .complete_value(complete_value),
        .commit_ready(commit_ready),
        .commit_valid(commit_valid),
        .commit_id(commit_id),
        .commit_value(commit_value),
        .commit_arch_dst(commit_arch_dst),
        .commit_phys_dst(commit_phys_dst)
    );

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
        .full(rs_full)
    );

    task check;
        input condition;
        input [1023:0] message;
        begin
            if (condition)
                $display("PASS: %0s", message);
            else begin
                $display("FAIL: %0s", message);
                errors = errors + 1;
            end
        end
    endtask

    initial begin

        $display("Starting ROB + Reservation Station integration tests...");

        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 0;
        #1;

        check(alloc_ready && !commit_valid && !rs_full,
              "Both components reset correctly");

        @(negedge clk);

        alloc_en = 1;
        alloc_arch_dst = 1;
        alloc_phys_dst = 32;

        insert_en = 1;
        insert_op = 1;
        insert_dst = 32;
        insert_src1_ready = 0;
        insert_src1_tag = 10;
        insert_src2_ready = 1;
        insert_src2 = 5;

        rob_map[0] = alloc_id;

        check(alloc_id == 0,
              "First instruction receives ROB entry 0");

        @(posedge clk);
        #1;
        alloc_en = 0;
        insert_en = 0;

        @(negedge clk);

        alloc_en = 1;
        alloc_arch_dst = 2;
        alloc_phys_dst = 33;

        insert_en = 1;
        insert_op = 2;
        insert_dst = 33;
        insert_src1_ready = 1;
        insert_src1 = 7;
        insert_src2_ready = 1;
        insert_src2 = 8;

        rob_map[1] = alloc_id;

        check(alloc_id == 1,
              "Second instruction receives ROB entry 1");

        @(posedge clk);
        #1;
        alloc_en = 0;
        insert_en = 0;

        #1;

        check(issue_valid &&
              issue_index == 1 &&
              issue_dst == 33,
              "Ready younger instruction issues while older instruction waits");
      
        @(negedge clk);

        issue_ready = 1;
        complete_en = 1;
        complete_id = rob_map[issue_index];
        complete_value = 15;

        @(posedge clk);
        #1;

        issue_ready = 0;
        complete_en = 0;

        check(!commit_valid,
              "Younger completion cannot commit before older instruction");

        @(negedge clk);
        broadcast_en = 1;
        broadcast_tag = 10;
        broadcast_value = 12;

        @(posedge clk);
        #1;
        broadcast_en = 0;

        check(issue_valid &&
              issue_index == 0 &&
              issue_src1 == 12 &&
              issue_src2 == 5,
              "Broadcast wakes up older instruction correctly");

        @(negedge clk);

        issue_ready = 1;
        complete_en = 1;
        complete_id = rob_map[issue_index];
        complete_value = 17;

        @(posedge clk);
        #1;

        issue_ready = 0;
        complete_en = 0;

        check(commit_valid &&
              commit_id == 0 &&
              commit_value == 17 &&
              commit_arch_dst == 1 &&
              commit_phys_dst == 32,
              "Older instruction commits first with correct result");

        @(negedge clk);
        commit_ready = 1;

        @(posedge clk);
        #1;
        commit_ready = 0;

        check(commit_valid &&
              commit_id == 1 &&
              commit_value == 15 &&
              commit_arch_dst == 2 &&
              commit_phys_dst == 33,
              "Younger instruction commits second with correct result");

        @(negedge clk);
        commit_ready = 1;

        @(posedge clk);
        #1;
        commit_ready = 0;

        check(!commit_valid,
              "ROB is empty after both instructions commit");

        check(!issue_valid,
              "Reservation Station is empty after both instructions issue");

        $display("--------------------------------");

        if (errors == 0)
            $display("ALL INTEGRATION TESTS PASSED. Errors: 0");
        else
            $display("INTEGRATION TESTS FAILED. Errors: %0d", errors);

        $finish;
    end
endmodule
