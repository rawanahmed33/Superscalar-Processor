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
