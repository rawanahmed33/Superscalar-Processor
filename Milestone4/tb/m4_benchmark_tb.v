
`timescale 1ns/1ps

module m4_benchmark_tb;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    wire halted_a, halted_b, halted_c;
    wire [31:0] pc_a, pc_b, pc_c;
    wire issue0_a, issue1_a, done0_a, done1_a;
    wire issue0_b, issue1_b, done0_b, done1_b;
    wire issue0_c, issue1_c, done0_c, done1_c;

    wire [31:0] cycles_a, cycles_b, cycles_c;
    wire [31:0] completed_a, completed_b, completed_c;
    wire [31:0] redirects_a, redirects_b, redirects_c;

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

    reg [31:0] program_mem [0:255];
    reg [31:0] init_mem [0:255];

    integer test_number;

    task run_case;
        input integer program_id;
        input integer init_id;

        integer j;
        integer timeout;
        integer errors;
        real cpi_a, cpi_b, cpi_c;
        real ipc_a, ipc_b, ipc_c;

        begin
            rst = 1;

            // Clear temporary memories.
            for (j = 0; j < 256; j = j + 1) begin
                program_mem[j] = 0;
                init_mem[j] = 0;
            end

            // Load the selected executable program.
            case (program_id)
                0: $readmemh("Milestone4/programs/array_plain.hex", program_mem);
                1: $readmemh("Milestone4/programs/array_unroll2.hex", program_mem);
                2: $readmemh("Milestone4/programs/array_unroll4.hex", program_mem);
                3: $readmemh("Milestone4/programs/bubble.hex", program_mem);
                4: $readmemh("Milestone4/programs/dep_test.hex", program_mem);
                5: $readmemh("Milestone4/programs/rename_test.hex", program_mem);
                default: $fatal(1, "Invalid program ID");
            endcase

            // Load the matching data initialization file.
            case (init_id)
                1: $readmemh("Milestone4/programs/array_init.hex", init_mem);
                2: $readmemh("Milestone4/programs/bubble_init.hex", init_mem);
                3: $readmemh("Milestone4/programs/dep_test_init.hex", init_mem);
                default: begin
                    // No data initialization file for this program.
                end
            endcase

            // Load identical instruction and data memories into all CPUs.
            for (j = 0; j < 256; j = j + 1) begin
                dut_a.policy_ab.core.imem[j] = program_mem[j];
                dut_b.policy_ab.core.imem[j] = program_mem[j];
                dut_c.policy_c.core.imem[j] = program_mem[j];

                dut_a.policy_ab.core.dmem[j] = init_mem[j];
                dut_b.policy_ab.core.dmem[j] = init_mem[j];
                dut_c.policy_c.core.dmem[j] = init_mem[j];
            end

            // Reset all three CPUs.
            repeat (3) @(negedge clk);
            rst = 0;

            // Wait for all three policies to halt.
            timeout = 0;
            while (!(halted_a && halted_b && halted_c) &&
                   timeout < 20000) begin
                @(negedge clk);
                timeout = timeout + 1;
            end

            if (!(halted_a && halted_b && halted_c)) begin
    $display("FAIL: timeout in program ID %0d", program_id);

    $display("Halted A=%b B=%b C=%b",
             halted_a, halted_b, halted_c);

    $display("PC A=%h, PC B=%h, PC C=%h",
             pc_a, pc_b, pc_c);

    $display("Cycles A=%0d, B=%0d, C=%0d",
             cycles_a, cycles_b, cycles_c);

    $display("Branch redirects A=%0d, B=%0d, C=%0d",
             redirects_a, redirects_b, redirects_c);

    $display("First 8 data-memory words (Policy A):");
    for (j = 0; j < 8; j = j + 1)
        $display("dmem[%0d] = %h",
                 j, dut_a.policy_ab.core.dmem[j]);

    $fatal(1, "Benchmark stopped.");
end

            // Calculate performance metrics.
            cpi_a = 1.0 * cycles_a / completed_a;
            cpi_b = 1.0 * cycles_b / completed_b;
            cpi_c = 1.0 * cycles_c / completed_c;

            ipc_a = 1.0 * completed_a / cycles_a;
            ipc_b = 1.0 * completed_b / cycles_b;
            ipc_c = 1.0 * completed_c / cycles_c;

            // Compare final data memory across policies.
            errors = 0;
            for (j = 0; j < 256; j = j + 1) begin
                if (dut_a.policy_ab.core.dmem[j] !==
                    dut_b.policy_ab.core.dmem[j] ||
                    dut_a.policy_ab.core.dmem[j] !==
                    dut_c.policy_c.core.dmem[j]) begin
                    errors = errors + 1;
                    if (errors <= 5)
                        $display("Memory mismatch at word %0d", j);
                end
            end

            $display("");
            $display("========================================");
            $display("PROGRAM ID: %0d", program_id);
            $display("========================================");

            $display("Policy A: cycles=%0d instructions=%0d CPI=%0.3f IPC=%0.3f",
                     cycles_a, completed_a, cpi_a, ipc_a);

            $display("Policy B: cycles=%0d instructions=%0d CPI=%0.3f IPC=%0.3f",
                     cycles_b, completed_b, cpi_b, ipc_b);

            $display("Policy C: cycles=%0d instructions=%0d CPI=%0.3f IPC=%0.3f",
                     cycles_c, completed_c, cpi_c, ipc_c);

            if (errors == 0)
                $display("PASS: final data memories match across policies");
            else
                $display("WARNING: %0d data-memory mismatches", errors);

            $display("========================================");

        end
    endtask

    initial begin
        test_number = 0;

        // Program ID, data initialization ID:
        // 0 = array_plain,   1 = array_init
        // 1 = array_unroll2, 1 = array_init
        // 2 = array_unroll4, 1 = array_init
        // 3 = bubble,        2 = bubble_init
        // 4 = dep_test,      3 = dep_test_init
        // 5 = rename_test,   0 = no initialization

        run_case(0, 1);
        run_case(1, 1);
        run_case(2, 1);
        run_case(3, 2);
        run_case(4, 3);
        run_case(5, 0);

        $display("");
        $display("ALL SIX PROGRAMS FINISHED.");
        $display("Review the results above before accepting the benchmark.");
        $finish;
    end

endmodule
