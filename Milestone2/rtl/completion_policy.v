module completion_policy(input policy_b, input older_done, input younger_done,
 output reg commit_older, output reg commit_younger);
 // Two-entry illustrative completion/retirement gate.
 // Policy A: younger cannot complete/retire ahead of older.
 // Policy B: completion may occur out of order; retirement remains ordered.
 always @* begin
   commit_older=older_done;
   if (policy_b) commit_younger=older_done && younger_done;
   else commit_younger=older_done && younger_done;
 end
endmodule
