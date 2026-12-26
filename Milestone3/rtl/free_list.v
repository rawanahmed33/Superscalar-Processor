// Simple first-free physical-register allocator. Reserve physical registers 0..31 initially.
module free_list #(parameter PHYS=64, PW=6)(
 input wire clk, reset, input wire alloc_en, input wire free_en,
 input wire [PW-1:0] free_tag, output reg alloc_valid, output reg [PW-1:0] alloc_tag
);
 reg [PHYS-1:0] free_bits; integer i; reg found;
 always @* begin alloc_valid=0; alloc_tag=0; found=0; for(i=32;i<PHYS;i=i+1) if(free_bits[i] && !found) begin alloc_valid=1; alloc_tag=i; found=1; end end
 always @(posedge clk) begin
  if(reset) begin free_bits<=0; for(i=32;i<PHYS;i=i+1) free_bits[i]<=1'b1; end
  else begin
   if(alloc_en && alloc_valid) free_bits[alloc_tag]<=1'b0;
   if(free_en && free_tag>=32 && free_tag<PHYS) free_bits[free_tag]<=1'b1;
  end
 end
endmodule
