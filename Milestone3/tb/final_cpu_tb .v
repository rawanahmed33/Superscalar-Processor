`timescale 1ns/1ps
// ECE447: same instruction program and initial memory under all 3 policies.
// Checks complete final architectural state, hazards, completion/issue
// ordering and retirement order. This is a directed integration test,
// not the full course benchmark suite.
module final_cpu_tb;
    reg clk=0, rst=1;
    always #5 clk=~clk;

    wire halted_a,halted_b,halted_c;
    wire issue0_a,issue1_a,done0_a,done1_a;
    wire issue0_b,issue1_b,done0_b,done1_b;
    wire issue0_c,issue1_c,done0_c,done1_c;
    wire [31:0] pc_a,pc_b,pc_c;
    wire [31:0] cycles_a,cycles_b,cycles_c;
    wire [31:0] completed_a,completed_b,completed_c;
    wire [31:0] redirects_a,redirects_b,redirects_c;

    final_cpu #(.POLICY(0)) dut_a(
        .clk(clk),.rst(rst),.halted(halted_a),.pc(pc_a),
        .issue0(issue0_a),.issue1(issue1_a),.done0(done0_a),.done1(done1_a),
        .cycles(cycles_a),.completed_instructions(completed_a),.branch_redirects(redirects_a));
    final_cpu #(.POLICY(1)) dut_b(
        .clk(clk),.rst(rst),.halted(halted_b),.pc(pc_b),
        .issue0(issue0_b),.issue1(issue1_b),.done0(done0_b),.done1(done1_b),
        .cycles(cycles_b),.completed_instructions(completed_b),.branch_redirects(redirects_b));
    final_cpu #(.POLICY(2)) dut_c(
        .clk(clk),.rst(rst),.halted(halted_c),.pc(pc_c),
        .issue0(issue0_c),.issue1(issue1_c),.done0(done0_c),.done1(done1_c),
        .cycles(cycles_c),.completed_instructions(completed_c),.branch_redirects(redirects_c));

    reg [31:0] program_mem[0:255];
    reg [31:0] expected_reg[0:31],expected_mem[0:255];

    function [31:0] r_type;
        input [4:0] rs,rt,rd;
        input [5:0] funct;
        begin r_type={6'h00,rs,rt,rd,5'd0,funct}; end
    endfunction
    function [31:0] i_type;
        input [5:0] opcode;
        input [4:0] rs,rt;
        input [15:0] imm;
        begin i_type={opcode,rs,rt,imm}; end
    endfunction

    integer i,tick,errors=0,timeout;
    integer issue_a,issue_b,older_a,younger_a,older_b,younger_b;
    integer dependent_c,independent_c,retire_count_c;
    reg tracking_a,tracking_b;
    reg seen_dual_a,seen_dual_b,seen_dual_c;
    reg [31:0] expected_retire_pc;
    wire [31:0] selected_pc0_c =
        dut_c.policy_c.core.instruction_pc[dut_c.policy_c.core.selected0];
    wire [31:0] selected_pc1_c =
        dut_c.policy_c.core.instruction_pc[dut_c.policy_c.core.selected1];
    wire retire_c=dut_c.policy_c.core.retire;
    wire flush_c=dut_c.policy_c.core.flush;
    wire [31:0] retired_pc_c =
        dut_c.policy_c.core.instruction_pc[dut_c.policy_c.core.head];

    // Observe the original independent FMUL + ADD pair (PC 28).
    // Under A, older must complete first or simultaneously.
    // Under B, the shorter ADD must complete first.
    // In C, independent ADDI at PC 72 must bypass dependent ADD at PC 68.
    always @(posedge clk) begin
        if(rst) begin
            tick=0;
            issue_a=-1; issue_b=-1;
            older_a=-1; younger_a=-1; older_b=-1; younger_b=-1;
            dependent_c=-1; independent_c=-1;
            tracking_a=0; tracking_b=0;
            seen_dual_a=0; seen_dual_b=0; seen_dual_c=0;
            retire_count_c=0; expected_retire_pc=0;
        end else begin
            tick=tick+1;
            if(issue0_a && issue1_a) seen_dual_a=1;
            if(issue0_b && issue1_b) seen_dual_b=1;
            if(issue0_c && issue1_c) seen_dual_c=1;
            if(issue0_a && issue1_a && pc_a==28) begin
                issue_a=tick; tracking_a=1;
            end
            if(issue0_b && issue1_b && pc_b==28) begin
                issue_b=tick; tracking_b=1;
            end
            if(tracking_a) begin
                if(done0_a && older_a<0) older_a=tick;
                if(done1_a && younger_a<0) younger_a=tick;
                if(older_a>=0 && younger_a>=0) tracking_a=0;
            end
            if(tracking_b) begin
                if(done0_b && older_b<0) older_b=tick;
                if(done1_b && younger_b<0) younger_b=tick;
                if(older_b>=0 && younger_b>=0) tracking_b=0;
            end
            // Post-branch instructions are issued only once on the correct path
            // or may issue speculatively before redirect. Reset these markers
            // on flush to observe only the final, correct-path execution.
            if(flush_c) begin
                dependent_c=-1;
                independent_c=-1;
            end else begin
                if((issue0_c && selected_pc0_c==68) ||
                   (issue1_c && selected_pc1_c==68))
                    if(dependent_c<0) dependent_c=tick;
                if((issue0_c && selected_pc0_c==72) ||
                   (issue1_c && selected_pc1_c==72))
                    if(independent_c<0) independent_c=tick;
            end
            if(retire_c) begin
                if(retired_pc_c !== expected_retire_pc) begin
                    errors=errors+1;
                    $display("FAIL: C retirement order expected PC=%0d got=%0d",
                        expected_retire_pc,retired_pc_c);
                end
                retire_count_c=retire_count_c+1;
                // BEQ at PC 44 skips PC 48 and redirects to PC 52.
                expected_retire_pc=(expected_retire_pc==44) ? 52 : expected_retire_pc+4;
            end
        end
    end

    task check32;
        input [31:0] actual,expected;
        input [8*64-1:0] name;
        begin
            if(actual !== expected) begin
                errors=errors+1;
                $display("FAIL: %0s expected=%08h got=%08h",name,expected,actual);
            end else $display("PASS: %0s = %08h",name,actual);
        end
    endtask

    initial begin
        $dumpfile("final_cpu.vcd");
        $dumpvars(0,final_cpu_tb);
        for(i=0;i<256;i=i+1) begin
            program_mem[i]=0; expected_mem[i]=0;
        end
        for(i=0;i<32;i=i+1) expected_reg[i]=0;

        // Mixed integer, FP, LSU and control-flow test.
        program_mem[0]  = i_type(6'h08,0,1,5);     // R1=5
        program_mem[1]  = i_type(6'h08,0,2,7);     // R2=7
        program_mem[2]  = r_type(1,2,3,6'h20);     // R3=12
        program_mem[3]  = r_type(3,1,4,6'h22);     // R4=7 (RAW)
        program_mem[4]  = i_type(6'h08,0,5,20);    // R5=20
        program_mem[5]  = i_type(6'h23,0,6,0);     // R6=FP 2.0
        program_mem[6]  = i_type(6'h23,0,7,4);     // R7=FP 3.0
        program_mem[7]  = r_type(6,7,8,6'h31);     // R8=FP 6.0
        program_mem[8]  = r_type(1,2,9,6'h20);     // R9=12
        program_mem[9]  = r_type(6,7,10,6'h30);    // R10=FP 5.0
        program_mem[10] = i_type(6'h2B,0,3,8);     // MEM[2]=12
        program_mem[11] = i_type(6'h04,3,9,1);     // BEQ taken, skip instruction 12
        program_mem[12] = i_type(6'h08,0,11,99);   // Wrong path, must not commit
        program_mem[13] = i_type(6'h08,0,12,42);   // R12=42

        // Renaming, true dependencies, WAR/WAW and out-of-order issue.
        program_mem[14] = i_type(6'h08,0,13,10);   // OLD R13=10
        program_mem[15] = i_type(6'h08,0,14,3);    // R14=3
        program_mem[16] = r_type(13,14,15,6'h18);  // MUL R15=30
        program_mem[17] = r_type(15,1,16,6'h20);   // R16=35, waits for MUL
        program_mem[18] = i_type(6'h08,0,17,77);   // Independent, can issue earlier
        program_mem[19] = r_type(13,1,18,6'h20);   // R18=15, reads OLD R13
        program_mem[20] = i_type(6'h08,0,13,100);  // NEW R13=100 (WAR)
        program_mem[21] = i_type(6'h08,0,19,1);    // R19=1
        program_mem[22] = i_type(6'h08,0,19,2);    // R19=2 (WAW)
        program_mem[23] = i_type(6'h2B,0,18,12);   // MEM[3]=15
        program_mem[24] = i_type(6'h23,0,20,12);   // R20=15 (ordered memory)
        program_mem[25] = i_type(6'h08,0,0,123);   // R0 remains zero
        program_mem[26] = 32'hFC000000;            // HALT

        expected_mem[0]=32'h40000000;
        expected_mem[1]=32'h40400000;
        expected_mem[2]=12; expected_mem[3]=15;
        expected_reg[1]=5; expected_reg[2]=7; expected_reg[3]=12;
        expected_reg[4]=7; expected_reg[5]=20;
        expected_reg[6]=32'h40000000; expected_reg[7]=32'h40400000;
        expected_reg[8]=32'h40C00000; expected_reg[9]=12;
        expected_reg[10]=32'h40A00000; expected_reg[11]=0;
        expected_reg[12]=42; expected_reg[13]=100; expected_reg[14]=3;
        expected_reg[15]=30; expected_reg[16]=35; expected_reg[17]=77;
        expected_reg[18]=15; expected_reg[19]=2; expected_reg[20]=15;

        for(i=0;i<256;i=i+1) begin
            dut_a.policy_ab.core.imem[i]=program_mem[i];
            dut_b.policy_ab.core.imem[i]=program_mem[i];
            dut_c.policy_c.core.imem[i]=program_mem[i];
            dut_a.policy_ab.core.dmem[i]=(i<2)?expected_mem[i]:0;
            dut_b.policy_ab.core.dmem[i]=(i<2)?expected_mem[i]:0;
            dut_c.policy_c.core.dmem[i]=(i<2)?expected_mem[i]:0;
        end
        repeat(3) @(negedge clk);
        rst=0;

        timeout=0;
        while(!(halted_a && halted_b && halted_c) && timeout<1000) begin
            @(negedge clk);
            timeout=timeout+1;
        end
        if(!(halted_a && halted_b && halted_c))
            $fatal(1,"FAIL: timeout A=%b B=%b C=%b",halted_a,halted_b,halted_c);

        // Explicit independent expectations for BOTH integer and FP registers.
        for(i=0;i<32;i=i+1) begin
            if(dut_a.policy_ab.core.rf.regs[i] !== expected_reg[i] ||
               dut_b.policy_ab.core.rf.regs[i] !== expected_reg[i] ||
               dut_c.policy_c.core.prf.data[dut_c.policy_c.core.rat.committed[i]] !== expected_reg[i]) begin
                errors=errors+1;
                $display("FAIL: R%0d expected=%08h A=%08h B=%08h C=%08h",i,expected_reg[i],
                    dut_a.policy_ab.core.rf.regs[i],dut_b.policy_ab.core.rf.regs[i],
                    dut_c.policy_c.core.prf.data[dut_c.policy_c.core.rat.committed[i]]);
            end
        end
        for(i=0;i<256;i=i+1) begin
            if(dut_a.policy_ab.core.dmem[i] !== expected_mem[i] ||
               dut_b.policy_ab.core.dmem[i] !== expected_mem[i] ||
               dut_c.policy_c.core.dmem[i] !== expected_mem[i]) begin
                errors=errors+1;
                $display("FAIL: memory word %0d expected=%08h A=%08h B=%08h C=%08h",i,expected_mem[i],
                    dut_a.policy_ab.core.dmem[i],dut_b.policy_ab.core.dmem[i],
                    dut_c.policy_c.core.dmem[i]);
            end
        end

        check32(completed_a,26,"A completed instructions incl HALT");
        check32(completed_b,26,"B completed instructions incl HALT");
        check32(completed_c,26,"C retired instructions incl HALT");
        check32(retire_count_c,26,"C in-order retirement count");
        check32(redirects_a,1,"A taken branch redirects");
        check32(redirects_b,1,"B taken branch redirects");
        check32(redirects_c,1,"C taken branch redirects");

        if(!(seen_dual_a && seen_dual_b && seen_dual_c)) begin
            errors=errors+1; $display("FAIL: dual issue not observed for all policies");
        end else $display("PASS: dual issue observed for A, B and C");

        if(issue_a<0 || older_a<0 || younger_a<0 || older_a>younger_a) begin
            errors=errors+1; $display("FAIL: A in-order completion");
        end else $display("PASS: A FMUL completes at %0d, ADD at %0d",older_a,younger_a);

        if(issue_b<0 || older_b<0 || younger_b<0 || younger_b>=older_b) begin
            errors=errors+1; $display("FAIL: B out-of-order completion");
        end else $display("PASS: B ADD completes at %0d, FMUL at %0d",younger_b,older_b);

        if(dependent_c<0 || independent_c<0 || independent_c>=dependent_c) begin
            errors=errors+1; $display("FAIL: C out-of-order issue not observed");
        end else $display("PASS: C independent ADDI issues at %0d, older dependent ADD at %0d",
                           independent_c,dependent_c);

        $display("A: cycles=%0d instructions=%0d CPI=%0.3f IPC=%0.3f",
            cycles_a,completed_a,1.0*cycles_a/completed_a,1.0*completed_a/cycles_a);
        $display("B: cycles=%0d instructions=%0d CPI=%0.3f IPC=%0.3f",
            cycles_b,completed_b,1.0*cycles_b/completed_b,1.0*completed_b/cycles_b);
        $display("C: cycles=%0d instructions=%0d CPI=%0.3f IPC=%0.3f",
            cycles_c,completed_c,1.0*cycles_c/completed_c,1.0*completed_c/cycles_c);

        if(errors==0) $display("ALL FINAL CPU TESTS PASSED");
        else $fatal(1,"FAIL: %0d final CPU checks",errors);
        $finish;
    end
endmodule
