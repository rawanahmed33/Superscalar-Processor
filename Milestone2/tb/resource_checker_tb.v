`timescale 1ns/1ps
module resource_checker_tb;
    reg [1:0] type0,type1;
    reg int0_free,int1_free,fp_free,lsu_free;
    wire allow0,allow1,resource_conflict;
    integer errors=0;

    resource_checker dut(
        .type0(type0), .type1(type1),
        .int0_free(int0_free), .int1_free(int1_free),
        .fp_free(fp_free), .lsu_free(lsu_free),
        .allow0(allow0), .allow1(allow1), .resource_conflict(resource_conflict)
    );

    // Unit types: 0=integer, 1=FP, 2=LSU, 3=control.
    // The resource checker assumes both slots are valid.
    // Expected vector: allow0, allow1, resource_conflict.
    task check;
        input [8*64-1:0] name;
        input [1:0] t0,t1;
        input [3:0] free_units;
        input [2:0] expected;
        begin
            type0=t0; type1=t1;
            {int0_free,int1_free,fp_free,lsu_free}=free_units;
            #10;
            if({allow0,allow1,resource_conflict} !== expected) begin
                errors=errors+1;
                $display("FAIL: %0s expected=%b got=%b",name,expected,{allow0,allow1,resource_conflict});
            end else
                $display("PASS: %0s allow0=%b allow1=%b conflict=%b",name,allow0,allow1,resource_conflict);
        end
    endtask

    initial begin
        $dumpfile("resource_checker.vcd");
        $dumpvars(0,resource_checker_tb);
        check("Two integers, both ALUs free",0,0,4'b1111,3'b110);
        check("Two integers, only ALU0 free",0,0,4'b1011,3'b101);
        check("Two integers, only ALU1 free",0,0,4'b0111,3'b101);
        check("Two integers, no ALU free",0,0,4'b0011,3'b001);
        check("Integer plus FP available",0,1,4'b1111,3'b110);
        check("FP plus integer available",1,0,4'b1111,3'b110);
        check("Two FP instructions, one FP unit",1,1,4'b1111,3'b101);
        check("FP busy, integer available",1,0,4'b1101,3'b011);
        check("Integer free, FP busy",0,1,4'b1101,3'b101);
        check("Two memory instructions, one LSU",2,2,4'b1111,3'b101);
        check("LSU busy, integer available",2,0,4'b1110,3'b011);
        check("Integer plus memory available",0,2,4'b1111,3'b110);
        check("FP plus memory available",1,2,4'b1111,3'b110);
        check("FP and LSU both busy",1,2,4'b1100,3'b001);
        check("Two control instructions",3,3,4'b1111,3'b101);
        if(errors==0) $display("ALL RESOURCE TESTS PASSED");
        else $fatal(1,"FAIL: %0d resource tests",errors);
        $finish;
    end
endmodule
