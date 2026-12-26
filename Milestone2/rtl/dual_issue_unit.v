module dual_issue_unit(
 input v0, input v1, input raw, input war, input waw,
 input resource_ok0, input resource_ok1,
 output reg issue0, output reg issue1, output reg stall);
 // Conservative in-order pair issue: instruction 1 cannot pass instruction 0.
 always @* begin
   issue0=0; issue1=0; stall=0;
   if (v0 && resource_ok0) begin
     issue0=1;
     if (v1 && !raw && !war && !waw && resource_ok1) issue1=1;
     else if (v1) stall=1;
   end else if (v0 || v1) stall=1;
 end
endmodule
