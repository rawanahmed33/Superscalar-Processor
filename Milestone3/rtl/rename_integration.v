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
`timescale 1ns/1ps
// Free list: remembers which physical registers are unused.
// Can give out 2 and take back 2 registers per clock cycle.
module free_list #(parameter PHYS=64, PW=6)(
  input  wire          clk, reset,
  // give out (for the older and the younger instruction)
  input  wire          alloc_en, alloc_en2,
  output reg           alloc_valid, alloc_valid2,
  output reg  [PW-1:0] alloc_tag, alloc_tag2,
  // take back (from the reorder buffer at commit)
  input  wire          free_en, free_en2,
  input  wire [PW-1:0] free_tag, free_tag2,     // OLD register of the committing instruction
  input  wire [PW-1:0] used_tag, used_tag2,     // NEW register of the committing instruction
  input  wire          flush                    // wrong branch: cancel uncommitted allocations
);
  reg [PHYS-1:0] free_bits;   // 1 = register is free
  reg [PHYS-1:0] committed_free;   // free list counting committed instructions only
  reg [PHYS-1:0] next_committed;
  integer i;

  // Find the two lowest free registers
  always @* begin
    alloc_valid = 0;  alloc_tag = 0;
    alloc_valid2 = 0; alloc_tag2 = 0;
    for (i = 1; i < PHYS; i = i + 1) begin
      if (free_bits[i]) begin
        if (!alloc_valid)       begin alloc_valid = 1;  alloc_tag = i;  end
        else if (!alloc_valid2) begin alloc_valid2 = 1; alloc_tag2 = i; end
      end
    end
  end

  // committed list after this cycle's commits (older first, then younger)
  always @* begin
    next_committed = committed_free;
    if (free_en) begin
      next_committed[used_tag] = 1'b0;
      if (free_tag != 0) next_committed[free_tag] = 1'b1;
    end
    if (free_en2) begin
      next_committed[used_tag2] = 1'b0;
      if (free_tag2 != 0) next_committed[free_tag2] = 1'b1;
    end
  end

  always @(posedge clk) begin
    if (reset) begin
      // P0-P31 hold R0-R31 at the start, so only P32 and up are free
      for (i = 0; i < PHYS; i = i + 1) begin
        free_bits[i]      <= (i >= 32);
        committed_free[i] <= (i >= 32);
      end
    end else begin
      committed_free <= next_committed;
      if (flush) free_bits <= next_committed;
      else begin
        if (alloc_en  && alloc_valid)  free_bits[alloc_tag]  <= 1'b0;
        if (alloc_en2 && alloc_valid2) free_bits[alloc_tag2] <= 1'b0;
        // Any register except P0 (always zero) can come back
        if (free_en  && free_tag  != 0) free_bits[free_tag]  <= 1'b1;
        if (free_en2 && free_tag2 != 0) free_bits[free_tag2] <= 1'b1;
      end
    end
  end
endmodule
`timescale 1ns/1ps
// Physical register file: a value and a "ready" bit for each physical register.
// 4 reads (2 instructions x 2 sources), 2 new destinations, 2 results per cycle.
module physical_register_file #(parameter PHYS=64, PW=6)(
  input  wire          clk, reset,
  // rename gave out these registers: their value is not ready yet
  input  wire          alloc_en, alloc_en2,
  input  wire [PW-1:0] alloc_tag, alloc_tag2,
  // results coming from the execution units
  input  wire          write_en, write_en2,
  input  wire [PW-1:0] write_tag, write_tag2,
  input  wire [31:0]   write_data, write_data2,
  // source reads
  input  wire [PW-1:0] read_tag1, read_tag2, read_tag3, read_tag4,
  output wire [31:0]   read_data1, read_data2, read_data3, read_data4,
  output wire          read_ready1, read_ready2, read_ready3, read_ready4
);
  reg [31:0]     data [0:PHYS-1];
  reg [PHYS-1:0] ready;
  integer i;

  // Reads: P0 is always zero; a result arriving this cycle is passed straight through
  assign {read_ready1, read_data1} =
      (read_tag1 == 0)                        ? {1'b1, 32'd0} :
      (write_en2 && write_tag2 == read_tag1) ? {1'b1, write_data2} :
      (write_en  && write_tag  == read_tag1) ? {1'b1, write_data} :
                                                {ready[read_tag1], data[read_tag1]};
  assign {read_ready2, read_data2} =
      (read_tag2 == 0)                        ? {1'b1, 32'd0} :
      (write_en2 && write_tag2 == read_tag2) ? {1'b1, write_data2} :
      (write_en  && write_tag  == read_tag2) ? {1'b1, write_data} :
                                                {ready[read_tag2], data[read_tag2]};
  assign {read_ready3, read_data3} =
      (read_tag3 == 0)                        ? {1'b1, 32'd0} :
      (write_en2 && write_tag2 == read_tag3) ? {1'b1, write_data2} :
      (write_en  && write_tag  == read_tag3) ? {1'b1, write_data} :
                                                {ready[read_tag3], data[read_tag3]};
  assign {read_ready4, read_data4} =
      (read_tag4 == 0)                        ? {1'b1, 32'd0} :
      (write_en2 && write_tag2 == read_tag4) ? {1'b1, write_data2} :
      (write_en  && write_tag  == read_tag4) ? {1'b1, write_data} :
                                                {ready[read_tag4], data[read_tag4]};

  always @(posedge clk) begin
    if (reset) begin
      for (i = 0; i < PHYS; i = i + 1) begin
        data[i]  <= 32'd0;
        ready[i] <= (i < 32);   // P0-P31 hold the starting registers
      end
    end else begin
      if (write_en  && write_tag  != 0) begin data[write_tag]  <= write_data;  ready[write_tag]  <= 1'b1; end
      if (write_en2 && write_tag2 != 0) begin data[write_tag2] <= write_data2; ready[write_tag2] <= 1'b1; end
      if (alloc_en  && alloc_tag  != 0) ready[alloc_tag]  <= 1'b0;
      if (alloc_en2 && alloc_tag2 != 0) ready[alloc_tag2] <= 1'b0;
    end
  end
endmodule
