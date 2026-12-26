module dependency_checker(
 input v0, input [4:0] s0a, input [4:0] s0b, input [4:0] d0, input w0,
 input v1, input [4:0] s1a, input [4:0] s1b, input [4:0] d1, input w1,
 output raw, output war, output waw, output conflict);
 assign raw = v0 && v1 && w0 && (d0!=0) && ((d0==s1a)||(d0==s1b));
 assign war = v0 && v1 && w1 && (d1!=0) && ((d1==s0a)||(d1==s0b));
 assign waw = v0 && v1 && w0 && w1 && (d0!=0) && (d0==d1);
 assign conflict = raw || war || waw;
endmodule
