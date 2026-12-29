
`timescale 1ns/1ps

module milestone_compare_tb;

    reg clk;
    reg rst;

    // =====================================================
    // M1: Scalar CPU
    // =====================================================
    wire m1_halted;
    reg [31:0] m1_cycles;

    scalar_cpu m1 (
        .clk(clk),
        .rst(rst)
    );

    // =====================================================
    // M2: Superscalar CPU - Policy A
    // =====================================================
    wire m2_halted;
    wire [31:0] m2_pc;
    wire m2_issue0, m2_issue1, m2_done0, m2_done1;
    wire m2_busy;
    wire [31:0] m2_cycles;
    wire [31:0] m2_completed;
    wire [31:0] m2_data_blocks;
    wire [31:0] m2_resource_blocks;
    wire [31:0] m2_branch_redirects;

    superscalar_cpu m2 (
        .clk(clk),
        .rst(rst),
        .policy_b(1'b0),
        .halted(m2_halted),
        .pc(m2_pc),
        .issue0(m2_issue0),
        .issue1(m2_issue1),
        .done0(m2_done0),
        .done1(m2_done1),
        .busy(m2_busy),
        .cycles(m2_cycles),
        .completed_instructions(m2_completed),
        .data_block_cycles(m2_data_blocks),
        .resource_block_cycles(m2_resource_blocks),
        .branch_redirects(m2_branch_redirects)
    );

    // =====================================================
    // M3: Out-of-order CPU - Policy C
    // =====================================================
    wire m3_halted;
    wire [31:0] m3_pc;
    wire m3_issue0, m3_issue1, m3_done0, m3_done1;
    wire [31:0] m3_cycles;
    wire [31:0] m3_completed;
    wire [31:0] m3_branch_redirects;

    final_cpu #(.POLICY(2)) m3 (
        .clk(clk),
        .rst(rst),
        .halted(m3_halted),
        .pc(m3_pc),
        .issue0(m3_issue0),
        .issue1(m3_issue1),
        .done0(m3_done0),
        .done1(m3_done1),
        .cycles(m3_cycles),
        .completed_instructions(m3_completed),
        .branch_redirects(m3_branch_redirects)
    );

    // =====================================================
    // Clock
    // =====================================================
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // M1 does not have a built-in cycle counter.
    // Count active clock cycles using the same convention
    // as the M2 and M3 counters.
    always @(posedge clk) begin
        if (rst)
            m1_cycles <= 0;
        else if (!m1_halted)
            m1_cycles <= m1_cycles + 1;
    end

    // =====================================================
    // Benchmark program
    // =====================================================
    integer i;

    initial begin
        rst = 1;
        m1_cycles = 0;

        // Initialize all instruction memories with HALT.
        for (i = 0; i < 256; i = i + 1) begin
            m1.imem[i] = 32'hFC000000;
            m2.imem[i] = 32'hFC000000;
            m3.policy_c.core.imem[i] = 32'hFC000000;

            m1.dmem[i] = 0;
            m2.dmem[i] = 0;
            m3.policy_c.core.dmem[i] = 0;
        end

        // Same program in all three CPUs.
        m1.imem[0] = 32'h20010005; // ADDI R1,R0,5
        m1.imem[1] = 32'h2002000A; // ADDI R2,R0,10
        m1.imem[2] = 32'h00221820; // ADD  R3,R1,R2
        m1.imem[3] = 32'hAC030000; // SW   R3,0(R0)
        m1.imem[4] = 32'h8C040000; // LW   R4,0(R0)
        m1.imem[5] = 32'h00812822; // SUB  R5,R4,R1
        m1.imem[6] = 32'h10A20001; // BEQ  R5,R2,1
        m1.imem[7] = 32'h20060001; // ADDI R6,R0,1 (skipped)
        m1.imem[8] = 32'hFC000000; // HALT

        // Copy the exact same instructions to M2 and M3.
        for (i = 0; i < 9; i = i + 1) begin
            m2.imem[i] = m1.imem[i];
            m3.policy_c.core.imem[i] = m1.imem[i];
        end

        // Hold reset, then start execution.
        #20;
        rst = 0;

        // Wait until all three CPUs halt.
        wait (m1_halted && m2_halted && m3_halted);
        #10;

        // =================================================
        // RESULTS
        // =================================================
        $display("");
        $display("==============================================");
        $display("       MILESTONE PERFORMANCE COMPARISON");
        $display("==============================================");

        $display("");
        $display("CPU | Cycles | Instructions | CPI | IPC");
        $display("----------------------------------------------");

        $display("M1  | %0d | 8 | %0f | %0f",
            m1_cycles, m1_cycles / 8.0, 8.0 / m1_cycles);

        $display("M2  | %0d | %0d | %0f | %0f",
            m2_cycles, m2_completed,
            m2_cycles * 1.0 / m2_completed,
            m2_completed * 1.0 / m2_cycles);

        $display("M3  | %0d | %0d | %0f | %0f",
            m3_cycles, m3_completed,
            m3_cycles * 1.0 / m3_completed,
            m3_completed * 1.0 / m3_cycles);

        $display("");
        $display("Speedup M2 vs M1 = %0f",
            m1_cycles * 1.0 / m2_cycles);

        $display("Speedup M3 vs M1 = %0f",
            m1_cycles * 1.0 / m3_cycles);

        $display("");
        $display("Branch redirects:");
        $display("M2 = %0d", m2_branch_redirects);
        $display("M3 = %0d", m3_branch_redirects);

        // =================================================
        // FUNCTIONAL CORRECTNESS CHECKS
        // =================================================
        $display("");
        $display("========== FUNCTIONAL CHECKS ==========");

        // M1
        if (m1.rf.regs[1] == 5 &&
            m1.rf.regs[2] == 10 &&
            m1.rf.regs[3] == 15 &&
            m1.rf.regs[4] == 15 &&
            m1.rf.regs[5] == 10 &&
            m1.rf.regs[6] == 0 &&
            m1.dmem[0] == 15)
            $display("M1: PASS");
        else
            $display("M1: FAIL");

        // M2
        if (m2.rf.regs[1] == 5 &&
            m2.rf.regs[2] == 10 &&
            m2.rf.regs[3] == 15 &&
            m2.rf.regs[4] == 15 &&
            m2.rf.regs[5] == 10 &&
            m2.rf.regs[6] == 0 &&
            m2.dmem[0] == 15 &&
            m2_branch_redirects == 1)
            $display("M2: PASS");
        else
            $display("M2: FAIL");

        // M3: Translate architectural registers through
        // the committed RAT mapping to the physical file.
        if (m3.policy_c.core.prf.data[
                m3.policy_c.core.rat.committed[1]] == 5 &&
            m3.policy_c.core.prf.data[
                m3.policy_c.core.rat.committed[2]] == 10 &&
            m3.policy_c.core.prf.data[
                m3.policy_c.core.rat.committed[3]] == 15 &&
            m3.policy_c.core.prf.data[
                m3.policy_c.core.rat.committed[4]] == 15 &&
            m3.policy_c.core.prf.data[
                m3.policy_c.core.rat.committed[5]] == 10 &&
            m3.policy_c.core.prf.data[
                m3.policy_c.core.rat.committed[6]] == 0 &&
            m3.policy_c.core.dmem[0] == 15 &&
            m3_branch_redirects == 1)
            $display("M3: PASS");
        else
            $display("M3: FAIL");

        // Instruction count checks
        $display("");
        $display("Completed instructions:");
        $display("M1 = 8 (expected)");
        $display("M2 = %0d (expected 8)", m2_completed);
        $display("M3 = %0d (expected 8)", m3_completed);

        $display("");
        $display("==============================================");
        $display("             SIMULATION FINISHED");
        $display("==============================================");

        $finish;
    end

    // Prevent an infinite simulation if a CPU never halts.
    initial begin
        #10000;
        $display("ERROR: Simulation timeout. One or more CPUs did not halt.");
        $display("M1 halted = %b", m1_halted);
        $display("M2 halted = %b", m2_halted);
        $display("M3 halted = %b", m3_halted);
        $finish;
    end

endmodule
