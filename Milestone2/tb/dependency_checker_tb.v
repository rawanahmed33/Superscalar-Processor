`timescale 1ns/1ps
module dependency_checker_tb;
    reg v0, v1, w0, w1;
    reg [4:0] s0a, s0b, d0, s1a, s1b, d1;
    wire raw, war, waw, conflict;
    integer errors = 0;

    dependency_checker dut(
        .v0(v0), .s0a(s0a), .s0b(s0b), .d0(d0), .w0(w0),
        .v1(v1), .s1a(s1a), .s1b(s1b), .d1(d1), .w1(w1),
        .raw(raw), .war(war), .waw(waw), .conflict(conflict)
    );

    task baseline;
        begin
            v0=1; v1=1; w0=1; w1=1;
            s0a=1; s0b=2; d0=3; s1a=4; s1b=5; d1=6;
        end
    endtask

    // Expected vector: RAW, WAR, WAW, conflict.
    task check;
        input [8*64-1:0] name;
        input [3:0] expected;
        begin
            #10;
            if ({raw,war,waw,conflict} !== expected) begin
                errors=errors+1;
                $display("FAIL: %0s expected=%b got=%b",name,expected,{raw,war,waw,conflict});
            end else
                $display("PASS: %0s RAW=%b WAR=%b WAW=%b conflict=%b",name,raw,war,waw,conflict);
        end
    endtask

    initial begin
        $dumpfile("dependency_checker.vcd");
        $dumpvars(0,dependency_checker_tb);

        baseline; check("Independent instructions",4'b0000);
        baseline; s1a=3; check("RAW on first younger source",4'b1001);
        baseline; s1b=3; check("RAW on second younger source",4'b1001);
        baseline; d1=1; check("WAR on first older source",4'b0101);
        baseline; d1=2; check("WAR on second older source",4'b0101);
        baseline; d1=3; check("WAW same destination",4'b0011);
        baseline; s1a=3; d1=2; check("RAW and WAR",4'b1101);
        baseline; s0a=3; s1a=3; d1=3; check("RAW WAR WAW together",4'b1111);
        baseline; s1a=3; v0=0; check("Older instruction invalid",4'b0000);
        baseline; s1a=3; v1=0; check("Younger instruction invalid",4'b0000);
        baseline; s1a=3; d1=3; w0=0; check("Older instruction does not write",4'b0000);
        baseline; d1=2; w1=0; check("Younger instruction does not write",4'b0000);
        baseline; d0=0; d1=0; s0a=0; s1a=0; check("R0 is never a destination hazard",4'b0000);

        if(errors==0) $display("ALL DEPENDENCY TESTS PASSED");
        else $fatal(1,"FAIL: %0d dependency tests",errors);
        $finish;
    end
endmodule
