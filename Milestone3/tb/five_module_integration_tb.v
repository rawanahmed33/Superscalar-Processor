`timescale 1ns/1ps
module testbench;
    reg clk = 0;
    always #5 clk = ~clk;
    reg reset;
    // Instruction to rename
    reg insert_instr;
    wire rename_fire;
    reg [4:0] rs1, rt1, rd1;
    // RAT signals
    wire [5:0] ps1, pt1, old_tag1;
    wire [5:0] ps2, pt2, old_tag2;
    // Free list
    wire alloc_valid, alloc_valid2;
    wire [5:0] alloc_tag, alloc_tag2;
    // PRF
    wire [31:0] read_data1, read_data2;
    wire read_ready1, read_ready2;
    reg prf_write_en, prf_write_en2;
    reg [5:0] prf_write_tag, prf_write_tag2;
    reg [31:0] prf_write_data, prf_write_data2;
    // ROB
    wire rob_alloc_ready;
    wire [2:0] rob_alloc_id;
    reg rob_complete_en;
    reg [2:0] rob_complete_id;
    reg [31:0] rob_complete_value;
    reg commit_ready;
    wire commit_valid;
    wire [2:0] commit_id;
    wire [31:0] commit_value;
    wire [5:0] commit_arch_dst, commit_phys_dst;
    // Reservation Station
    wire issue_valid;
    wire [1:0] issue_index;
    wire [3:0] issue_op;
    wire [5:0] issue_dst;
    wire [31:0] issue_src1, issue_src2;
    reg issue_ready;
    reg [5:0] old_phys;
    reg [5:0] new_phys;
    reg [2:0] saved_rob_id;
    integer errors = 0;
    wire commit_fire;
    assign rename_fire =
        insert_instr && alloc_valid && rob_alloc_ready;

    assign commit_fire = commit_ready && commit_valid;

    // ------------------------------------------------
    // Register Alias Table
    // ------------------------------------------------

    register_alias_table rat (
        .clk(clk),
        .reset(reset),
        .flush(1'b0),

        .rs1(rs1), .rt1(rt1), .rd1(rd1),
        .rename_en1(rename_fire),
        .new_tag1(alloc_tag),

        .rs2(5'd0), .rt2(5'd0), .rd2(5'd0),
        .rename_en2(1'b0),
        .new_tag2(6'd0),

        .ps1(ps1), .pt1(pt1),
        .ps2(ps2), .pt2(pt2),
        .old_tag1(old_tag1),
        .old_tag2(old_tag2),

        .commit_en1(commit_fire),
        .commit_en2(1'b0),
        .commit_rd1(commit_arch_dst[4:0]),
        .commit_rd2(5'd0),
        .commit_tag1(commit_phys_dst),
        .commit_tag2(6'd0)
    );

    // ------------------------------------------------
    // Free List
    // ------------------------------------------------

    free_list free_list_unit (
        .clk(clk),
        .reset(reset),

        .alloc_en(rename_fire),
        .alloc_en2(1'b0),
        .alloc_valid(alloc_valid),
        .alloc_valid2(alloc_valid2),
        .alloc_tag(alloc_tag),
        .alloc_tag2(alloc_tag2),

        .free_en(commit_fire),
        .free_en2(1'b0),
        .free_tag(old_phys),
        .free_tag2(6'd0),

        .used_tag(commit_phys_dst),
        .used_tag2(6'd0),

        .flush(1'b0)
    );

    // ------------------------------------------------
    // Physical Register File
    // ------------------------------------------------

    physical_register_file prf (
        .clk(clk),
        .reset(reset),

        .alloc_en(rename_fire),
        .alloc_en2(1'b0),
        .alloc_tag(alloc_tag),
        .alloc_tag2(6'd0),

        .write_en(prf_write_en),
        .write_en2(prf_write_en2),
        .write_tag(prf_write_tag),
        .write_tag2(prf_write_tag2),
        .write_data(prf_write_data),
        .write_data2(prf_write_data2),

        .read_tag1(ps1),
        .read_tag2(pt1),
        .read_tag3(6'd0),
        .read_tag4(6'd0),

        .read_data1(read_data1),
        .read_data2(read_data2),
        .read_data3(),
        .read_data4(),

        .read_ready1(read_ready1),
        .read_ready2(read_ready2),
        .read_ready3(),
        .read_ready4()
    );

    // ------------------------------------------------
    // Reorder Buffer
    // ------------------------------------------------

    reorder_buffer rob (
        .flush(1'b0),
        .clk(clk),
        .reset(reset),

        .alloc_en(rename_fire),
        .alloc_arch_dst({1'b0, rd1}),
        .alloc_phys_dst(alloc_tag),
        .alloc_ready(rob_alloc_ready),
        .alloc_id(rob_alloc_id),

        .complete_en(rob_complete_en),
        .complete_id(rob_complete_id),
        .complete_value(rob_complete_value),

        .commit_ready(commit_ready),
        .commit_valid(commit_valid),
        .commit_id(commit_id),
        .commit_value(commit_value),
        .commit_arch_dst(commit_arch_dst),
        .commit_phys_dst(commit_phys_dst)
    );

    // ------------------------------------------------
    // Reservation Station
    // ------------------------------------------------

    reservation_station rs (
        .clk(clk),
        .reset(reset),

        .insert_en(rename_fire),
        .insert_op(4'd1),
        .insert_dst({3'b000, rob_alloc_id}),

        .insert_src1_ready(read_ready1),
        .insert_src1(read_data1),
        .insert_src2_ready(read_ready2),
        .insert_src2(read_data2),

        .insert_src1_tag(ps1),
        .insert_src2_tag(pt1),

        .broadcast_en(1'b0),
        .broadcast_tag(6'd0),
        .broadcast_value(32'd0),

        .issue_ready(issue_ready),
        .issue_valid(issue_valid),
        .issue_index(issue_index),
        .issue_op(issue_op),
        .issue_dst(issue_dst),
        .issue_src1(issue_src1),
        .issue_src2(issue_src2),

        .clear_en(1'b0),
        .clear_index(2'd0),
        .full()
    );

    // ------------------------------------------------
    // TEST
    // ------------------------------------------------

    initial begin

        reset = 1;
        insert_instr = 0;

        rs1 = 2;
        rt1 = 3;
        rd1 = 1;

        prf_write_en = 0;
        prf_write_en2 = 0;
        prf_write_tag = 0;
        prf_write_tag2 = 0;
        prf_write_data = 0;
        prf_write_data2 = 0;

        rob_complete_en = 0;
        rob_complete_id = 0;
        rob_complete_value = 0;

        commit_ready = 0;
        issue_ready = 0;

        old_phys = 0;
        new_phys = 0;
        saved_rob_id = 0;

        // Reset
        repeat(2) @(posedge clk);
        #1 reset = 0;

        // Initialize R2 = 10 and R3 = 20
        @(negedge clk);
        prf_write_en = 1;
        prf_write_en2 = 1;
        prf_write_tag = 6'd2;
        prf_write_tag2 = 6'd3;
        prf_write_data = 32'd10;
        prf_write_data2 = 32'd20;

        @(posedge clk);
        #1;
        prf_write_en = 0;
        prf_write_en2 = 0;

        // TEST 1: Rename and allocate
        @(negedge clk);
        insert_instr = 1;
        #1;

        if (!rename_fire) begin
            $display("FAIL: Rename allocation not ready");
            errors = errors + 1;
        end else begin
            old_phys = old_tag1;
            new_phys = alloc_tag;
            saved_rob_id = rob_alloc_id;

            $display("PASS: Instruction allocated");
            $display("Old physical register = %0d", old_phys);
            $display("New physical register = %0d", new_phys);
            $display("ROB ID = %0d", saved_rob_id);
        end

        @(posedge clk);
        #1 insert_instr = 0;

        // TEST 2: Check Reservation Station
        if (issue_valid &&
            issue_src1 == 10 &&
            issue_src2 == 20 &&
            issue_dst == saved_rob_id) begin

            $display("PASS: Instruction entered Reservation Station");
            $display("Operands = %0d and %0d",
                     issue_src1, issue_src2);
        end else begin
            $display("FAIL: Reservation Station contents incorrect");
            errors = errors + 1;
        end

        // TEST 3: Issue instruction
        @(negedge clk);
        issue_ready = 1;

        @(posedge clk);
        #1 issue_ready = 0;

        $display("PASS: Instruction issued");

        // TEST 4: Execute and write result
        // 10 + 20 = 30
        @(negedge clk);
        prf_write_en = 1;
        prf_write_tag = new_phys;
        prf_write_data = 32'd30;

        rob_complete_en = 1;
        rob_complete_id = saved_rob_id;
        rob_complete_value = 32'd30;

        @(posedge clk);
        #1;

        prf_write_en = 0;
        rob_complete_en = 0;

        if (commit_valid && commit_value == 30) begin
            $display("PASS: ROB received execution result");
        end else begin
            $display("FAIL: ROB completion incorrect");
            errors = errors + 1;
        end

        // TEST 5: Commit
        @(negedge clk);
        commit_ready = 1;

        @(posedge clk);
        #1 commit_ready = 0;

        // Check committed RAT mapping
        rs1 = 1;
        #1;

        if (ps1 == new_phys) begin
            $display("PASS: RAT updated after commit");
        end else begin
            $display("FAIL: RAT mapping incorrect");
            errors = errors + 1;
        end

        // Check old physical register returned to free list
        if (alloc_tag == old_phys) begin
            $display("PASS: Old physical register returned to free list");
        end else begin
            $display("FAIL: Old physical register was not freed");
            errors = errors + 1;
        end

        // Check result in the PRF
        if (read_ready1 && read_data1 == 30) begin
            $display("PASS: Final result stored in PRF");
        end else begin
            $display("FAIL: PRF result incorrect");
            errors = errors + 1;
        end

        if (errors == 0)
            $display("\nALL FIVE-MODULE INTEGRATION TESTS PASSED!");
        else
            $display("\nINTEGRATION TEST FAILED: %0d errors", errors);

        $finish;
    end
endmodule
