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

    integer errors = 0;
    integer i;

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

    task allocate_entry;
        input [5:0] arch;
        input [5:0] phys;
        begin
            @(negedge clk);
            alloc_en = 1;
            alloc_arch_dst = arch;
            alloc_phys_dst = phys;
            @(posedge clk);
            #1;
            alloc_en = 0;
        end
    endtask

    task complete_entry;
        input [2:0] id;
        input [31:0] val;
        begin
            @(negedge clk);
            complete_en = 1;
            complete_id = id;
            complete_value = val;
            @(posedge clk);
            #1;
            complete_en = 0;
        end
    endtask

    task commit_entry;
        begin
            @(negedge clk);
            commit_ready = 1;
            @(posedge clk);
            #1;
            commit_ready = 0;
        end
    endtask

    initial begin

        $display("Starting ROB tests...");

        // TEST 1: Reset
        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 0;
        #1;

        check(alloc_ready && !commit_valid && alloc_id == 0,
              "Reset initializes ROB correctly");

        allocate_entry(5, 32);

        check(alloc_id == 1,
              "First allocation advances tail to entry 1");

        allocate_entry(6, 33);

        check(alloc_id == 2,
              "Second allocation advances tail to entry 2");

        complete_entry(1, 200);

        check(!commit_valid,
              "Younger instruction cannot commit before older instruction");

        complete_entry(0, 100);

        check(commit_valid &&
              commit_id == 0 &&
              commit_value == 100 &&
              commit_arch_dst == 5 &&
              commit_phys_dst == 32,
              "Older instruction becomes ready to commit with correct data");

        commit_entry();

        check(commit_valid &&
              commit_id == 1 &&
              commit_value == 200 &&
              commit_arch_dst == 6 &&
              commit_phys_dst == 33,
              "Younger instruction commits second with correct data");

        commit_entry();

        check(!commit_valid,
              "ROB becomes empty after both commits");

        for (i = 0; i < 8; i = i + 1)
            allocate_entry(10+i, 40+i);

        check(!alloc_ready,
              "ROB becomes full after eight allocations");

        @(negedge clk);
        alloc_en = 1;
        alloc_arch_dst = 25;
        alloc_phys_dst = 55;

        @(posedge clk);
        #1;
        alloc_en = 0;

        check(!alloc_ready && alloc_id == 2,
              "Allocation is rejected when ROB is full");

        complete_entry(2, 999);

        check(commit_valid &&
              commit_id == 2 &&
              commit_value == 999,
              "Completed head entry becomes ready to commit");

        commit_entry();

        check(alloc_ready && alloc_id == 2,
              "Commit frees an entry and allows allocation");
        
        allocate_entry(30, 50);

        check(alloc_id == 3,
              "Tail advances correctly after reallocation");

        check(!commit_valid,
              "New instruction cannot commit before completion");

        $display("--------------------------------");

        if (errors == 0)
            $display("ALL TESTS PASSED. Errors: 0");
        else
            $display("TESTS FAILED. Errors: %0d", errors);

        $finish;
    end
endmodule
