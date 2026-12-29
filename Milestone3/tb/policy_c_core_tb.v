`timescale 1ns/1ps
// Golden reference test: random programs run on the Policy C core, and every
// committed instruction is compared with a simple one-at-a-time model.
module policy_c_core_tb;
  localparam LEN = 100, PROGRAMS = 50;
  reg clk = 0, reset = 1;
  always #5 clk = ~clk;

  reg [3:0]  p_op [0:LEN-1];
  reg [4:0]  p_rs [0:LEN-1], p_rt [0:LEN-1], p_rd [0:LEN-1];
  reg        p_ui [0:LEN-1];
  reg [31:0] p_imm[0:LEN-1];

  reg [31:0] pc = 0, next_pc;
  reg [3:0] op; reg [4:0] rs, rt, rd; reg use_imm; reg [31:0] imm;
  reg in_valid = 0;

  wire in_ready, commit, flush;
  wire [4:0] commit_rd;
  wire [31:0] commit_value, redirect_pc;

  policy_c_core dut(.clk(clk), .reset(reset), .in_valid(in_valid), .in_ready(in_ready),
    .pc(pc), .op(op), .rs(rs), .rt(rt), .rd(rd), .use_imm(use_imm), .imm(imm),
    .commit(commit), .commit_rd(commit_rd), .commit_value(commit_value),
    .flush(flush), .redirect_pc(redirect_pc));

  // front end: present the instruction at pc
  task fetch;
    begin
      in_valid = !reset && pc < LEN;
      if (pc < LEN) begin
        op = p_op[pc]; rs = p_rs[pc]; rt = p_rt[pc]; rd = p_rd[pc];
        use_imm = p_ui[pc]; imm = p_imm[pc];
      end
    end
  endtask

  // ---- reference model ----
  reg [31:0] regs [0:31];
  integer gpc, errors = 0, checked = 0, flushes = 0, early = 0;

  task check;
    reg [31:0] a, b, y; reg [4:0] dest; integer next;
    begin
      if (gpc >= LEN) begin
        errors = errors + 1; $display("FAIL: extra commit");
      end else begin
        a = regs[p_rs[gpc]];
        b = p_ui[gpc] ? p_imm[gpc] : regs[p_rt[gpc]];
        dest = (p_op[gpc] == 6) ? 5'd0 : p_rd[gpc];
        next = gpc + 1;
        case (p_op[gpc])
          0: y = a + b; 1: y = a - b; 2: y = a & b; 3: y = a | b; 4: y = a ^ b;
          5: y = a * b;
          default: begin y = (a == b); if (a == b) next = gpc + 1 + p_imm[gpc]; end
        endcase
        if (commit_rd !== dest || (dest != 0 && commit_value !== y)) begin
          errors = errors + 1;
          $display("FAIL: instruction %0d gave r%0d=%h, expected r%0d=%h",
                   gpc, commit_rd, commit_value, dest, y);
        end
        if (dest != 0) regs[dest] = y;
        gpc = next;
        checked = checked + 1;
      end
    end
  endtask

  integer n, i, seed = 447, limit;
  initial begin
    for (n = 0; n < PROGRAMS; n = n + 1) begin
      for (i = 0; i < LEN; i = i + 1) begin
        p_op[i]  = {$random(seed)} % 7;
        p_rs[i]  = {$random(seed)} % 8;   // few registers = many dependencies
        p_rt[i]  = {$random(seed)} % 8;
        p_rd[i]  = {$random(seed)} % 8;
        p_ui[i]  = (p_op[i] == 0) && ({$random(seed)} % 2);
        p_imm[i] = (p_op[i] == 6) ? {$random(seed)} % 4 : {$random(seed)} % 16;
      end
      reset = 1; in_valid = 0; pc = 0; gpc = 0;
      for (i = 0; i < 32; i = i + 1) regs[i] = 0;
      repeat (3) @(negedge clk);
      reset = 0;
      limit = 0;
      while (gpc < LEN && limit < 3000) begin
        fetch;
        #1;                                   // let signals settle
        if (commit) check;
        if (flush) flushes = flushes + 1;
        if (dut.wb_en && dut.wb_id != dut.rob.head) early = early + 1;
        if (flush) next_pc = redirect_pc;
        else if (in_valid && in_ready) next_pc = pc + 1;
        else next_pc = pc;
        @(negedge clk);                       // change pc away from the clock edge
        pc = next_pc;
        limit = limit + 1;
        if (errors > 5) $finish;
      end
      if (gpc < LEN) begin
        $display("FAIL: program %0d stopped at instruction %0d", n, gpc);
        $finish;
      end
    end
    $display("Programs: %0d  instructions checked: %0d", PROGRAMS, checked);
    $display("Branch flushes: %0d  results finished before an older one: %0d", flushes, early);
    if (errors == 0) $display("PASS: all commits match the reference model");
    else $display("FAIL: %0d errors", errors);
    $finish;
  end
endmodule
