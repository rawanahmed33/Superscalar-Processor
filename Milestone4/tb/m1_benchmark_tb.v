
`timescale 1ns/1ps

module m1_benchmark_tb;

    reg clk = 0;
    reg rst = 1;
    always #5 clk = ~clk;

    scalar_cpu m1(
        .clk(clk),
        .rst(rst)
    );

    integer cycles;
    integer timeout;
    integer i;

    initial begin
        cycles = 0;
        timeout = 0;

        // Clear instruction and data memories.
        for (i = 0; i < 256; i = i + 1) begin
            m1.imem[i] = 0;
            m1.dmem[i] = 0;
        end

        // Load rename_test program.
        $readmemh("Milestone4/programs/rename_test.hex", m1.imem);

        // Reset CPU.
        repeat (3) @(negedge clk);
        rst = 0;

        // Count execution cycles until HALT.
        while (!m1.halted && timeout < 20000) begin
            @(negedge clk);
            cycles = cycles + 1;
            timeout = timeout + 1;
        end

        if (!m1.halted)
            $fatal(1, "M1 timeout");

        $display("");
        $display("M1 SCALAR - RENAME TEST");
        $display("Cycles: %0d", cycles);

        $display("R1=%0d", m1.rf.regs[1]);
        $display("R2=%0d", m1.rf.regs[2]);
        $display("R3=%0d", m1.rf.regs[3]);
        $display("R4=%0d", m1.rf.regs[4]);
        $display("R5=%0d", m1.rf.regs[5]);

        $display("Expected: R1=5 R2=7 R3=3 R4=7 R5=12");

        $finish;
    end

endmodule
