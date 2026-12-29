module reservation_station #(parameter N=4, TAGW=6, OPW=4, IDXW=2)(
 input wire clk, reset,
 input wire flush,    // wrong branch: remove every waiting instruction

 input wire insert_en,
 input wire [OPW-1:0] insert_op,
 input wire [TAGW-1:0] insert_dst,

 input wire insert_src1_ready,
 input wire [31:0] insert_src1,
 input wire insert_src2_ready,
 input wire [31:0] insert_src2,

 input wire [TAGW-1:0] insert_src1_tag,
 input wire [TAGW-1:0] insert_src2_tag,

 input wire broadcast_en,
 input wire [TAGW-1:0] broadcast_tag,
 input wire [31:0] broadcast_value,

 input wire issue_ready,
 output reg issue_valid,
 output reg [IDXW-1:0] issue_index,
 output reg [OPW-1:0] issue_op,
 output reg [TAGW-1:0] issue_dst,
 output reg [31:0] issue_src1,
 output reg [31:0] issue_src2,

 input wire clear_en,
 input wire [IDXW-1:0] clear_index,

 output reg full
);

 reg valid[0:N-1];
 reg [OPW-1:0] op[0:N-1];
 reg [TAGW-1:0] dst[0:N-1];

 reg r1[0:N-1], r2[0:N-1];
 reg [31:0] v1[0:N-1], v2[0:N-1];
 reg [TAGW-1:0] t1[0:N-1], t2[0:N-1];

 integer i_comb;
 integer i_seq;
 reg found;
 reg alloc_found;

 // Find the first available ready instruction
 always @* begin
  full = 1;
  issue_valid = 0;
  issue_index = 0;
  issue_op = 0;
  issue_dst = 0;
  issue_src1 = 0;
  issue_src2 = 0;
  found = 0;

  for(i_comb=0; i_comb<N; i_comb=i_comb+1) begin

   if(!valid[i_comb])
    full = 0;

   if(valid[i_comb] && r1[i_comb] && r2[i_comb] && !found) begin
    issue_valid = 1;
    issue_index = i_comb;
    issue_op = op[i_comb];
    issue_dst = dst[i_comb];
    issue_src1 = v1[i_comb];
    issue_src2 = v2[i_comb];
    found = 1;
   end

  end

  if(flush)
   issue_valid = 0;
 end

 // Update reservation station entries
 always @(posedge clk) begin

  if(reset) begin
   for(i_seq=0; i_seq<N; i_seq=i_seq+1) begin
    valid[i_seq] <= 0;
    r1[i_seq] <= 0;
    r2[i_seq] <= 0;
   end
  end

  else if(flush) begin
   for(i_seq=0; i_seq<N; i_seq=i_seq+1)
    valid[i_seq] <= 0;
  end

  else begin

   // Wake up waiting operands
   if(broadcast_en) begin
    for(i_seq=0; i_seq<N; i_seq=i_seq+1) begin

     if(valid[i_seq]) begin

      if(!r1[i_seq] && t1[i_seq] == broadcast_tag) begin
       r1[i_seq] <= 1;
       v1[i_seq] <= broadcast_value;
      end

      if(!r2[i_seq] && t2[i_seq] == broadcast_tag) begin
       r2[i_seq] <= 1;
       v2[i_seq] <= broadcast_value;
      end

     end
    end
   end

   // Clear an entry
   if(clear_en && clear_index < N)
    valid[clear_index] <= 0;

   // Insert a new instruction
   if(insert_en && !full) begin

    alloc_found = 0;

    for(i_seq=0; i_seq<N; i_seq=i_seq+1) begin

     if(!valid[i_seq] && !alloc_found) begin

      valid[i_seq] <= 1;
      op[i_seq] <= insert_op;
      dst[i_seq] <= insert_dst;

      // Operand 1
      if(insert_src1_ready ||
         (broadcast_en && insert_src1_tag == broadcast_tag)) begin
       r1[i_seq] <= 1;
       v1[i_seq] <= insert_src1_ready ?
                    insert_src1 : broadcast_value;
      end
      else begin
       r1[i_seq] <= 0;
       t1[i_seq] <= insert_src1_tag;
      end

      // Operand 2
      if(insert_src2_ready ||
         (broadcast_en && insert_src2_tag == broadcast_tag)) begin
       r2[i_seq] <= 1;
       v2[i_seq] <= insert_src2_ready ?
                    insert_src2 : broadcast_value;
      end
      else begin
       r2[i_seq] <= 0;
       t2[i_seq] <= insert_src2_tag;
      end

      alloc_found = 1;
     end

    end
   end
   
   if(issue_ready && issue_valid)
    valid[issue_index] <= 0;
  end
 end
endmodule
