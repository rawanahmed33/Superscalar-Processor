`timescale 1ns/1ps

// Self-checking Milestone 2 demonstration for the pair-based CPU.
// Runs identical instructions and initial data on both completion policies.
module superscalar_cpu_tb;
    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    wire halted_a, halted_b, busy_a, busy_b;
    wire issue0_a, issue1_a, done0_a, done1_a;
    wire issue0_b, issue1_b, done0_b, done1_b;
    wire [31:0] pc_a, pc_b;
    wire [31:0] cycles_a, cycles_b, completed_a, completed_b;
    wire [31:0] data_blocks_a, data_blocks_b;
    wire [31:0] resource_blocks_a, resource_blocks_b;
    wire [31:0] redirects_a, redirects_b;

    superscalar_cpu dut_a(
        .clk(clk), .rst(rst), .policy_b(1'b0),
        .halted(halted_a), .pc(pc_a),
        .issue0(issue0_a), .issue1(issue1_a),
        .done0(done0_a), .done1(done1_a), .busy(busy_a),
        .cycles(cycles_a), .completed_instructions(completed_a),
        .data_block_cycles(data_blocks_a),
        .resource_block_cycles(resource_blocks_a),
        .branch_redirects(redirects_a)
    );

    superscalar_cpu dut_b(
        .clk(clk), .rst(rst), .policy_b(1'b1),
        .halted(halted_b), .pc(pc_b),
        .issue0(issue0_b), .issue1(issue1_b),
        .done0(done0_b), .done1(done1_b), .busy(busy_b),
        .cycles(cycles_b), .completed_instructions(completed_b),
        .data_block_cycles(data_blocks_b),
        .resource_block_cycles(resource_blocks_b),
        .branch_redirects(redirects_b)
    );

    // R-format and I-format encoders, matching the CPU decoder.
    function [31:0] r_type;
        input [4:0] rs, rt, rd;
        input [5:0] funct;
        begin r_type = {6'h00, rs, rt, rd, 5'd0, funct}; end
    endfunction

    function [31:0] i_type;
        input [5:0] opcode;
        input [4:0] rs, rt;
        input [15:0] imm;
        begin i_type = {opcode, rs, rt, imm}; end
    endfunction

    integer i, tick, errors, timeout;
    integer issue_tick_a, issue_tick_b;
    integer old_done_a, young_done_a, old_done_b, young_done_b;
    reg track_a, track_b;

    // Monitor the independent FMUL + ADD pair at PC=28.
    // Completion pulses are sampled on rising edges, just as the CPU
    // consumes them for write-back. Values are relative clock cycles.
    always @(posedge clk) begin
        if (rst) begin
            tick = 0;
            issue_tick_a = -1; issue_tick_b = -1;
            old_done_a = -1; young_done_a = -1;
            old_done_b = -1; young_done_b = -1;
            track_a = 0; track_b = 0;
        end else begin
            tick = tick + 1;
            if (issue0_a && issue1_a && pc_a == 32'd28) begin
                track_a = 1; issue_tick_a = tick;
                $display("A: FMUL + ADD dual-issued at cycle %0d", tick);
            end
            if (issue0_b && issue1_b && pc_b == 32'd28) begin
                track_b = 1; issue_tick_b = tick;
                $display("B: FMUL + ADD dual-issued at cycle %0d", tick);
            end
            if (track_a) begin
                if (done0_a && old_done_a < 0)
                    old_done_a = tick;
                if (done1_a && young_done_a < 0)
                    young_done_a = tick;
                if (old_done_a >= 0 && young_done_a >= 0)
                    track_a = 0;
            end
            if (track_b) begin
                if (done0_b && old_done_b < 0)
                    old_done_b = tick;
                if (done1_b && young_done_b < 0)
                    young_done_b = tick;
                if (old_done_b >= 0 && young_done_b >= 0)
                    track_b = 0;
            end
        end
    end

    task check32;
        input [31:0] actual;
        input [31:0] expected;
        input [8*64-1:0] name;
        begin
            if (actual !== expected) begin
                errors = errors + 1;
                $display("FAIL: %0s, expected %08h, got %08h",
                         name, expected, actual);
            end else
                $display("PASS: %0s = %08h", name, actual);
        end
    endtask

    initial begin
        $dumpfile("superscalar_cpu.vcd");
        $dumpvars(0, superscalar_cpu_tb);
        errors = 0;

        // Initialize both memories to NOPs/zeros.
        // The CPU reset clears registers, not instruction/data memories.
        for (i = 0; i < 256; i = i + 1) begin
            dut_a.imem[i] = 32'd0;
            dut_a.dmem[i] = 32'd0;
        end

        // One mixed program: dual issue, RAW and resource hazards,
        // floating-point addition/multiplication, load/store and taken branch.
        dut_a.imem[0]  = i_type(6'h08, 5'd0, 5'd1, 16'd5);  // ADDI R1,R0,5
        dut_a.imem[1]  = i_type(6'h08, 5'd0, 5'd2, 16'd7);  // ADDI R2,R0,7
        dut_a.imem[2]  = r_type(5'd1, 5'd2, 5'd3, 6'h20);   // ADD R3,R1,R2
        dut_a.imem[3]  = r_type(5'd3, 5'd1, 5'd4, 6'h22);   // SUB R4,R3,R1 (RAW)
        dut_a.imem[4]  = i_type(6'h08, 5'd0, 5'd5, 16'd20); // ADDI R5,R0,20
        dut_a.imem[5]  = i_type(6'h23, 5'd0, 5'd6, 16'd0);  // LW R6,0(R0)
        dut_a.imem[6]  = i_type(6'h23, 5'd0, 5'd7, 16'd4);  // LW R7,4(R0) (one LSU)
        dut_a.imem[7]  = r_type(5'd6, 5'd7, 5'd8, 6'h31);   // FMUL R8,R6,R7
        dut_a.imem[8]  = r_type(5'd1, 5'd2, 5'd9, 6'h20);   // ADD R9,R1,R2
        dut_a.imem[9]  = r_type(5'd6, 5'd7, 5'd10, 6'h30);  // FADD R10,R6,R7
        dut_a.imem[10] = i_type(6'h2B, 5'd0, 5'd3, 16'd8);  // SW R3,8(R0)
        dut_a.imem[11] = i_type(6'h04, 5'd3, 5'd9, 16'd1);  // BEQ R3,R9,+1
        dut_a.imem[12] = i_type(6'h08, 5'd0, 5'd11, 16'd99);// skipped
        dut_a.imem[13] = i_type(6'h08, 5'd0, 5'd12, 16'd42);// ADDI R12,R0,42
        dut_a.imem[14] = 32'hFC000000;                     // HALT

        dut_a.dmem[0] = 32'h40000000; // binary32 2.0
        dut_a.dmem[1] = 32'h40400000; // binary32 3.0

        for (i = 0; i < 256; i = i + 1) begin
            dut_b.imem[i] = dut_a.imem[i];
            dut_b.dmem[i] = dut_a.dmem[i];
        end

        repeat (3) @(negedge clk);
        rst = 0;

        // Wait for both processors, with a finite timeout.
        timeout = 0;
        while (!(halted_a && halted_b) && timeout < 500) begin
            @(negedge clk);
            timeout = timeout + 1;
        end
        if (!(halted_a && halted_b))
            $fatal(1, "FAIL: processor did not halt within 500 cycles");

        // Check expected architecture state for Policy A.
        check32(dut_a.rf.regs[0],  32'd0, "A: R0");
        check32(dut_a.rf.regs[1],  32'd5, "A: R1");
        check32(dut_a.rf.regs[2],  32'd7, "A: R2");
        check32(dut_a.rf.regs[3],  32'd12, "A: R3 (ADD)");
        check32(dut_a.rf.regs[4],  32'd7, "A: R4 (SUB)");
        check32(dut_a.rf.regs[5],  32'd20, "A: R5");
        check32(dut_a.rf.regs[6],  32'h40000000, "A: R6 (LW 2.0)");
        check32(dut_a.rf.regs[7],  32'h40400000, "A: R7 (LW 3.0)");
        check32(dut_a.rf.regs[8],  32'h40C00000, "A: R8 (FMUL 6.0)");
        check32(dut_a.rf.regs[9],  32'd12, "A: R9 (ADD)");
        check32(dut_a.rf.regs[10], 32'h40A00000, "A: R10 (FADD 5.0)");
        check32(dut_a.rf.regs[11], 32'd0, "A: R11 (branch skipped)");
        check32(dut_a.rf.regs[12], 32'd42, "A: R12 (branch target)");
        check32(dut_a.dmem[2], 32'd12, "A: DMEM[2] (SW)");

        // Both policies must produce identical complete architectural state.
        for (i = 0; i < 32; i = i + 1) begin
            if (dut_b.rf.regs[i] !== dut_a.rf.regs[i]) begin
                errors = errors + 1;
                $display("FAIL: policy state mismatch R%0d", i);
            end
        end
        for (i = 0; i < 256; i = i + 1) begin
            if (dut_b.dmem[i] !== dut_a.dmem[i]) begin
                errors = errors + 1;
                $display("FAIL: policy memory mismatch word %0d", i);
            end
        end

        check32(completed_a, 32'd14, "A: completed instructions (including HALT)");
        check32(completed_b, 32'd14, "B: completed instructions (including HALT)");
        check32(data_blocks_a, 32'd2, "A: data-block cycles");
        check32(data_blocks_b, 32'd2, "B: data-block cycles");
        check32(resource_blocks_a, 32'd1, "A: resource-block cycles");
        check32(resource_blocks_b, 32'd1, "B: resource-block cycles");
        check32(redirects_a, 32'd1, "A: branch redirects");
        check32(redirects_b, 32'd1, "B: branch redirects");

        if (issue_tick_a < 0 || old_done_a < 0 || young_done_a < 0 ||
            old_done_a > young_done_a) begin
            errors = errors + 1;
            $display("FAIL: Policy A ordering or pair not observed");
        end else
            $display("PASS: Policy A commits FMUL at %0d, ADD at %0d",
                     old_done_a, young_done_a);

        if (issue_tick_b < 0 || old_done_b < 0 || young_done_b < 0 ||
            young_done_b >= old_done_b) begin
            errors = errors + 1;
            $display("FAIL: Policy B younger instruction did not complete first");
        end else
            $display("PASS: Policy B commits ADD at %0d, FMUL at %0d",
                     young_done_b, old_done_b);

        $display("Policy A: cycles=%0d, completed=%0d, CPI=%0.3f, IPC=%0.3f",
                 cycles_a, completed_a, (1.0*cycles_a)/completed_a,
                 (1.0*completed_a)/cycles_a);
        $display("Policy B: cycles=%0d, completed=%0d, CPI=%0.3f, IPC=%0.3f",
                 cycles_b, completed_b, (1.0*cycles_b)/completed_b,
                 (1.0*completed_b)/cycles_b);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "FAIL: %0d checks failed", errors);
        $finish;
    end
endmodule
