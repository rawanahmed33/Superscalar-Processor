`timescale 1ns/1ps
module prf_tb;
  reg clk = 0, reset = 1;
  always #5 clk = ~clk;
  reg a1 = 0, a2 = 0, w1 = 0, w2 = 0;
  reg [5:0] at1 = 0, at2 = 0, wt1 = 0, wt2 = 0, s1 = 0, s2 = 0, s3 = 0, s4 = 0;
  reg [31:0] wd1 = 0, wd2 = 0;
  wire [31:0] d1, d2, d3, d4;
  wire y1, y2, y3, y4;
  integer errors = 0;

  physical_register_file dut(.clk(clk), .reset(reset),
    .alloc_en(a1), .alloc_en2(a2), .alloc_tag(at1), .alloc_tag2(at2),
    .write_en(w1), .write_en2(w2), .write_tag(wt1), .write_tag2(wt2),
    .write_data(wd1), .write_data2(wd2),
    .read_tag1(s1), .read_tag2(s2), .read_tag3(s3), .read_tag4(s4),
    .read_data1(d1), .read_data2(d2), .read_data3(d3), .read_data4(d4),
    .read_ready1(y1), .read_ready2(y2), .read_ready3(y3), .read_ready4(y4));

  task check(input ok, input [255:0] name);
    begin
      if (ok) $display("PASS: %0s", name);
      else begin $display("FAIL: %0s", name); errors = errors + 1; end
    end
  endtask

  initial begin
    @(negedge clk); reset = 0; s1 = 0; s2 = 5; s3 = 32; s4 = 33; #1;
    check(y1 && d1 == 0 && y2 && d2 == 0, "P0 and P5 ready after reset");
    check(!y3 && !y4, "P32 P33 not ready after reset");
    w1 = 1; wt1 = 32; wd1 = 111; w2 = 1; wt2 = 33; wd2 = 222; #1;
    check(y3 && d3 == 111 && y4 && d4 == 222, "same cycle result is visible");
    @(negedge clk); w1 = 0; w2 = 0; #1;
    check(y3 && d3 == 111 && y4 && d4 == 222, "two results are stored");
    a1 = 1; at1 = 32; a2 = 1; at2 = 33;
    @(negedge clk); a1 = 0; a2 = 0; #1;
    check(!y3 && !y4, "reused registers are not ready");
    w1 = 1; wt1 = 0; wd1 = 999;
    @(negedge clk); w1 = 0; #1;
    check(y1 && d1 == 0, "P0 stays zero");
    $display("Errors: %0d", errors);
    $finish;
  end
endmodule
