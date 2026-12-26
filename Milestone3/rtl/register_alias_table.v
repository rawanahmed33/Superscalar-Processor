// Architectural-to-physical register mapping. One rename/write update per cycle.
module register_alias_table #(parameter ARCH=32, PHYS=64, AW=5, PW=6)(
 input wire clk, reset,
 input wire rename_en, input wire [AW-1:0] arch_dst, input wire [PW-1:0] phys_new,
 input wire commit_en, input wire [AW-1:0] arch_commit, input wire [PW-1:0] phys_old,
 input wire lookup_en, input wire [AW-1:0] arch_src,
 output reg mapped_valid, output reg [PW-1:0] phys_src
);
 reg [PW-1:0] map [0:ARCH-1]; reg valid [0:ARCH-1]; integer i;
 always @* begin mapped_valid=0; phys_src=0; if (lookup_en && arch_src<ARCH) begin mapped_valid=valid[arch_src]; phys_src=map[arch_src]; end end
 always @(posedge clk) begin
  if(reset) begin for(i=0;i<ARCH;i=i+1) begin map[i]<=i; valid[i]<=1'b1; end end
  else begin
   if(rename_en && arch_dst!=0 && arch_dst<ARCH) begin map[arch_dst]<=phys_new; valid[arch_dst]<=1'b1; end
   // Commit does not normally change the speculative map. phys_old is exposed to the free-list logic externally.
  end
 end
endmodule
