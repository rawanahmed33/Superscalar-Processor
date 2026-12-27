`timescale 1ns/1ps
module reorder_buffer_tb;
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
    initial begin
        #12;
        reset = 0;
        #1;

        $display("Starting ROB tests...");
        alloc_en = 1;
        alloc_arch_dst = 5;
        alloc_phys_dst = 32;
        #10;
        alloc_en = 0;

        if (alloc_id != 1)
          $display("FAIL: First allocation pointer did not advance to 1");
        else
          $display("PASS: First allocation advanced tail to entry 1");
      
        alloc_en = 1;
        alloc_arch_dst = 6;
        alloc_phys_dst = 33;
        #10;
        alloc_en = 0;

        if (alloc_id != 2)
            $display("FAIL: Second allocation pointer did not advance to 2");
        else
            $display("PASS: Second allocation advanced tail to entry 2");

        complete_en = 1;
        complete_id = 1;
        complete_value = 200;
        #10;
        complete_id = 0;
        complete_value = 100;
        #10;
        complete_en = 0;
        commit_ready = 1;
        #1;

        if (commit_valid && commit_id == 0 && commit_value == 100)
            $display("PASS: Instruction 1 commits first");
        else
            $display("FAIL: Instruction 1 should commit first");

        #9;

        if (commit_valid && commit_id == 1 && commit_value == 200)
            $display("PASS: Instruction 2 commits second");
        else
            $display("FAIL: Instruction 2 should commit second");
      
        #10;
        commit_ready = 0;
        $display("ROB tests completed.");
        $finish;
    end
endmodule
