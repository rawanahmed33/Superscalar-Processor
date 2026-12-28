`timescale 1ns/1ps
// Free list + alias table + register file together.
// The testbench plays the part of the ALUs and the reorder buffer.
module rename_integration_tb;
  reg clk = 0, reset = 1;
  always #5 clk = ~clk;

  reg [4:0] rs1 = 0, rt1 = 0, rd1 = 0, rs2 = 0, rt2 = 0, rd2 = 0, crd1 = 0, crd2 = 0;
  reg ren = 0, ce1 = 0, ce2 = 0, we = 0;
  reg [5:0] old1 = 0, old2 = 0, new1 = 0, new2 = 0, wt = 0;
  reg [31:0] wd = 0;
  reg [5:0] s1 = 0, s2 = 0;
  wire [5:0] n1, n2, ps1, pt1, ps2, pt2, o1, o2;
  wire v1, v2, y1, y2;
  wire [31:0] d1, d2;
  integer errors = 0;

  free_list fl(.clk(clk), .reset(reset), .alloc_en(ren), .alloc_en2(ren),
    .alloc_valid(v1), .alloc_valid2(v2), .alloc_tag(n1), .alloc_tag2(n2),
    .free_en(ce1), .free_en2(ce2), .free_tag(old1), .free_tag2(old2),
    .used_tag(new1), .used_tag2(new2), .flush(1'b0));

  register_alias_table rat(.clk(clk), .reset(reset), .flush(1'b0),
    .rs1(rs1), .rt1(rt1), .rd1(rd1), .rename_en1(ren), .new_tag1(n1),
    .rs2(rs2), .rt2(rt2), .rd2(rd2), .rename_en2(ren), .new_tag2(n2),
    .ps1(ps1), .pt1(pt1), .ps2(ps2), .pt2(pt2), .old_tag1(o1), .old_tag2(o2),
    .commit_en1(ce1), .commit_en2(ce2), .commit_rd1(crd1), .commit_rd2(crd2),
    .commit_tag1(new1), .commit_tag2(new2));

  physical_register_file prf(.clk(clk), .reset(reset),
    .alloc_en(ren), .alloc_en2(ren), .alloc_tag(n1), .alloc_tag2(n2),
    .write_en(we), .write_en2(1'b0), .write_tag(wt), .write_tag2(6'd0),
    .write_data(wd), .write_data2(32'd0),
    .read_tag1(s1), .read_tag2(s2), .read_tag3(6'd0), .read_tag4(6'd0),
    .read_data1(d1), .read_data2(d2), .read_data3(), .read_data4(),
    .read_ready1(y1), .read_ready2(y2), .read_ready3(), .read_ready4());

  task check(input ok, input [255:0] name);
    begin
      if (ok) $display("PASS: %0s", name);
      else begin $display("FAIL: %0s", name); errors = errors + 1; end
    end
  endtask

  task write_reg(input [5:0] tag, input [31:0] value);
    begin
      we = 1; wt = tag; wd = value;
      @(negedge clk); we = 0;
    end
  endtask

  reg [5:0] p1, p2, p3, p4, q1, q2, q3, q4;   // new and old registers

  initial begin
    @(negedge clk); reset = 0;
    // starting values: R2=10 R3=20 R5=5 R6=100 R7=1
    write_reg(2, 10); write_reg(3, 20); write_reg(5, 5);
    write_reg(6, 100); write_reg(7, 1);

    // I1: ADD R1,R2,R3    I2: SUB R4,R1,R5
    rd1 = 1; rs1 = 2; rt1 = 3; rd2 = 4; rs2 = 1; rt2 = 5; ren = 1; #1;
    p1 = n1; p2 = n2; q1 = o1; q2 = o2;
    check(ps2 == p1, "I2 waits for I1 (RAW)");
    @(negedge clk);
    // I3: ADD R1,R6,R7    I4: AND R8,R1,R4
    rd1 = 1; rs1 = 6; rt1 = 7; rd2 = 8; rs2 = 1; rt2 = 4; #1;
    p3 = n1; p4 = n2; q3 = o1; q4 = o2;
    check(p3 != p1 && q3 == p1, "I3 gets its own R1 (WAW)");
    check(ps2 == p3 && pt2 == p2, "I4 reads I3 and I2");
    @(negedge clk); ren = 0;

    // execute out of order: I3 first
    s1 = p1; s2 = p2; #1;
    check(!y1 && !y2, "I1 and I2 results not ready");
    write_reg(p3, 100 + 1);
    write_reg(p1, 10 + 20);
    s1 = p1; s2 = 5; #1;
    write_reg(p2, d1 - d2);
    s1 = p3; s2 = p2; #1;
    write_reg(p4, d1 & d2);
    s1 = p1; s2 = p3; #1;
    check(d1 == 30 && d2 == 101, "both versions of R1 are kept");
    s1 = p2; s2 = p4; #1;
    check(d1 == 25 && d2 == 1, "R4=25 and R8=1");

    // commit in program order, two at a time
    ce1 = 1; crd1 = 1; new1 = p1; old1 = q1;
    ce2 = 1; crd2 = 4; new2 = p2; old2 = q2;
    @(negedge clk);
    crd1 = 1; new1 = p3; old1 = q3;
    crd2 = 8; new2 = p4; old2 = q4;
    @(negedge clk); ce1 = 0; ce2 = 0;

    rs1 = 1; rt1 = 4; rs2 = 8; rd1 = 0; rd2 = 0; #1;
    check(ps1 == p3 && pt1 == p2 && ps2 == p4, "final mapping correct");
    check(n1 == 1 && n2 == 4, "old registers are free again");
    $display("Errors: %0d", errors);
    $finish;
  end
endmodule
