module register_file(input clk, input rst,
  input [4:0] rs1, input [4:0] rs2, output [31:0] rd1, output [31:0] rd2,
  input reg_write, input [4:0] rd, input [31:0] wd);
  reg [31:0] regs [0:31]; integer i;
  assign rd1 = (rs1 == 0) ? 32'd0 : regs[rs1];
  assign rd2 = (rs2 == 0) ? 32'd0 : regs[rs2];
  always @(posedge clk) begin
    if (rst) begin
      for (i=0;i<32;i=i+1) regs[i] <= 0;
    end else if (reg_write && rd != 0) regs[rd] <= wd;
  end
endmodule
