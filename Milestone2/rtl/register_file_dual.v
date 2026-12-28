module register_file_dual(
    input clk,
    input rst,

    // Instruction 0 read ports
    input [4:0] rs0, rt0,
    output [31:0] a0, b0,

    // Instruction 1 read ports
    input [4:0] rs1, rt1,
    output [31:0] a1, b1,

    // Instruction 0 write port
    input we0,
    input [4:0] rd0,
    input [31:0] wd0,

    // Instruction 1 write port
    input we1,
    input [4:0] rd1,
    input [31:0] wd1
);

    reg [31:0] regs [0:31];
    integer i;

    // Four read ports
    assign a0 = (rs0 == 0) ? 32'd0 : regs[rs0];
    assign b0 = (rt0 == 0) ? 32'd0 : regs[rt0];

    assign a1 = (rs1 == 0) ? 32'd0 : regs[rs1];
    assign b1 = (rt1 == 0) ? 32'd0 : regs[rt1];

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1)
                regs[i] <= 0;
        end
        else begin

            // Write result of instruction 0
            if (we0 && rd0 != 0)
                regs[rd0] <= wd0;

            // Write result of instruction 1
            if (we1 && rd1 != 0)
                regs[rd1] <= wd1;

        end
    end

endmodule
