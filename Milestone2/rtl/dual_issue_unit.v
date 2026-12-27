module dual_issue_unit(
 input wire valid1, valid2,
 input wire raw, war, waw,
 input wire resource1_ok, resource2_ok,
 output reg issue1, issue2,
 output wire pair_blocked
);
 assign pair_blocked = valid1 && valid2 && (raw || war || waw || !resource2_ok);
 always @* begin
   issue1=valid1 && resource1_ok;
   issue2=1'b0;
   if (valid1 && valid2 && !pair_blocked && resource1_ok && resource2_ok)
     issue2=1'b1;
   else if (!valid1 && valid2 && resource2_ok)
     issue2=1'b1;
 end
endmodule
