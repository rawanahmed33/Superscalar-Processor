`timescale 1ns/1ps
module milestone2_tb;
 reg v0,v1,w0,w1; reg [4:0] s0a,s0b,d0,s1a,s1b,d1;
 wire raw,war,waw,conflict;
 dependency_checker dut(v0,s0a,s0b,d0,w0,v1,s1a,s1b,d1,w1,raw,war,waw,conflict);
 initial begin
   v0=1; v1=1; w0=1; w1=1; s0a=2; s0b=3; d0=4; s1a=4; s1b=5; d1=6;
   #10; $display("RAW=%b WAR=%b WAW=%b",raw,war,waw);
   s1a=2; s1b=4; d1=4; #10; $display("RAW=%b WAR=%b WAW=%b",raw,war,waw);
   $finish;
 end
endmodule
