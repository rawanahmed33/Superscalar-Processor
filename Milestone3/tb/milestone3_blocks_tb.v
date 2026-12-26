`timescale 1ns/1ps
module milestone3_blocks_tb;
 reg clk=0,reset=1; always #5 clk=~clk;
 reg alloc_en=0,free_en=0; reg [5:0] free_tag=0; wire alloc_valid; wire [5:0] alloc_tag;
 free_list fl(.clk(clk),.reset(reset),.alloc_en(alloc_en),.free_en(free_en),.free_tag(free_tag),.alloc_valid(alloc_valid),.alloc_tag(alloc_tag));
 reg ren=0; reg [4:0] arch=0; wire mv; wire [5:0] mt;
 rename_unit ru(.clk(clk),.reset(reset),.rename_en(ren),.arch_dst(arch),.alloc_valid(alloc_valid),.alloc_tag(alloc_tag),.rat_valid(mv),.mapped_tag(mt),.lookup_en(1'b1),.lookup_arch(arch));
 initial begin
  #12; reset=0; #8; if(!alloc_valid || alloc_tag!=32) $display("FAIL: allocator first tag"); else $display("PASS: allocator first tag = 32");
  alloc_en=1; ren=1; arch=5; #10; alloc_en=0; ren=0; #1; if(!mv || mt!=32) $display("FAIL: RAT mapping"); else $display("PASS: RAT maps R5 to P32");
  $finish;
 end
endmodule
