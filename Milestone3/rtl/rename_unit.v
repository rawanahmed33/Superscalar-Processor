// Control-side helper: allocate a new physical destination and update the RAT.
// Source lookup and old-destination reclamation are coordinated by the top-level dispatch logic.
module rename_unit #(parameter AW=5,PW=6)(
 input wire clk, reset, input wire rename_en, input wire [AW-1:0] arch_dst,
 input wire alloc_valid, input wire [PW-1:0] alloc_tag,
 output wire rat_valid, output wire [PW-1:0] mapped_tag,
 input wire lookup_en, input wire [AW-1:0] lookup_arch
);
 register_alias_table #(.AW(AW),.PW(PW)) rat(.clk(clk),.reset(reset),.rename_en(rename_en && alloc_valid),.arch_dst(arch_dst),.phys_new(alloc_tag),.commit_en(1'b0),.arch_commit({AW{1'b0}}),.phys_old({PW{1'b0}}),.lookup_en(lookup_en),.arch_src(lookup_arch),.mapped_valid(rat_valid),.phys_src(mapped_tag));
endmodule
