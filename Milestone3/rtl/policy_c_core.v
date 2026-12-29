`timescale 1ns/1ps
// Policy C core: one instruction renamed per cycle, issued out of order,
// committed in order. Uses the team's RAT, free list, PRF, RS and ROB.
// ALU operations take 1 cycle and MUL takes 3, so results finish out of order.
// Branches are predicted not taken; a taken branch flushes after it commits.
module policy_c_core(
  input  wire        clk, reset,
  // next instruction from the front end
  input  wire        in_valid,
  output wire        in_ready,
  input  wire [31:0] pc,
  input  wire [3:0]  op,          // 0 ADD 1 SUB 2 AND 3 OR 4 XOR 5 MUL 6 BEQ
  input  wire [4:0]  rs, rt, rd,
  input  wire        use_imm,     // second operand is imm (ADDI)
  input  wire [31:0] imm,         // BEQ: offset counted in instructions
  // committed results, in program order
  output wire        commit,
  output wire [4:0]  commit_rd,   // 0 = no register written
  output wire [31:0] commit_value,
  output reg         flush,
  output reg  [31:0] redirect_pc
);
  localparam MUL = 4'd5, BEQ = 4'd6;

  // ---------- rename / dispatch ----------
  wire has_dest = (op != BEQ) && (rd != 0);
  wire [5:0] new_tag, ps, pt, old_tag;
  wire free_ok, rob_ready, rs_full;
  wire [2:0] rob_id;
  assign in_ready = free_ok && rob_ready && !rs_full && !flush;
  wire go = in_valid && in_ready;

  // ---------- commit ----------
  wire commit_valid;
  wire [2:0] commit_id;
  wire [5:0] c_arch, c_new, c_old;
  assign commit    = commit_valid;
  assign commit_rd = c_arch[4:0];
  wire c_writes = commit && (c_arch != 0);

  // ---------- extra information, one slot per ROB entry ----------
  reg [5:0]  phys_of   [0:7];
  reg        is_branch [0:7];
  reg [31:0] target_of [0:7];

  // ---------- issue / execute ----------
  wire        issue_valid;
  wire [3:0]  issue_op;
  wire [5:0]  issue_dst;            // holds the ROB number
  wire [31:0] a, b;
  reg         m1_v, m2_v;
  reg  [2:0]  m1_id, m2_id;
  reg  [31:0] m1_d, m2_d;

  wire issue_ready = !flush && !m2_v;     // only one result per cycle
  wire fire = issue_valid && issue_ready;

  reg [31:0] y;
  always @* case (issue_op)
    4'd0: y = a + b;
    4'd1: y = a - b;
    4'd2: y = a & b;
    4'd3: y = a | b;
    4'd4: y = a ^ b;
    default: y = (a == b);          // BEQ: 1 = taken
  endcase

  // ---------- write-back: a finished MUL, or the ALU ----------
  wire        wb_en  = !flush && (m2_v || (fire && issue_op != MUL));
  wire [2:0]  wb_id  = m2_v ? m2_id : issue_dst[2:0];
  wire [31:0] wb_val = m2_v ? m2_d  : y;
  wire [5:0]  wb_tag = phys_of[wb_id];
  wire        wb_reg = wb_en && (wb_tag != 0);

  always @(posedge clk) begin
    if (reset || flush) begin
      m1_v <= 0; m2_v <= 0;
    end else begin
      m1_v <= fire && issue_op == MUL; m1_id <= issue_dst[2:0]; m1_d <= a * b;
      m2_v <= m1_v; m2_id <= m1_id; m2_d <= m1_d;
    end
    if (go) begin
      phys_of[rob_id]   <= has_dest ? new_tag : 6'd0;
      is_branch[rob_id] <= (op == BEQ);
      target_of[rob_id] <= pc + 1 + imm;
    end
    flush <= !reset && commit && is_branch[commit_id] && commit_value[0];
    redirect_pc <= target_of[commit_id];
  end

  // ---------- team modules ----------
  register_alias_table rat(.clk(clk), .reset(reset), .flush(flush),
    .rs1(rs), .rt1(rt), .rd1(rd), .rename_en1(go && has_dest), .new_tag1(new_tag),
    .rs2(5'd0), .rt2(5'd0), .rd2(5'd0), .rename_en2(1'b0), .new_tag2(6'd0),
    .ps1(ps), .pt1(pt), .ps2(), .pt2(), .old_tag1(old_tag), .old_tag2(),
    .commit_en1(c_writes), .commit_en2(1'b0), .commit_rd1(commit_rd), .commit_rd2(5'd0),
    .commit_tag1(c_new), .commit_tag2(6'd0));

  free_list fl(.clk(clk), .reset(reset),
    .alloc_en(go && has_dest), .alloc_en2(1'b0),
    .alloc_valid(free_ok), .alloc_valid2(), .alloc_tag(new_tag), .alloc_tag2(),
    .free_en(c_writes), .free_en2(1'b0), .free_tag(c_old), .free_tag2(6'd0),
    .used_tag(c_new), .used_tag2(6'd0), .flush(flush));

  wire [31:0] da, db;
  wire ra, rb;
  physical_register_file prf(.clk(clk), .reset(reset),
    .alloc_en(go && has_dest), .alloc_en2(1'b0), .alloc_tag(new_tag), .alloc_tag2(6'd0),
    .write_en(wb_reg), .write_en2(1'b0), .write_tag(wb_tag), .write_tag2(6'd0),
    .write_data(wb_val), .write_data2(32'd0),
    .read_tag1(ps), .read_tag2(pt), .read_tag3(6'd0), .read_tag4(6'd0),
    .read_data1(da), .read_data2(db), .read_data3(), .read_data4(),
    .read_ready1(ra), .read_ready2(rb), .read_ready3(), .read_ready4());

  reservation_station station(.clk(clk), .reset(reset), .flush(flush),
    .insert_en(go), .insert_op(op), .insert_dst({3'b000, rob_id}),
    .insert_src1_ready(ra), .insert_src1(da),
    .insert_src2_ready(use_imm || rb), .insert_src2(use_imm ? imm : db),
    .insert_src1_tag(ps), .insert_src2_tag(pt),
    .broadcast_en(wb_reg), .broadcast_tag(wb_tag), .broadcast_value(wb_val),
    .issue_ready(issue_ready), .issue_valid(issue_valid), .issue_index(),
    .issue_op(issue_op), .issue_dst(issue_dst), .issue_src1(a), .issue_src2(b),
    .clear_en(1'b0), .clear_index(2'd0), .full(rs_full));

  reorder_buffer rob(.clk(clk), .reset(reset), .flush(flush),
    .alloc_en(go), .alloc_arch_dst(has_dest ? {1'b0, rd} : 6'd0),
    .alloc_phys_dst(has_dest ? new_tag : 6'd0), .alloc_old_dst(old_tag),
    .alloc_ready(rob_ready), .alloc_id(rob_id),
    .complete_en(wb_en), .complete_id(wb_id), .complete_value(wb_val),
    .commit_ready(1'b1), .commit_valid(commit_valid), .commit_id(commit_id),
    .commit_value(commit_value), .commit_arch_dst(c_arch),
    .commit_phys_dst(c_new), .commit_old_dst(c_old));
endmodule
