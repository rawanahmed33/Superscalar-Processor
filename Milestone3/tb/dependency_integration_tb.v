`timescale 1ns/1ps
module testbench;
    reg clk, reset;
    // Free List
    reg alloc_en, alloc_en2;
    wire alloc_valid, alloc_valid2;
    wire [5:0] alloc_tag, alloc_tag2;

    reg free_en, free_en2;
    reg [5:0] free_tag, free_tag2;
    reg [5:0] used_tag, used_tag2;
    reg flush;

    // Register Alias Table
    reg [4:0] rs1, rt1, rd1;
    reg rename_en1;
    reg [5:0] new_tag1;

    reg [4:0] rs2, rt2, rd2;
    reg rename_en2;
    reg [5:0] new_tag2;

    wire [5:0] ps1, pt1, ps2, pt2;
    wire [5:0] old_tag1, old_tag2;

    reg commit_en1, commit_en2;
    reg [4:0] commit_rd1, commit_rd2;
    reg [5:0] commit_tag1, commit_tag2;

    // Physical Register File
    reg prf_write_en, prf_write_en2;
    reg [5:0] prf_write_tag, prf_write_tag2;
    reg [31:0] prf_write_data, prf_write_data2;

    wire [31:0] read_data1, read_data2;
    wire [31:0] read_data3, read_data4;
    wire read_ready1, read_ready2, read_ready3, read_ready4;

    // Reorder Buffer
    reg rob_alloc_en;
    reg [5:0] rob_arch_dst, rob_phys_dst;
    wire rob_alloc_ready;
    wire [2:0] rob_alloc_id;

    reg rob_complete_en;
    reg [2:0] rob_complete_id;
    reg [31:0] rob_complete_value;

    reg rob_commit_ready;
    wire rob_commit_valid;
    wire [2:0] rob_commit_id;
    wire [31:0] rob_commit_value;
    wire [5:0] rob_commit_arch_dst, rob_commit_phys_dst;

    // Reservation Station
    reg insert_en;
    reg [3:0] insert_op;
    reg [5:0] insert_dst;

    reg insert_src1_ready;
    reg [31:0] insert_src1;
    reg [5:0] insert_src1_tag;

    reg insert_src2_ready;
    reg [31:0] insert_src2;
    reg [5:0] insert_src2_tag;

    wire issue_valid;
    wire [3:0] issue_op;
    wire [5:0] issue_dst;
    wire [31:0] issue_src1, issue_src2;
    wire [1:0] issue_index;
    wire rs_full;

    reg clear_en;
    reg [1:0] clear_index;

    // Save old physical registers using ROB IDs
    reg [5:0] old_phys_by_rob [0:7];

    // Save new physical destinations separately
    reg [5:0] phys1, phys2;

    integer errors;
    integer i;

    // Clock
    always #5 clk = ~clk;

    // --------------------------------------------------
    // MODULE 1: FREE LIST
    // --------------------------------------------------

    free_list FL (
        .clk(clk),
        .reset(reset),

        .alloc_en(alloc_en),
        .alloc_en2(alloc_en2),
        .alloc_valid(alloc_valid),
        .alloc_valid2(alloc_valid2),
        .alloc_tag(alloc_tag),
        .alloc_tag2(alloc_tag2),

        .free_en(free_en),
        .free_en2(free_en2),
        .free_tag(free_tag),
        .free_tag2(free_tag2),
        .used_tag(used_tag),
        .used_tag2(used_tag2),

        .flush(flush)
    );

    // --------------------------------------------------
    // MODULE 2: REGISTER ALIAS TABLE
    // --------------------------------------------------

    register_alias_table RAT (
        .clk(clk),
        .reset(reset),
        .flush(flush),

        .rs1(rs1),
        .rt1(rt1),
        .rd1(rd1),
        .rename_en1(rename_en1),
        .new_tag1(new_tag1),

        .rs2(rs2),
        .rt2(rt2),
        .rd2(rd2),
        .rename_en2(rename_en2),
        .new_tag2(new_tag2),

        .ps1(ps1),
        .pt1(pt1),
        .ps2(ps2),
        .pt2(pt2),

        .old_tag1(old_tag1),
        .old_tag2(old_tag2),

        .commit_en1(commit_en1),
        .commit_en2(commit_en2),
        .commit_rd1(commit_rd1),
        .commit_rd2(commit_rd2),
        .commit_tag1(commit_tag1),
        .commit_tag2(commit_tag2)
    );

    // --------------------------------------------------
    // MODULE 3: PHYSICAL REGISTER FILE
    // --------------------------------------------------

    physical_register_file PRF (
        .clk(clk),
        .reset(reset),

        .alloc_en(alloc_en),
        .alloc_en2(alloc_en2),
        .alloc_tag(alloc_tag),
        .alloc_tag2(alloc_tag2),

        .write_en(prf_write_en),
        .write_en2(prf_write_en2),
        .write_tag(prf_write_tag),
        .write_tag2(prf_write_tag2),
        .write_data(prf_write_data),
        .write_data2(prf_write_data2),

        .read_tag1(ps1),
        .read_tag2(pt1),
        .read_tag3(ps2),
        .read_tag4(pt2),

        .read_data1(read_data1),
        .read_data2(read_data2),
        .read_data3(read_data3),
        .read_data4(read_data4),

        .read_ready1(read_ready1),
        .read_ready2(read_ready2),
        .read_ready3(read_ready3),
        .read_ready4(read_ready4)
    );

    // --------------------------------------------------
    // MODULE 4: REORDER BUFFER
    // --------------------------------------------------

    reorder_buffer ROB (
        .flush(1'b0),
        .clk(clk),
        .reset(reset),

        .alloc_en(rob_alloc_en),
        .alloc_arch_dst(rob_arch_dst),
        .alloc_phys_dst(rob_phys_dst),
        .alloc_ready(rob_alloc_ready),
        .alloc_id(rob_alloc_id),

        .complete_en(rob_complete_en),
        .complete_id(rob_complete_id),
        .complete_value(rob_complete_value),

        .commit_ready(rob_commit_ready),
        .commit_valid(rob_commit_valid),
        .commit_id(rob_commit_id),
        .commit_value(rob_commit_value),
        .commit_arch_dst(rob_commit_arch_dst),
        .commit_phys_dst(rob_commit_phys_dst)
    );

    // --------------------------------------------------
    // MODULE 5: RESERVATION STATION
    // --------------------------------------------------

    reservation_station RS (
        .clk(clk),
        .reset(reset),

        .insert_en(insert_en),
        .insert_op(insert_op),
        .insert_dst(insert_dst),

        .insert_src1_ready(insert_src1_ready),
        .insert_src1(insert_src1),
        .insert_src1_tag(insert_src1_tag),

        .insert_src2_ready(insert_src2_ready),
        .insert_src2(insert_src2),
        .insert_src2_tag(insert_src2_tag),

        .broadcast_en(prf_write_en || prf_write_en2),
        .broadcast_tag(
            prf_write_en2 ? prf_write_tag2 : prf_write_tag
        ),
        .broadcast_value(
            prf_write_en2 ? prf_write_data2 : prf_write_data
        ),

        .issue_valid(issue_valid),
      .issue_ready(1'b0),
        .issue_op(issue_op),
        .issue_dst(issue_dst),
        .issue_src1(issue_src1),
        .issue_src2(issue_src2),
        .issue_index(issue_index),

        .clear_en(clear_en),
        .clear_index(clear_index),
        .full(rs_full)
    );

    // --------------------------------------------------
    // COMMIT CONTROL
    // --------------------------------------------------

    wire commit_fire = rob_commit_valid && rob_commit_ready;

    always @* begin
        commit_en1 = commit_fire;
        commit_en2 = 0;

        commit_rd1 = rob_commit_arch_dst[4:0];
        commit_rd2 = 0;

        commit_tag1 = rob_commit_phys_dst;
        commit_tag2 = 0;

        free_en = commit_fire;
        free_en2 = 0;

        free_tag = old_phys_by_rob[rob_commit_id];
        free_tag2 = 0;

        used_tag = rob_commit_phys_dst;
        used_tag2 = 0;
    end

    // --------------------------------------------------
    // TEST SEQUENCE
    // --------------------------------------------------

    initial begin

        clk = 0;
        reset = 1;
        errors = 0;

        alloc_en = 0;
        alloc_en2 = 0;
        flush = 0;

        rename_en1 = 0;
        rename_en2 = 0;

        rob_alloc_en = 0;
        rob_complete_en = 0;
        rob_commit_ready = 0;

        prf_write_en = 0;
        prf_write_en2 = 0;

        insert_en = 0;
        clear_en = 0;

        free_en2 = 0;
        free_tag2 = 0;
        used_tag2 = 0;

        new_tag1 = 0;
        new_tag2 = 0;
        phys1 = 0;
        phys2 = 0;

        for (i = 0; i < 8; i = i + 1)
            old_phys_by_rob[i] = 0;

        rs1 = 2;
        rt1 = 3;
        rd1 = 1;

        rs2 = 0;
        rt2 = 0;
        rd2 = 0;

        insert_op = 0;
        insert_dst = 0;
        insert_src1_ready = 0;
        insert_src1 = 0;
        insert_src1_tag = 0;
        insert_src2_ready = 0;
        insert_src2 = 0;
        insert_src2_tag = 0;

        #20;
        reset = 0;

        // ----------------------------------------------
        // Initialize R2 = 10 and R3 = 20
        // ----------------------------------------------

        @(negedge clk);

        prf_write_en = 1;
        prf_write_tag = 2;
        prf_write_data = 10;

        prf_write_en2 = 1;
        prf_write_tag2 = 3;
        prf_write_data2 = 20;

        @(negedge clk);

        prf_write_en = 0;
        prf_write_en2 = 0;

        // ----------------------------------------------
        // INSTRUCTION 1: R1 = R2 + R3
        // ----------------------------------------------

        rs1 = 2;
        rt1 = 3;
        rd1 = 1;

        @(negedge clk);

        if (!alloc_valid || !rob_alloc_ready || rs_full) begin
            $display("ERROR: Cannot allocate instruction 1");
            errors = errors + 1;
        end
        else begin

            phys1 = alloc_tag;
            new_tag1 = phys1;

            rename_en1 = 1;
            alloc_en = 1;

            rob_alloc_en = 1;
            rob_arch_dst = 1;
            rob_phys_dst = phys1;

            #1;
            old_phys_by_rob[rob_alloc_id] = old_tag1;

            insert_en = 1;
            insert_op = 1;
            insert_dst = {3'b000, rob_alloc_id};

            insert_src1_ready = read_ready1;
            insert_src1 = read_data1;
            insert_src1_tag = ps1;

            insert_src2_ready = read_ready2;
            insert_src2 = read_data2;
            insert_src2_tag = pt1;

            @(negedge clk);

            rename_en1 = 0;
            alloc_en = 0;
            rob_alloc_en = 0;
            insert_en = 0;

            $display("PASS: Instruction 1 allocated");
            $display("Instruction 1 destination P%0d", phys1);
        end

        // ----------------------------------------------
        // INSTRUCTION 2: R4 = R1 + R2
        // ----------------------------------------------

        rs1 = 1;
        rt1 = 2;
        rd1 = 4;

        @(negedge clk);

        if (!alloc_valid || !rob_alloc_ready || rs_full) begin
            $display("ERROR: Cannot allocate instruction 2");
            errors = errors + 1;
        end
        else begin

            phys2 = alloc_tag;

            // The second instruction uses rename port 1.
            new_tag1 = phys2;

            rename_en1 = 1;
            alloc_en = 1;

            rob_alloc_en = 1;
            rob_arch_dst = 4;
            rob_phys_dst = phys2;

            #1;
            old_phys_by_rob[rob_alloc_id] = old_tag1;

            insert_en = 1;
            insert_op = 1;
            insert_dst = {3'b000, rob_alloc_id};

            insert_src1_ready = read_ready1;
            insert_src1 = read_data1;
            insert_src1_tag = ps1;

            insert_src2_ready = read_ready2;
            insert_src2 = read_data2;
            insert_src2_tag = pt1;

            if (read_ready1) begin
                $display("ERROR: Instruction 2 should wait for R1");
                errors = errors + 1;
            end
            else begin
                $display("PASS: Instruction 2 waits for instruction 1");
            end

            @(negedge clk);

            rename_en1 = 0;
            alloc_en = 0;
            rob_alloc_en = 0;
            insert_en = 0;
        end

        // ----------------------------------------------
        // Check instruction 1 is ready
        // ----------------------------------------------

        #1;

        if (!issue_valid) begin
            $display("ERROR: Instruction 1 should be ready");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Instruction 1 is ready to issue");

            if (issue_src1 !== 10 || issue_src2 !== 20) begin
                $display("ERROR: Instruction 1 operands incorrect");
                errors = errors + 1;
            end
        end

        // ----------------------------------------------
        // Issue instruction 1
        // ----------------------------------------------

        @(negedge clk);

        if (issue_valid) begin
            clear_en = 1;
            clear_index = issue_index;
        end

        @(negedge clk);
        clear_en = 0;

        // ----------------------------------------------
        // Complete instruction 1 with result 30
        // ----------------------------------------------

        prf_write_en = 1;
        prf_write_tag = phys1;
        prf_write_data = 30;

        rob_complete_en = 1;
        rob_complete_id = 0;
        rob_complete_value = 30;

        @(negedge clk);

        prf_write_en = 0;
        rob_complete_en = 0;

        // ----------------------------------------------
        // Check instruction 2 woke up
        // ----------------------------------------------

        #1;

        if (!issue_valid) begin
            $display("ERROR: Instruction 2 did not wake up");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Instruction 2 woke up after broadcast");

            if (issue_src1 !== 30 || issue_src2 !== 10) begin
                $display("ERROR: Instruction 2 operands incorrect");
                errors = errors + 1;
            end
            else begin
                $display("PASS: Instruction 2 operands are 30 and 10");
            end
        end

        // ----------------------------------------------
        // Issue instruction 2
        // ----------------------------------------------

        @(negedge clk);

        if (issue_valid) begin
            clear_en = 1;
            clear_index = issue_index;
        end

        @(negedge clk);
        clear_en = 0;

        // ----------------------------------------------
        // Complete instruction 2 with result 40
        // ----------------------------------------------

        prf_write_en = 1;
        prf_write_tag = phys2;
        prf_write_data = 40;

        rob_complete_en = 1;
        rob_complete_id = 1;
        rob_complete_value = 40;

        @(negedge clk);

        prf_write_en = 0;
        rob_complete_en = 0;

        // ----------------------------------------------
        // Commit in program order
        // ----------------------------------------------

        rob_commit_ready = 1;

        @(negedge clk);
        #1;

        if (!rob_commit_valid || rob_commit_id !== 1) begin
            $display("ERROR: First instruction did not commit first");
            errors = errors + 1;
        end
        else begin
            $display("PASS: First instruction committed before second");
        end

        @(negedge clk);
        #1;

        if (rob_commit_valid) begin
            $display("ERROR: ROB should be empty");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Both instructions committed");
        end

        rob_commit_ready = 0;

        // ----------------------------------------------
        // Check final RAT mappings
        // ----------------------------------------------

        rs1 = 1;
        #1;

        if (ps1 !== phys1) begin
            $display("ERROR: R1 mapping is incorrect");
            errors = errors + 1;
        end
        else begin
            $display("PASS: R1 maps to P%0d", ps1);
        end

        rs1 = 4;
        #1;

        if (ps1 !== phys2) begin
            $display("ERROR: R4 mapping is incorrect");
            errors = errors + 1;
        end
        else begin
            $display("PASS: R4 maps to P%0d", ps1);
        end

        // ----------------------------------------------
        // Check final R4 value
        // ----------------------------------------------

        if (!read_ready1 || read_data1 !== 40) begin
            $display("ERROR: Final R4 value is incorrect");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Final R4 value = 40");
        end

        // ----------------------------------------------
        // Final result
        // ----------------------------------------------

        if (errors == 0) begin
            $display("");
            $display("======================================");
            $display("ALL DEPENDENCY INTEGRATION TESTS PASSED!");
            $display("======================================");
        end
        else begin
            $display("");
            $display("TEST FAILED: %0d errors", errors);
        end

        #20;
        $finish;

    end

endmodule
