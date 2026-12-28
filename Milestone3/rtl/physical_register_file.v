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

