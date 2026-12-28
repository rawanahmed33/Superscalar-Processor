
`timescale 1ns/1ps

module reorder_buffer_wrap_tb;

    reg clk = 0;
    reg reset = 1;
    always #5 clk = ~clk;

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

    reorder_buffer rob (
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

    integer k;

    initial begin

        // Reset ROB.
        #12;
        reset = 0;

        // Allocate eight instructions.
        for (k = 0; k < 8; k = k + 1) begin
            @(negedge clk);
            alloc_en = 1;
            alloc_arch_dst = k;
            alloc_phys_dst = k + 32;
        end

        @(negedge clk);
        alloc_en = 0;

        // Check that the ROB is full.
        #1;
        if (!alloc_ready)
            $display("PASS: ROB is full after eight allocations");
        else
            $display("FAIL: ROB should be full");

        // Complete instruction at ROB entry 0.
        @(negedge clk);
        complete_en = 1;
        complete_id = 0;
        complete_value = 100;

        @(negedge clk);
        complete_en = 0;

        // Commit the oldest instruction.
        commit_ready = 1;

        @(negedge clk);
        commit_ready = 0;

        // Allocate another instruction.
        @(negedge clk);
        alloc_en = 1;
        alloc_arch_dst = 10;
        alloc_phys_dst = 42;

        @(negedge clk);
        alloc_en = 0;

        // Check the allocation pointer.
        #1;
        if (alloc_id == 1)
            $display("PASS: ROB tail wrapped around to entry 0 and advanced to entry 1");
        else
            $display("FAIL: Unexpected ROB tail position");

        $display("ROB circular buffer tests completed.");

        $finish;

    end

endmodule
