// Small single-dispatch/single-wakeup reservation station. Add more broadcast ports for wider execution.
module reservation_station #(parameter N=4, TAGW=6, OPW=4, IDXW=2)(
 input wire clk, reset,
 input wire insert_en, input wire [OPW-1:0] insert_op, input wire [TAGW-1:0] insert_dst,
 input wire insert_src1_ready, input wire [31:0] insert_src1,
 input wire insert_src2_ready, input wire [31:0] insert_src2,
 input wire [TAGW-1:0] insert_src1_tag, input wire [TAGW-1:0] insert_src2_tag,
 input wire broadcast_en, input wire [TAGW-1:0] broadcast_tag, input wire [31:0] broadcast_value,
 input wire issue_ready, output reg issue_valid, output reg [IDXW-1:0] issue_index,
 output reg [OPW-1:0] issue_op, output reg [TAGW-1:0] issue_dst,
 output reg [31:0] issue_src1, output reg [31:0] issue_src2,
 input wire clear_en, input wire [IDXW-1:0] clear_index,
 output reg full
);
 reg valid[0:N-1]; reg [OPW-1:0] op[0:N-1]; reg [TAGW-1:0] dst[0:N-1];
 reg r1[0:N-1],r2[0:N-1]; reg [31:0] v1[0:N-1],v2[0:N-1]; reg [TAGW-1:0] t1[0:N-1],t2[0:N-1];
 integer i; reg found;
 always @* begin full=1; issue_valid=0; issue_index=0; issue_op=0; issue_dst=0; issue_src1=0; issue_src2=0; found=0;
  for(i=0;i<N;i=i+1) begin if(!valid[i]) full=0; if(valid[i] && r1[i] && r2[i] && !found) begin issue_valid=1; issue_index=i; issue_op=op[i]; issue_dst=dst[i]; issue_src1=v1[i]; issue_src2=v2[i]; found=1; end end
 end
 always @(posedge clk) begin
  if(reset) begin for(i=0;i<N;i=i+1) begin valid[i]<=0; r1[i]<=0; r2[i]<=0; end end
  else begin
   if(broadcast_en) for(i=0;i<N;i=i+1) if(valid[i]) begin if(!r1[i] && t1[i]==broadcast_tag) begin r1[i]<=1; v1[i]<=broadcast_value; end if(!r2[i] && t2[i]==broadcast_tag) begin r2[i]<=1; v2[i]<=broadcast_value; end end
   if(clear_en && clear_index<N) valid[clear_index]<=0;
   if(insert_en && !full) begin found=0; for(i=0;i<N;i=i+1) if(!valid[i] && !found) begin valid[i]<=1; op[i]<=insert_op; dst[i]<=insert_dst; r1[i]<=insert_src1_ready; v1[i]<=insert_src1; t1[i]<=insert_src1_tag; r2[i]<=insert_src2_ready; v2[i]<=insert_src2; t2[i]<=insert_src2_tag; found=1; end end
   if(issue_ready && issue_valid) valid[issue_index]<=0;
  end
 end
endmodule
