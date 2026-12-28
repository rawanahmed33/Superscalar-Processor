`timescale 1ns/1ps

module scalar_cpu(
  input clk,
  input rst
);
  // Memories
  reg [31:0] imem [0:255];
  reg [31:0] dmem [0:255];

  // PC & Halt
  reg [31:0] pc;
  reg halted;

  // IF/ID pipeline registers
  reg [31:0] if_id_pc_plus4;
  reg [31:0] if_id_instr;

  // ID/EX pipeline registers
  reg [31:0] id_ex_pc_plus4;
  reg [31:0] id_ex_rs1_data, id_ex_rs2_data, id_ex_imm;
  reg [4:0]  id_ex_rs1, id_ex_rs2, id_ex_rd;
  reg [3:0]  id_ex_alu_ctrl;
  reg        id_ex_alu_src;
  reg        id_ex_reg_write;
  reg        id_ex_mem_read, id_ex_mem_write, id_ex_mem_to_reg;
  reg        id_ex_branch, id_ex_halt;

  // EX/MEM pipeline registers
  reg [31:0] ex_mem_alu_out, ex_mem_rs2_data;
  reg [4:0]  ex_mem_rd;
  reg        ex_mem_reg_write;
  reg        ex_mem_mem_read, ex_mem_mem_write, ex_mem_mem_to_reg;
  reg        ex_mem_halt;

  // MEM/WB pipeline registers
  reg [31:0] mem_wb_alu_out, mem_wb_mem_data;
  reg [4:0]  mem_wb_rd;
  reg        mem_wb_reg_write, mem_wb_mem_to_reg;
  reg        mem_wb_halt;

  // ---------- IF Stage ----------
  wire [31:0] if_instr    = imem[pc[9:2]];
  wire [31:0] if_pc_plus4 = pc + 32'd4;

  // ---------- ID Stage ----------
  wire [5:0]  id_op    = if_id_instr[31:26];
  wire [4:0]  id_rs1   = if_id_instr[25:21];
  wire [4:0]  id_rs2   = if_id_instr[20:16];
  wire [4:0]  id_rd_r  = if_id_instr[15:11];
  wire [5:0]  id_funct = if_id_instr[5:0];
  wire [31:0] id_imm   = {{16{if_id_instr[15]}}, if_id_instr[15:0]};

  wire [31:0] id_rf_rd1, id_rf_rd2;
  wire [31:0] wb_data = mem_wb_mem_to_reg ? mem_wb_mem_data : mem_wb_alu_out;

  register_file rf (
    .clk(clk),
    .rst(rst),
    .rs1(id_rs1),
    .rs2(id_rs2),
    .rd1(id_rf_rd1),
    .rd2(id_rf_rd2),
    .reg_write(mem_wb_reg_write),
    .rd(mem_wb_rd),
    .wd(wb_data)
  );

  // Control Decoder
  reg [3:0] id_alu_ctrl;
  reg       id_alu_src, id_reg_write, id_mem_read, id_mem_write, id_mem_to_reg;
  reg       id_branch, id_halt;
  reg [4:0] id_rd;

  always @(*) begin
    id_alu_ctrl   = 4'h0;
    id_alu_src    = 1'b0;
    id_reg_write  = 1'b0;
    id_mem_read   = 1'b0;
    id_mem_write  = 1'b0;
    id_mem_to_reg = 1'b0;
    id_branch     = 1'b0;
    id_halt       = 1'b0;
    id_rd         = id_rs2;

    case (id_op)
      6'h00: begin // R-type
        id_rd        = id_rd_r;
        id_reg_write = (if_id_instr != 32'd0);
        case (id_funct)
          6'h20: id_alu_ctrl = 4'h0; // ADD
          6'h22: id_alu_ctrl = 4'h1; // SUB
          6'h24: id_alu_ctrl = 4'h2; // AND
          6'h25: id_alu_ctrl = 4'h3; // OR
          6'h26: id_alu_ctrl = 4'h4; // XOR
          default: id_alu_ctrl = 4'h0;
        endcase
      end
      6'h08: begin // ADDI
        id_rd        = id_rs2;
        id_alu_src   = 1'b1;
        id_reg_write = 1'b1;
        id_alu_ctrl  = 4'h0;
      end
      6'h23: begin // LW
        id_rd         = id_rs2;
        id_alu_src    = 1'b1;
        id_reg_write  = 1'b1;
        id_mem_read   = 1'b1;
        id_mem_to_reg = 1'b1;
        id_alu_ctrl   = 4'h0;
      end
      6'h2b: begin // SW
        id_alu_src   = 1'b1;
        id_mem_write = 1'b1;
        id_alu_ctrl  = 4'h0;
      end
      6'h04: begin // BEQ
        id_branch   = 1'b1;
        id_alu_ctrl = 4'h1;
      end
      6'h3f: begin // HALT
        id_halt = 1'b1;
      end
      default: ;
    endcase
  end

  // Load-Use Hazard Detection
  wire stall_load_use = id_ex_mem_read &&
                        ((id_ex_rd == id_rs1 && id_rs1 != 5'd0) ||
                         (id_ex_rd == id_rs2 && id_rs2 != 5'd0));

  // ---------- EX Stage ----------
  reg [1:0] fwd_a, fwd_b;
  always @(*) begin
    fwd_a = 2'b00;
    fwd_b = 2'b00;

    if (ex_mem_reg_write && ex_mem_rd != 5'd0 && ex_mem_rd == id_ex_rs1)
      fwd_a = 2'b10;
    else if (mem_wb_reg_write && mem_wb_rd != 5'd0 && mem_wb_rd == id_ex_rs1)
      fwd_a = 2'b01;

    if (ex_mem_reg_write && ex_mem_rd != 5'd0 && ex_mem_rd == id_ex_rs2)
      fwd_b = 2'b10;
    else if (mem_wb_reg_write && mem_wb_rd != 5'd0 && mem_wb_rd == id_ex_rs2)
      fwd_b = 2'b01;
  end

  wire [31:0] ex_op_a = (fwd_a == 2'b10) ? ex_mem_alu_out :
                        (fwd_a == 2'b01) ? wb_data :
                                           id_ex_rs1_data;

  wire [31:0] ex_rs2_fwd = (fwd_b == 2'b10) ? ex_mem_alu_out :
                           (fwd_b == 2'b01) ? wb_data :
                                              id_ex_rs2_data;

  wire [31:0] ex_op_b = id_ex_alu_src ? id_ex_imm : ex_rs2_fwd;

  wire [31:0] ex_alu_result;
  wire        ex_zero;

  alu alu_inst (
    .a(ex_op_a),
    .b(ex_op_b),
    .alu_ctrl(id_ex_alu_ctrl),
    .result(ex_alu_result),
    .zero(ex_zero)
  );

  wire        branch_taken  = id_ex_branch && ex_zero;
  wire [31:0] branch_target = id_ex_pc_plus4 + (id_ex_imm << 2);

  // ---------- MEM Stage ----------
  wire [31:0] mem_rdata = ex_mem_mem_read ? dmem[ex_mem_alu_out[9:2]] : 32'd0;

  // ---------- Sequential Updates ----------
  always @(posedge clk) begin
    if (rst) begin
      pc              <= 32'd0;
      halted          <= 1'b0;
      if_id_pc_plus4  <= 32'd0;
      if_id_instr     <= 32'd0;

      id_ex_pc_plus4  <= 32'd0;
      id_ex_rs1_data  <= 32'd0;
      id_ex_rs2_data  <= 32'd0;
      id_ex_imm       <= 32'd0;
      id_ex_rs1       <= 5'd0;
      id_ex_rs2       <= 5'd0;
      id_ex_rd        <= 5'd0;
      id_ex_alu_ctrl  <= 4'h0;
      id_ex_alu_src   <= 1'b0;
      id_ex_reg_write <= 1'b0;
      id_ex_mem_read  <= 1'b0;
      id_ex_mem_write <= 1'b0;
      id_ex_mem_to_reg<= 1'b0;
      id_ex_branch    <= 1'b0;
      id_ex_halt      <= 1'b0;

      ex_mem_alu_out  <= 32'd0;
      ex_mem_rs2_data <= 32'd0;
      ex_mem_rd       <= 5'd0;
      ex_mem_reg_write<= 1'b0;
      ex_mem_mem_read <= 1'b0;
      ex_mem_mem_write<= 1'b0;
      ex_mem_mem_to_reg <= 1'b0;
      ex_mem_halt     <= 1'b0;

      mem_wb_alu_out  <= 32'd0;
      mem_wb_mem_data <= 32'd0;
      mem_wb_rd       <= 5'd0;
      mem_wb_reg_write<= 1'b0;
      mem_wb_mem_to_reg <= 1'b0;
      mem_wb_halt     <= 1'b0;
    end else if (!halted) begin
      // PC & IF/ID
      if (branch_taken) begin
        pc             <= branch_target;
        if_id_pc_plus4 <= 32'd0;
        if_id_instr    <= 32'd0;
      end else if (stall_load_use) begin
        pc             <= pc;
        if_id_pc_plus4 <= if_id_pc_plus4;
        if_id_instr    <= if_id_instr;
      end else if (!id_halt && !id_ex_halt && !ex_mem_halt) begin
        pc             <= if_pc_plus4;
        if_id_pc_plus4 <= if_pc_plus4;
        if_id_instr    <= if_instr;
      end

      // ID/EX
      if (branch_taken || stall_load_use) begin
        id_ex_pc_plus4   <= 32'd0;
        id_ex_rs1_data   <= 32'd0;
        id_ex_rs2_data   <= 32'd0;
        id_ex_imm        <= 32'd0;
        id_ex_rs1        <= 5'd0;
        id_ex_rs2        <= 5'd0;
        id_ex_rd         <= 5'd0;
        id_ex_alu_ctrl   <= 4'h0;
        id_ex_alu_src    <= 1'b0;
        id_ex_reg_write  <= 1'b0;
        id_ex_mem_read   <= 1'b0;
        id_ex_mem_write  <= 1'b0;
        id_ex_mem_to_reg <= 1'b0;
        id_ex_branch     <= 1'b0;
        id_ex_halt       <= 1'b0;
      end else begin
        id_ex_pc_plus4   <= if_id_pc_plus4;
        id_ex_rs1_data   <= id_rf_rd1;
        id_ex_rs2_data   <= id_rf_rd2;
        id_ex_imm        <= id_imm;
        id_ex_rs1        <= id_rs1;
        id_ex_rs2        <= id_rs2;
        id_ex_rd         <= id_rd;
        id_ex_alu_ctrl   <= id_alu_ctrl;
        id_ex_alu_src    <= id_alu_src;
        id_ex_reg_write  <= id_reg_write;
        id_ex_mem_read   <= id_mem_read;
        id_ex_mem_write  <= id_mem_write;
        id_ex_mem_to_reg <= id_mem_to_reg;
        id_ex_branch     <= id_branch;
        id_ex_halt       <= id_halt;
      end

      // EX/MEM
      ex_mem_alu_out    <= ex_alu_result;
      ex_mem_rs2_data   <= ex_rs2_fwd;
      ex_mem_rd         <= id_ex_rd;
      ex_mem_reg_write  <= id_ex_reg_write;
      ex_mem_mem_read   <= id_ex_mem_read;
      ex_mem_mem_write  <= id_ex_mem_write;
      ex_mem_mem_to_reg <= id_ex_mem_to_reg;
      ex_mem_halt       <= id_ex_halt;

      // MEM write
      if (ex_mem_mem_write)
        dmem[ex_mem_alu_out[9:2]] <= ex_mem_rs2_data;

      // MEM/WB
      mem_wb_alu_out    <= ex_mem_alu_out;
      mem_wb_mem_data   <= mem_rdata;
      mem_wb_rd         <= ex_mem_rd;
      mem_wb_reg_write  <= ex_mem_reg_write;
      mem_wb_mem_to_reg <= ex_mem_mem_to_reg;
      mem_wb_halt       <= ex_mem_halt;

      if (mem_wb_halt)
        halted <= 1'b1;
    end
  end
endmodule
