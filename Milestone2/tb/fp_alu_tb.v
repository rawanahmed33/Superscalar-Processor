`timescale 1ns/1ps
module fp_alu_tb;
    reg [31:0] a,b;
    reg op;
    wire [31:0] result;
    integer errors=0;

    fp_alu dut(.a(a),.b(b),.op(op),.result(result));

    task check;
        input [8*64-1:0] name;
        input operation;
        input [31:0] aa,bb,expected;
        begin
            op=operation; a=aa; b=bb;
            #10;
            if(result !== expected) begin
                errors=errors+1;
                $display("FAIL: %0s expected=%08h got=%08h",name,expected,result);
            end else
                $display("PASS: %0s result=%08h",name,result);
        end
    endtask

    initial begin
        $dumpfile("fp_alu.vcd");
        $dumpvars(0,fp_alu_tb);
        // Binary32 patterns. op=0 FADD, op=1 FMUL.
        check("1.0 + 2.0 = 3.0",0,32'h3F800000,32'h40000000,32'h40400000);
        check("1.5 + 2.5 = 4.0",0,32'h3FC00000,32'h40200000,32'h40800000);
        check("3.0 + (-2.0) = 1.0",0,32'h40400000,32'hC0000000,32'h3F800000);
        check("-3.0 + 2.0 = -1.0",0,32'hC0400000,32'h40000000,32'hBF800000);
        check("2.0 + (-2.0) = 0",0,32'h40000000,32'hC0000000,32'h00000000);
        check("0 + 2.0 = 2.0",0,32'h00000000,32'h40000000,32'h40000000);
        check("2.0 * 3.0 = 6.0",1,32'h40000000,32'h40400000,32'h40C00000);
        check("1.5 * 2.0 = 3.0",1,32'h3FC00000,32'h40000000,32'h40400000);
        check("-2.0 * 3.0 = -6.0",1,32'hC0000000,32'h40400000,32'hC0C00000);
        check("-2.0 * -3.0 = 6.0",1,32'hC0000000,32'hC0400000,32'h40C00000);
        check("1.5 * 1.5 = 2.25",1,32'h3FC00000,32'h3FC00000,32'h40100000);
        check("2.0 * 0 = 0",1,32'h40000000,32'h00000000,32'h00000000);
        check("Round tie to even (addition)",0,32'h3F800000,32'h33800000,32'h3F800000);
        check("Round odd tie upward",0,32'h3F800001,32'h33800000,32'h3F800002);
        // These explicitly test documented simplified behavior, not full IEEE compliance.
        check("Overflow returns positive infinity",1,32'h7F7FFFFF,32'h40000000,32'h7F800000);
        check("Subnormal input treated as zero",1,32'h00000001,32'h40000000,32'h00000000);
        if(errors==0) $display("ALL FP ALU TESTS PASSED");
        else $fatal(1,"FAIL: %0d FP ALU tests",errors);
        $finish;
    end
endmodule
