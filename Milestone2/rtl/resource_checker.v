module resource_checker(
 input [1:0] type0, input [1:0] type1,
 input int0_free, input int1_free, input fp_free, input lsu_free,
 output reg allow0, output reg allow1, output reg resource_conflict);
 // type: 0=integer, 1=floating point, 2=load/store, 3=branch/other
 always @* begin
   allow0=1; allow1=1; resource_conflict=0;
   if (type0==0 && !int0_free && !int1_free) allow0=0;
   if (type0==1 && !fp_free) allow0=0;
   if (type0==2 && !lsu_free) allow0=0;
   if (type1==0 && !(int0_free || int1_free)) allow1=0;
   if (type1==1 && (!fp_free || type0==1)) allow1=0;
   if (type1==2 && (!lsu_free || type0==2)) allow1=0;
   if (type0==0 && type1==0 && !int0_free && !int1_free) allow1=0;
   resource_conflict = !allow0 || !allow1;
 end
endmodule
