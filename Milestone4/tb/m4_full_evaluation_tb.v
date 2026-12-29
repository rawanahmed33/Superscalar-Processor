`timescale 1ns/1ps

module m4_full_evaluation_tb;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    // ==============================
    // CPU OUTPUTS
    // ==============================

    wire halted_a, halted_b, halted_c;
    wire [31:0] pc_a, pc_b, pc_c;

    wire issue0_a, issue1_a, done0_a, done1_a;
    wire issue0_b, issue1_b, done0_b, done1_b;
    wire issue0_c, issue1_c, done0_c, done1_c;

    wire [31:0] cycles_a, cycles_b, cycles_c;
    wire [31:0] completed_a, completed_b, completed_c;
    wire [31:0] redirects_a, redirects_b, redirects_c;

       // ==============================
    // THREE POLICIES
    // ==============================

    final_cpu #(.POLICY(0)) dut_a(
        .clk(clk), .rst(rst), .halted(halted_a), .pc(pc_a),
        .issue0(issue0_a), .issue1(issue1_a),
        .done0(done0_a), .done1(done1_a),
        .cycles(cycles_a), .completed_instructions(completed_a),
        .branch_redirects(redirects_a)
    );

    final_cpu #(.POLICY(1)) dut_b(
        .clk(clk), .rst(rst), .halted(halted_b), .pc(pc_b),
        .issue0(issue0_b), .issue1(issue1_b),
        .done0(done0_b), .done1(done1_b),
        .cycles(cycles_b), .completed_instructions(completed_b),
        .branch_redirects(redirects_b)
    );

    final_cpu #(.POLICY(2)) dut_c(
        .clk(clk), .rst(rst), .halted(halted_c), .pc(pc_c),
        .issue0(issue0_c), .issue1(issue1_c),
        .done0(done0_c), .done1(done1_c),
        .cycles(cycles_c), .completed_instructions(completed_c),
        .branch_redirects(redirects_c)
    );

    // ==============================
    // BENCHMARK MEMORY
    // ==============================

    reg [31:0] program_mem [0:255];
    reg [31:0] init_mem [0:255];

    integer j;
    integer timeout;
    integer errors;

    // ==============================
    // PERFORMANCE METRICS
    // ==============================

    real cpi_a, cpi_b, cpi_c;
    real ipc_a, ipc_b, ipc_c;

    real speedup_a, speedup_b, speedup_c;

    integer scalar_rename_cycles;

    // Functional-unit utilization
    real c_int_util;
    real c_fp_util;
    real c_lsu_util;

    // ==============================
    // STALL AND ACTIVITY COUNTERS
    // ==============================

    integer data_stalls_a, data_stalls_b;
    integer resource_stalls_a, resource_stalls_b;

    integer c_operand_wait_cycles;
    integer c_window_full_cycles;

    integer c_int_busy_cycles;
    integer c_fp_busy_cycles;
    integer c_lsu_busy_cycles;

    integer c_flush_cycles;
    integer operand_wait_found;

    integer mem_errors;

    // ==============================
    // RUN ONE BENCHMARK
    // ==============================

    task run_case;
        input integer id;

        integer k;

        begin
            $display("\n========================================");

            timeout = 0;
            errors = 0;
            mem_errors = 0;

            c_operand_wait_cycles = 0;
            c_window_full_cycles = 0;

            c_int_busy_cycles = 0;
            c_fp_busy_cycles = 0;
            c_lsu_busy_cycles = 0;

            c_flush_cycles = 0;

            data_stalls_a = 0;
            data_stalls_b = 0;
            resource_stalls_a = 0;
            resource_stalls_b = 0;

            // Clear memories
            for (k = 0; k < 256; k = k + 1) begin
                program_mem[k] = 0;
                init_mem[k] = 0;
            end

            // Load benchmark
            case (id)

                0: begin
                    $display("PROGRAM: array_plain");
                    $readmemh("Milestone4/programs/array_plain.hex", program_mem);
                    $readmemh("Milestone4/programs/array_init.hex", init_mem);
                end

                1: begin
                    $display("PROGRAM: array_unroll2");
                    $readmemh("Milestone4/programs/array_unroll2.hex", program_mem);
                    $readmemh("Milestone4/programs/array_init.hex", init_mem);
                end

                2: begin
                    $display("PROGRAM: array_unroll4");
                    $readmemh("Milestone4/programs/array_unroll4.hex", program_mem);
                    $readmemh("Milestone4/programs/array_init.hex", init_mem);
                end

                3: begin
                    $display("PROGRAM: bubble");
                    $readmemh("Milestone4/programs/bubble.hex", program_mem);
                    $readmemh("Milestone4/programs/bubble_init.hex", init_mem);
                end

                4: begin
                    $display("PROGRAM: dep_test");
                    $readmemh("Milestone4/programs/dep_test.hex", program_mem);
                    $readmemh("Milestone4/programs/dep_test_init.hex", init_mem);
                end

                5: begin
                    $display("PROGRAM: rename_test");
                    $readmemh("Milestone4/programs/rename_test.hex", program_mem);
                end

                default: begin
                    $display("ERROR: Invalid program ID");
                    $fatal(1, "Invalid program ID");
                end

            endcase

            // Load all three processors
            rst = 1;

            for (k = 0; k < 256; k = k + 1) begin

                dut_a.policy_ab.core.imem[k] = program_mem[k];
                dut_b.policy_ab.core.imem[k] = program_mem[k];
                dut_c.policy_c.core.imem[k] = program_mem[k];

                dut_a.policy_ab.core.dmem[k] = init_mem[k];
                dut_b.policy_ab.core.dmem[k] = init_mem[k];
                dut_c.policy_c.core.dmem[k] = init_mem[k];

            end

            repeat (3) @(negedge clk);
            rst = 0;

            // ==============================
            // SIMULATION AND SAMPLING
            // ==============================

            while (!(halted_a && halted_b && halted_c) &&
                   timeout < 20000) begin

                @(negedge clk);
                timeout = timeout + 1;

                if (!halted_c && !rst) begin

                    // Integer ALU occupancy
                    if (dut_c.policy_c.core.lane_busy[0] &&
                        dut_c.policy_c.core.lane_type[0] == 0)
                        c_int_busy_cycles = c_int_busy_cycles + 1;

                    if (dut_c.policy_c.core.lane_busy[1] &&
                        dut_c.policy_c.core.lane_type[1] == 0)
                        c_int_busy_cycles = c_int_busy_cycles + 1;

                    // FP occupancy
                    if ((dut_c.policy_c.core.lane_busy[0] &&
                         dut_c.policy_c.core.lane_type[0] == 1) ||
                        (dut_c.policy_c.core.lane_busy[1] &&
                         dut_c.policy_c.core.lane_type[1] == 1))
                        c_fp_busy_cycles = c_fp_busy_cycles + 1;

                    // LSU occupancy
                    if ((dut_c.policy_c.core.lane_busy[0] &&
                         dut_c.policy_c.core.lane_type[0] == 2) ||
                        (dut_c.policy_c.core.lane_busy[1] &&
                         dut_c.policy_c.core.lane_type[1] == 2))
                        c_lsu_busy_cycles = c_lsu_busy_cycles + 1;

                    // Instruction window full
                    if (dut_c.policy_c.core.count >= 16)
                        c_window_full_cycles =
                            c_window_full_cycles + 1;

                    // Operand waiting
                    operand_wait_found = 0;

                    for (k = 0; k < 16; k = k + 1) begin

                        if (dut_c.policy_c.core.valid[k] &&
                            !dut_c.policy_c.core.issued[k] &&
                            (!dut_c.policy_c.core.ready_a[k] ||
                             !dut_c.policy_c.core.ready_b[k]))
                            operand_wait_found = 1;

                    end

                    if (operand_wait_found)
                        c_operand_wait_cycles =
                            c_operand_wait_cycles + 1;

                    // Branch flush activity
                    if (dut_c.policy_c.core.flush)
                        c_flush_cycles = c_flush_cycles + 1;

                end
            end

            if (!(halted_a && halted_b && halted_c))
                $fatal(1, "At least one policy did not halt");

            // ==============================
            // READ A/B BLOCK COUNTERS
            // ==============================

            data_stalls_a =
                dut_a.policy_ab.core.data_block_cycles;

            data_stalls_b =
                dut_b.policy_ab.core.data_block_cycles;

            resource_stalls_a =
                dut_a.policy_ab.core.resource_block_cycles;

            resource_stalls_b =
                dut_b.policy_ab.core.resource_block_cycles;

            // ==============================
            // CPI AND IPC
            // ==============================

            if (completed_a != 0 && cycles_a != 0) begin
                cpi_a = cycles_a * 1.0 / completed_a;
                ipc_a = completed_a * 1.0 / cycles_a;
            end

            if (completed_b != 0 && cycles_b != 0) begin
                cpi_b = cycles_b * 1.0 / completed_b;
                ipc_b = completed_b * 1.0 / cycles_b;
            end

            if (completed_c != 0 && cycles_c != 0) begin
                cpi_c = cycles_c * 1.0 / completed_c;
                ipc_c = completed_c * 1.0 / cycles_c;
            end

            // ==============================
            // FUNCTIONAL UNIT UTILIZATION
            // ==============================

            if (cycles_c != 0) begin

                // Two integer ALUs
                c_int_util =
                    c_int_busy_cycles * 100.0 /
                    (2.0 * cycles_c);

                // One FP unit
                c_fp_util =
                    c_fp_busy_cycles * 100.0 /
                    cycles_c;

                // One LSU
                c_lsu_util =
                    c_lsu_busy_cycles * 100.0 /
                    cycles_c;

            end

            // ==============================
            // PERFORMANCE RESULTS
            // ==============================

            $display("\n--- PERFORMANCE ---");

            $display("Policy A: Cycles=%0d Instructions=%0d CPI=%0.3f IPC=%0.3f",
                     cycles_a, completed_a, cpi_a, ipc_a);

            $display("Policy B: Cycles=%0d Instructions=%0d CPI=%0.3f IPC=%0.3f",
                     cycles_b, completed_b, cpi_b, ipc_b);

            $display("Policy C: Cycles=%0d Instructions=%0d CPI=%0.3f IPC=%0.3f",
                     cycles_c, completed_c, cpi_c, ipc_c);

            // ==============================
            // SCALAR SPEEDUP
            // ==============================

            if (id == 5) begin

                speedup_a =
                    scalar_rename_cycles * 1.0 / cycles_a;

                speedup_b =
                    scalar_rename_cycles * 1.0 / cycles_b;

                speedup_c =
                    scalar_rename_cycles * 1.0 / cycles_c;

                $display("\n--- SPEEDUP OVER SCALAR M1 ---");
                $display("Policy A: %0.3fx", speedup_a);
                $display("Policy B: %0.3fx", speedup_b);
                $display("Policy C: %0.3fx", speedup_c);

            end
            else begin
                $display("Scalar speedup: N/A (no compatible M1 baseline)");
            end

            // ==============================
            // A/B BLOCK COUNTERS
            // ==============================

            $display("\n--- POLICY A/B BLOCK COUNTERS ---");

            $display("A data blocks:     %0d", data_stalls_a);
            $display("A resource blocks: %0d", resource_stalls_a);

            $display("B data blocks:     %0d", data_stalls_b);
            $display("B resource blocks: %0d", resource_stalls_b);

            // ==============================
            // POLICY C ACTIVITY
            // ==============================

            $display("\n--- POLICY C ACTIVITY ---");

            $display("Operand-wait cycles: %0d", c_operand_wait_cycles);
            $display("Full-window cycles:  %0d", c_window_full_cycles);

            $display("Integer ALU busy lane-cycles: %0d",
                     c_int_busy_cycles);

            $display("FP busy cycles:      %0d", c_fp_busy_cycles);
            $display("LSU busy cycles:     %0d", c_lsu_busy_cycles);

            $display("Branch flush cycles: %0d", c_flush_cycles);
            $display("Branch redirects:    %0d", redirects_c);

            // ==============================
            // UTILIZATION PERCENTAGES
            // ==============================

            $display("\n--- POLICY C FUNCTIONAL UNIT UTILIZATION ---");

            $display("Integer ALUs (combined): %0.2f%%", c_int_util);
            $display("Floating Point Unit:     %0.2f%%", c_fp_util);
            $display("Load/Store Unit:         %0.2f%%", c_lsu_util);

            // ==============================
            // MEMORY COMPARISON
            // ==============================

            for (k = 0; k < 256; k = k + 1) begin

                if (dut_a.policy_ab.core.dmem[k] !==
                    dut_b.policy_ab.core.dmem[k])
                    mem_errors = mem_errors + 1;

                if (dut_a.policy_ab.core.dmem[k] !==
                    dut_c.policy_c.core.dmem[k])
                    mem_errors = mem_errors + 1;

            end

            if (mem_errors == 0)
                $display("\nPASS: Final data memories match.");
            else
                $display("\nFAIL: %0d memory mismatches.", mem_errors);

            $display("========================================\n");

        end
    endtask

    // ==============================
    // RUN ALL SIX BENCHMARKS
    // ==============================

    initial begin

        scalar_rename_cycles = 12;
        rst = 1;

        run_case(0);
        run_case(1);
        run_case(2);
        run_case(3);
        run_case(4);
        run_case(5);

        $display("\n========================================");
        $display("ALL SIX BENCHMARKS COMPLETED.");
        $display("========================================");

        $finish;

    end

endmodule