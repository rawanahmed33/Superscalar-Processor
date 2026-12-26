// Minimal single-cycle datapath scaffold for Milestone 1 integration.
// It provides fetch/decode/register-read/execute/memory/write-back sequencing;
// extend the control and pipeline registers to match your final five-stage design.
module scalar_cpu(input clk, input rst);
  reg [31:0] pc;
  reg [31:0] imem [0:255];
  reg [31:0] dmem [0:255];
  reg [31:0] regs [0:31];
  reg halted;
  wire [31:0] instr = imem[pc[9:2]];
  wire [5:0] op = instr[31:26];
  wire [4:0] rs = instr[25:21], rt = instr[20:16], rd = instr[15:11];
  wire [15:0] imm = instr[15:0];
  reg [31:0] a,b,alu_result,write_data;
  reg [4:0] write_reg;
  reg reg_write;
  integer i;
  always @(posedge clk) begin
    if (rst) begin
      pc <= 0; halted <= 0;
      for (i=0;i<32;i=i+1) regs[i] <= 0;
    end else if (!halted) begin
      a = (rs==0) ? 0 : regs[rs];
      b = (rt==0) ? 0 : regs[rt];
      reg_write = 0; write_reg = rt; write_data = 0;
      case (op)
        6'h08: begin write_reg=rt; write_data=a+{{16{imm[15]}},imm}; reg_write=1; end // ADDI
        6'h23: begin write_reg=rt; write_data=dmem[(a+{{16{imm[15]}},imm}) >> 2]; reg_write=1; end
        6'h2b: dmem[(a+{{16{imm[15]}},imm}) >> 2] <= b;
        6'h00: begin
          write_reg=rd; reg_write=1;
          case (instr[5:0])
            6'h20: write_data=a+b;
            6'h22: write_data=a-b;
            6'h24: write_data=a&b;
            6'h25: write_data=a|b;
            6'h26: write_data=a^b;
            default: write_data=0;
          endcase
        end
        6'h3f: halted <= 1;
        default: ;
      endcase
      if (reg_write && write_reg!=0) regs[write_reg] <= write_data;
      pc <= pc + 4;
    end
  end
endmodule
