`timescale 1ns/1ps
// Register alias table: which physical register currently holds R0..R31.
// Renames 2 instructions per cycle (instruction 1 is older than instruction 2).
module register_alias_table #(parameter PW=6)(
  input  wire          clk, reset,
  input  wire          flush,          // wrong branch: go back to the committed map
  // instruction 1
  input  wire [4:0]    rs1, rt1, rd1,
  input  wire          rename_en1,     // it writes rd1
  input  wire [PW-1:0] new_tag1,       // from the free list
  // instruction 2
  input  wire [4:0]    rs2, rt2, rd2,
  input  wire          rename_en2,
  input  wire [PW-1:0] new_tag2,
  // renamed sources, and the old destinations (saved in the reorder buffer)
  output wire [PW-1:0] ps1, pt1, ps2, pt2,
  output wire [PW-1:0] old_tag1, old_tag2,
  // from the reorder buffer when instructions commit
  input  wire          commit_en1, commit_en2,
  input  wire [4:0]    commit_rd1, commit_rd2,
  input  wire [PW-1:0] commit_tag1, commit_tag2
);
  reg [PW-1:0] map       [0:31];   // newest (speculative) mapping
  reg [PW-1:0] committed [0:31];   // mapping of committed instructions only
  integer i;

  wire write1 = rename_en1 && (rd1 != 0);
  wire write2 = rename_en2 && (rd2 != 0);

  assign ps1      = map[rs1];
  assign pt1      = map[rt1];
  assign old_tag1 = map[rd1];
  // instruction 2 must see instruction 1's new register
  assign ps2      = (write1 && rs2 == rd1) ? new_tag1 : map[rs2];
  assign pt2      = (write1 && rt2 == rd1) ? new_tag1 : map[rt2];
  assign old_tag2 = (write1 && rd2 == rd1) ? new_tag1 : map[rd2];

  // committed map including this cycle's commits (the younger one wins)
  reg [PW-1:0] next_committed;
  always @(posedge clk) begin
    for (i = 0; i < 32; i = i + 1) begin
      next_committed = committed[i];
      if (commit_en1 && commit_rd1 == i && i != 0) next_committed = commit_tag1;
      if (commit_en2 && commit_rd2 == i && i != 0) next_committed = commit_tag2;

      if (reset) begin
        map[i]       <= i;
        committed[i] <= i;
      end else begin
        committed[i] <= next_committed;
        if (flush)                    map[i] <= next_committed;
        else if (write2 && rd2 == i)  map[i] <= new_tag2;
        else if (write1 && rd1 == i)  map[i] <= new_tag1;
      end
    end
  end
endmodule
