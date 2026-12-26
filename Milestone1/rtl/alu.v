module alu(input [31:0] a, input [31:0] b, input [3:0] alu_ctrl,
           output reg [31:0] result, output zero);
  always @* begin
    case (alu_ctrl)
      4'h0: result = a + b;
      4'h1: result = a - b;
      4'h2: result = a & b;
      4'h3: result = a | b;
      4'h4: result = a ^ b;
      4'h5: result = ~(a | b);
      4'h6: result = b << a[4:0];
      4'h7: result = b >> a[4:0];
      4'h8: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
      default: result = 32'd0;
    endcase
  end
  assign zero = (result == 32'd0);
endmodule
