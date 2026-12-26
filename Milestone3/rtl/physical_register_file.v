module physical_register_file #(parameter PHYS=64, PW=6)(
 input wire clk, input wire write_en, input wire [PW-1:0] write_tag, input wire [31:0] write_data,
 input wire read1_en, input wire [PW-1:0] read1_tag, output reg [31:0] read1_data, output reg read1_ready,
 input wire read2_en, input wire [PW-1:0] read2_tag, output reg [31:0] read2_data, output reg read2_ready
);
 reg [31:0] data [0:PHYS-1]; reg ready [0:PHYS-1]; integer i;
 always @* begin read1_data=0; read1_ready=0; read2_data=0; read2_ready=0; if(read1_en && read1_tag<PHYS) begin read1_data=data[read1_tag]; read1_ready=ready[read1_tag]; end if(read2_en && read2_tag<PHYS) begin read2_data=data[read2_tag]; read2_ready=ready[read2_tag]; end end
 always @(posedge clk) begin if(write_en && write_tag<PHYS) begin data[write_tag]<=write_data; ready[write_tag]<=1'b1; end end
endmodule
