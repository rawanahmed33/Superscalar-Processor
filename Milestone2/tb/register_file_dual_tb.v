`timescale 1ns/1ps
module register_file_dual_tb;
    reg clk=0, rst=1;
    reg [4:0] rs0=0,rt0=0,rs1=0,rt1=0;
    reg we0=0,we1=0;
    reg [4:0] rd0=0,rd1=0;
    reg [31:0] wd0=0,wd1=0;
    wire [31:0] a0,b0,a1,b1;
    integer errors=0;
    always #5 clk=~clk;

    register_file_dual dut(.clk(clk),.rst(rst),
        .rs0(rs0),.rt0(rt0),.a0(a0),.b0(b0),
        .rs1(rs1),.rt1(rt1),.a1(a1),.b1(b1),
        .we0(we0),.rd0(rd0),.wd0(wd0),
        .we1(we1),.rd1(rd1),.wd1(wd1));

    task check4;
        input [8*64-1:0] name;
        input [31:0] ea0,eb0,ea1,eb1;
        begin
            if({a0,b0,a1,b1} !== {ea0,eb0,ea1,eb1}) begin
                errors=errors+1;
                $display("FAIL: %0s expected=%h %h %h %h got=%h %h %h %h",
                         name,ea0,eb0,ea1,eb1,a0,b0,a1,b1);
            end else
                $display("PASS: %0s reads=%0d %0d %0d %0d",name,a0,b0,a1,b1);
        end
    endtask

    initial begin
        $dumpfile("register_file_dual.vcd");
        $dumpvars(0,register_file_dual_tb);
        // Change write controls on falling edges; sample after rising edges.
        @(negedge clk);
        rs0=1; rt0=2; rs1=3; rt1=4;
        #1; check4("Reset clears all registers",0,0,0,0);
        rst=0;

        // Two simultaneous writes.
        we0=1; rd0=1; wd0=10; we1=1; rd1=2; wd1=20;
        @(posedge clk); #1; check4("Two writes in the same cycle",10,20,0,0);
        @(negedge clk);
        rd0=3; wd0=30; rd1=4; wd1=40;
        @(posedge clk); #1; check4("Four distinct read ports",10,20,30,40);

        @(negedge clk);
        we0=0; we1=1; rd0=1; wd0=99; rd1=2; wd1=25;
        @(posedge clk); #1; check4("Disabled write port 0",10,25,30,40);
        @(negedge clk);
        we0=1; we1=0; rd0=1; wd0=11; rd1=2; wd1=99;
        @(posedge clk); #1; check4("Disabled write port 1",11,25,30,40);

        @(negedge clk);
        rs0=0; rt0=0; rs1=1; rt1=2;
        we0=1; we1=1; rd0=0; rd1=0; wd0=99; wd1=88;
        @(posedge clk); #1; check4("R0 ignores both writes",0,0,11,25);

        // Normally prevented by the WAW checker. Verify defined RF behavior.
        @(negedge clk);
        rs0=1; rt0=1; rs1=1; rt1=1;
        rd0=1; rd1=1; wd0=50; wd1=60;
        @(posedge clk); #1; check4("Same destination: port 1 wins",60,60,60,60);

        @(negedge clk);
        we0=0; we1=0;
        rs0=1; rt0=2; rs1=3; rt1=4; rst=1;
        @(posedge clk); #1; check4("Reset after writes",0,0,0,0);
        if(errors==0) $display("ALL REGISTER FILE TESTS PASSED");
        else $fatal(1,"FAIL: %0d register file tests",errors);
        $finish;
    end
endmodule
