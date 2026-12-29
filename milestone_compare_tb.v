
`timescale 1ns/1ps

module milestone_compare_tb;

    reg clk = 0;
    reg rst = 1;

    // M1: Scalar CPU
    scalar_cpu m1 (
        .clk(clk),
        .rst(rst)
    );

    // M2: Superscalar CPU - Policy A
    wire m2_halted;
    wire [31:0] m2_pc, m2_cycles, m2_instructions;
    wire m2_issue0, m2_issue1, m2_done0, m2_done1;
    wire m2_busy;
    wire [31:0] m2_data_blocks, m2_resource_blocks, m2_branches;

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
        .completed_instructions(m2_instructions),
        .data_block_cycles(m2_data_blocks),
        .resource_block_cycles(m2_resource_blocks),
        .branch_redirects(m2_branches)
    );

    // M3: Out-of-order CPU - Policy C
    wire m3_halted;
    wire [31:0] m3_pc, m3_cycles, m3_instructions, m3_branches;
    wire m3_issue0, m3_issue1, m3_done0, m3_done1;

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
        .completed_instructions(m3_instructions),
        .branch_redirects(m3_branches)
    );

    integer m1_cycles = 0;
    integer i;
    integer timeout_count = 0;

    always #5 clk = ~clk;

    // Count scalar CPU cycles
    always @(posedge clk) begin
        if (rst)
            m1_cycles <= 0;
        else if (!m1.halted)
            m1_cycles <= m1_cycles + 1;
    end

    // Initialize memories
    initial begin
        for (i = 0; i < 256; i = i + 1) begin
            m1.imem[i] = 32'hFC000000;
            m2.imem[i] = 32'hFC000000;
            m3.policy_c.core.imem[i] = 32'hFC000000;

            m1.dmem[i] = 0;
            m2.dmem[i] = 0;
            m3.policy_c.core.dmem[i] = 0;
        end

        // Same program for all CPUs
        m1.imem[0] = 32'h20010005; // ADDI R1,R0,5
        m1.imem[1] = 32'h2002000A; // ADDI R2,R0,10
        m1.imem[2] = 32'h00221820; // ADD R3,R1,R2
        m1.imem[3] = 32'hAC030000; // SW R3,0(R0)
        m1.imem[4] = 32'h8C040000; // LW R4,0(R0)
        m1.imem[5] = 32'h00812822; // SUB R5,R4,R1
        m1.imem[6] = 32'h10A20001; // BEQ R5,R2,1
        m1.imem[7] = 32'h20060001; // ADDI R6,R0,1 (skipped)
        m1.imem[8] = 32'hFC000000; // HALT

        for (i = 0; i < 9; i = i + 1) begin
            m2.imem[i] = m1.imem[i];
            m3.policy_c.core.imem[i] = m1.imem[i];
        end

        // Reset
        #20;
        rst = 0;

        // Wait for all CPUs to halt
        while ((!m1.halted || !m2_halted || !m3_halted)
               && timeout_count < 1000) begin
            @(posedge clk);
            timeout_count = timeout_count + 1;
        end

        #2;

        $display("");
        $display("========================================");
        $display("       CPU PERFORMANCE COMPARISON");
        $display("========================================");

        $display("");
        $display("M1 SCALAR CPU");
        $display("Cycles: %0d", m1_cycles);
        $display("Instructions: 8");
        $display("CPI: %0f", m1_cycles / 8.0);
        $display("IPC: %0f", 8.0 / m1_cycles);

        $display("");
        $display("M2 SUPERSCALAR - POLICY A");
        $display("Cycles: %0d", m2_cycles);
        $display("Instructions: %0d", m2_instructions);
        $display("CPI: %0f", m2_cycles / 8.0);
        $display("IPC: %0f", 8.0 / m2_cycles);
        $display("Branch redirects: %0d", m2_branches);

        $display("");
        $display("M3 OUT-OF-ORDER - POLICY C");
        $display("Cycles: %0d", m3_cycles);
        $display("Instructions: %0d", m3_instructions);
        $display("CPI: %0f", m3_cycles / 8.0);
        $display("IPC: %0f", 8.0 / m3_cycles);
        $display("Branch redirects: %0d", m3_branches);

        $display("");
        $display("========================================");
        $display("           SPEEDUP RESULTS");
        $display("========================================");

        if (m2_cycles > 0)
            $display("M2 speedup over M1: %0f",
                     m1_cycles * 1.0 / m2_cycles);

        if (m3_cycles > 0)
            $display("M3 speedup over M1: %0f",
                     m1_cycles * 1.0 / m3_cycles);

        $display("");
        $display("========================================");
        $display("          FINAL STATE CHECK");
        $display("========================================");

        $display("M1 R1=%0d R2=%0d R3=%0d R4=%0d R5=%0d R6=%0d",
            m1.rf.regs[1], m1.rf.regs[2], m1.rf.regs[3],
            m1.rf.regs[4], m1.rf.regs[5], m1.rf.regs[6]);

        $display("M2 R1=%0d R2=%0d R3=%0d R4=%0d R5=%0d R6=%0d",
            m2.rf.regs[1], m2.rf.regs[2], m2.rf.regs[3],
            m2.rf.regs[4], m2.rf.regs[5], m2.rf.regs[6]);

        $display("M3 R1=%0d R2=%0d R3=%0d R4=%0d R5=%0d R6=%0d",
            m3.policy_c.core.prf.data[m3.policy_c.core.rat.committed[1]],
            m3.policy_c.core.prf.data[m3.policy_c.core.rat.committed[2]],
            m3.policy_c.core.prf.data[m3.policy_c.core.rat.committed[3]],
            m3.policy_c.core.prf.data[m3.policy_c.core.rat.committed[4]],
            m3.policy_c.core.prf.data[m3.policy_c.core.rat.committed[5]],
            m3.policy_c.core.prf.data[m3.policy_c.core.rat.committed[6]]);

        $display("");
        $display("Memory[0]: M1=%0d M2=%0d M3=%0d",
            m1.dmem[0], m2.dmem[0], m3.policy_c.core.dmem[0]);

        if (timeout_count >= 1000)
            $display("WARNING: TIMEOUT - At least one CPU did not halt.");

        $display("");
        $display("========================================");

        $finish;
    end

endmodule
