
`timescale 1ns/1ps

module rob_flush_recovery_tb;

    reg clk = 0, reset = 1, flush = 0;
    reg alloc_en = 0;
    reg [5:0] alloc_arch_dst = 0, alloc_phys_dst = 0;
    wire alloc_ready;
    wire [2:0] alloc_id;

    reg complete_en = 0;
    reg [2:0] complete_id = 0;
    reg [31:0] complete_value = 0;

    reg commit_ready = 0;
    wire commit_valid;
    wire [2:0] commit_id;
    wire [31:0] commit_value;
    wire [5:0] commit_arch_dst, commit_phys_dst;

    integer errors = 0;

    reorder_buffer rob (
        .clk(clk), .reset(reset), .flush(flush),
        .alloc_en(alloc_en),
        .alloc_arch_dst(alloc_arch_dst),
        .alloc_phys_dst(alloc_phys_dst),
        .alloc_ready(alloc_ready), .alloc_id(alloc_id),
        .complete_en(complete_en),
        .complete_id(complete_id),
        .complete_value(complete_value),
        .commit_ready(commit_ready),
        .commit_valid(commit_valid), .commit_id(commit_id),
        .commit_value(commit_value),
        .commit_arch_dst(commit_arch_dst),
        .commit_phys_dst(commit_phys_dst)
    );

    always #5 clk = ~clk;

    task check;
        input condition;
        input [8*100-1:0] message;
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
        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 0;
        #1;

        check(alloc_ready && !commit_valid && alloc_id == 0,
              "ROB resets correctly");

        // Allocate two entries
        @(negedge clk);
        alloc_en = 1;
        alloc_arch_dst = 1;
        alloc_phys_dst = 32;

        @(posedge clk); #1;
        alloc_arch_dst = 2;
        alloc_phys_dst = 33;

        @(negedge clk);
        check(alloc_id == 1, "Second allocation receives ID 1");

        @(posedge clk); #1;
        alloc_en = 0;

        // Complete younger entry first
        @(negedge clk);
        complete_en = 1;
        complete_id = 1;
        complete_value = 200;

        @(posedge clk); #1;
        complete_en = 0;

        check(!commit_valid, "Younger entry cannot commit first");

        // Complete older entry
        @(negedge clk);
        complete_en = 1;
        complete_id = 0;
        complete_value = 100;

        @(posedge clk); #1;
        complete_en = 0;

        check(commit_valid && commit_id == 0 && commit_value == 100,
              "Older entry commits first");

        // Commit both
        @(negedge clk);
        commit_ready = 1;

        @(posedge clk); #1;
        check(commit_valid && commit_id == 1 && commit_value == 200,
              "Younger entry commits second");

        @(posedge clk); #1;
        commit_ready = 0;

        check(!commit_valid, "ROB is empty after both commits");

        // Allocate two new entries
        @(negedge clk);
        alloc_en = 1;
        alloc_arch_dst = 3;
        alloc_phys_dst = 34;

        @(posedge clk); #1;
        alloc_arch_dst = 4;
        alloc_phys_dst = 35;

        @(posedge clk); #1;
        alloc_en = 0;

        // Assert flush
        @(negedge clk);
        flush = 1;
        #1;

        check(!alloc_ready, "Allocation disabled during flush");
        check(!commit_valid, "Commit disabled during flush");

        @(posedge clk); #1;
        flush = 0;
		#1;
      
        check(!commit_valid, "ROB is empty after flush");
 $display("DEBUG: flush=%b, count=%0d, tail=%0d, alloc_ready=%b,alloc_id=%0d",
         flush, rob.count, rob.tail, alloc_ready, alloc_id);
      	
        check(alloc_ready && alloc_id == 0,
              "ROB pointers reset after flush");

        // Prove ROB works after flush
        @(negedge clk);
        alloc_en = 1;
        alloc_arch_dst = 5;
        alloc_phys_dst = 36;

        @(posedge clk); #1;
        alloc_en = 0;

        @(negedge clk);
        complete_en = 1;
        complete_id = 0;
        complete_value = 500;

        @(posedge clk); #1;
        complete_en = 0;

        check(commit_valid && commit_id == 0 && commit_value == 500,
              "New instruction completes after flush");

        @(negedge clk);
        commit_ready = 1;

        @(posedge clk); #1;
        commit_ready = 0;

        check(!commit_valid, "New instruction commits after flush");

        $display("--------------------------------");
        if (errors == 0)
            $display("ALL ROB FLUSH RECOVERY TESTS PASSED!");
        else
            $display("TESTS FAILED: %0d errors", errors);

        $finish;
    end

endmodule
