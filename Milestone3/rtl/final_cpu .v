`timescale 1ns/1ps
// Policy selector for the ECE447 demonstration.
// POLICY=0: Milestone 2 in-order issue and completion.
// POLICY=1: Milestone 2 in-order issue / out-of-order completion.
// POLICY=2: Milestone 3 out-of-order issue and in-order retirement.
//
// Compile with superscalar_cpu.v (including m2_decode), alu.v, fp_alu.v,
// all of the updated M2 dependencies, and ONE copy each of free_list,
// register_alias_table and physical_register_file supplied by the team.
// This file replaces the single-port reservation station/ROB with an
// integrated dual-dispatch instruction window and circular ROB for Policy C.
module final_cpu #(parameter POLICY=2)(
    input clk, rst,
    output halted,
    output [31:0] pc,
    output issue0, issue1, done0, done1,
    output [31:0] cycles, completed_instructions, branch_redirects
);
    generate
        if (POLICY == 2) begin : policy_c
            ooo_cpu core(
                .clk(clk), .rst(rst), .halted(halted), .pc(pc),
                .issue0(issue0), .issue1(issue1), .done0(done0), .done1(done1),
                .cycles(cycles), .completed_instructions(completed_instructions),
                .branch_redirects(branch_redirects)
            );
        end else begin : policy_ab
            superscalar_cpu core(
                .clk(clk), .rst(rst), .policy_b(POLICY == 1),
                .halted(halted), .pc(pc),
                .issue0(issue0), .issue1(issue1), .done0(done0), .done1(done1),
                .busy(), .cycles(cycles),
                .completed_instructions(completed_instructions),
                .data_block_cycles(), .resource_block_cycles(),
                .branch_redirects(branch_redirects)
            );
        end
    endgenerate
endmodule

// POLICY C: 16-entry ROB and instruction window, two fetch/dispatch slots,
// two execution lanes, single in-order retirement. Shared FP and LSU.
// Branches and memory ops execute only at the ROB head; younger pure
// computations may execute speculatively. A taken branch flushes younger
// work at retirement, restoring the committed mapping and free list.
module ooo_cpu(
    input clk, rst,
    output reg halted,
    output reg [31:0] pc,
    output reg issue0, issue1,
    output wire done0, done1,
    output reg [31:0] cycles, completed_instructions, branch_redirects
);
    localparam N=16, IDXW=4;
    reg [31:0] imem[0:255], dmem[0:255];

    reg [IDXW-1:0] head, tail;
    reg [IDXW:0] count;
    reg stop_fetch;

    // Integrated reservation station / reorder buffer.
    reg [N-1:0] valid, issued, finished, writes_dst;
    reg [N-1:0] ready_a, ready_b, serial;
    reg [N-1:0] saved_store, saved_redirect, saved_halt;
    reg [31:0] instruction[0:N-1], instruction_pc[0:N-1];
    reg [31:0] value_a[0:N-1], value_b[0:N-1];
    reg [5:0] tag_a[0:N-1], tag_b[0:N-1];
    reg [4:0] arch_dst[0:N-1];
    reg [5:0] phys_dst[0:N-1], old_dst[0:N-1];
    reg [1:0] unit_type[0:N-1];
    reg [31:0] saved_addr[0:N-1], saved_data[0:N-1], saved_target[0:N-1];

    wire retire = !rst && !halted && count != 0 && valid[head] && finished[head];
    wire flush = retire && saved_redirect[head];
    wire halt_retire = retire && saved_halt[head];
    wire retire_dst = retire && writes_dst[head];

    // Fetch / decode the two next instructions.
    wire [31:0] pc_next = pc + 32'd4;
    wire [31:0] ins0 = (pc < 1024 && pc[1:0]==0) ? imem[pc[9:2]] : 32'hFC000000;
    wire [31:0] ins1 = (pc < 1020 && pc[1:0]==0) ? imem[pc_next[9:2]] : 32'hFC000000;
    wire [4:0] sa0,sb0,rd0,sa1,sb1,rd1;
    wire wr0,wr1,halt0,halt1,ser0,ser1;
    wire [1:0] type0,type1;

    m2_decode fetch_dec0(.instr(ins0),.srca(sa0),.srcb(sb0),.dst(rd0),
        .writes(wr0),.alu_ctrl(),.unit_type(type0),.use_imm(),.use_shift(),
        .use_mul(),.is_load(),.is_store(),.fp_mul(),.branch_kind(),
        .is_halt(halt0),.serial(ser0),.latency());
    m2_decode fetch_dec1(.instr(ins1),.srca(sa1),.srcb(sb1),.dst(rd1),
        .writes(wr1),.alu_ctrl(),.unit_type(type1),.use_imm(),.use_shift(),
        .use_mul(),.is_load(),.is_store(),.fp_mul(),.branch_kind(),
        .is_halt(halt1),.serial(ser1),.latency());

    // Allocate physical registers: if only the younger writes, it uses
    // the FIRST free tag, not the second one.
    wire need0 = wr0 && rd0!=0;
    wire need1 = wr1 && rd1!=0;
    wire alloc_valid, alloc_valid2;
    wire [5:0] free0,free1;
    wire dispatch0 = !rst && !halted && !stop_fetch && !flush && !halt_retire &&
                     count < N && (!need0 || alloc_valid);
    wire dispatch1 = dispatch0 && count < N-1 && pc < 1020 && !halt0 &&
                     (!need1 || (need0 ? alloc_valid2 : alloc_valid));
    wire rename0 = dispatch0 && need0;
    wire rename1 = dispatch1 && need1;
    wire [5:0] new0 = free0;
    wire [5:0] new1 = rename0 ? free1 : free0;
    wire [5:0] ps0,pt0,ps1,pt1,old0,old1;

    free_list #(.PHYS(64),.PW(6)) fl(
        .clk(clk),.reset(rst),
        .alloc_en(rename0 || rename1),.alloc_en2(rename0 && rename1),
        .alloc_valid(alloc_valid),.alloc_valid2(alloc_valid2),
        .alloc_tag(free0),.alloc_tag2(free1),
        .free_en(retire_dst),.free_en2(1'b0),
        .free_tag(old_dst[head]),.free_tag2(6'd0),
        .used_tag(phys_dst[head]),.used_tag2(6'd0),.flush(flush)
    );

    register_alias_table #(.PW(6)) rat(
        .clk(clk),.reset(rst),.flush(flush),
        .rs1(sa0),.rt1(sb0),.rd1(rd0),.rename_en1(rename0),.new_tag1(new0),
        .rs2(sa1),.rt2(sb1),.rd2(rd1),.rename_en2(rename1),.new_tag2(new1),
        .ps1(ps0),.pt1(pt0),.ps2(ps1),.pt2(pt1),
        .old_tag1(old0),.old_tag2(old1),
        .commit_en1(retire_dst),.commit_en2(1'b0),
        .commit_rd1(arch_dst[head]),.commit_rd2(5'd0),
        .commit_tag1(phys_dst[head]),.commit_tag2(6'd0)
    );

    // Two execution lanes. The result is calculated at issue, then
    // held for the instruction's modeled execution latency.
    reg [1:0] lane_busy, lane_write, lane_store, lane_redirect, lane_halt;
    reg [3:0] lane_count[0:1];
    reg [IDXW-1:0] lane_id[0:1];
    reg [1:0] lane_type[0:1];
    reg [5:0] lane_dst[0:1];
    reg [31:0] lane_result[0:1], lane_address[0:1], lane_data[0:1], lane_target[0:1];

    assign done0 = !rst && !halted && !flush && lane_busy[0] && lane_count[0]==1;
    assign done1 = !rst && !halted && !flush && lane_busy[1] && lane_count[1]==1;
    wire wb0 = done0 && lane_write[0];
    wire wb1 = done1 && lane_write[1];

    wire [31:0] a0,b0,a1,b1;
    wire ra0,rb0,ra1,rb1;
    physical_register_file #(.PHYS(64),.PW(6)) prf(
        .clk(clk),.reset(rst),
        .alloc_en(rename0 || rename1),.alloc_en2(rename0 && rename1),
        .alloc_tag(free0),.alloc_tag2(free1),
        .write_en(wb0),.write_en2(wb1),
        .write_tag(lane_dst[0]),.write_tag2(lane_dst[1]),
        .write_data(lane_result[0]),.write_data2(lane_result[1]),
        .read_tag1(ps0),.read_tag2(pt0),.read_tag3(ps1),.read_tag4(pt1),
        .read_data1(a0),.read_data2(b0),.read_data3(a1),.read_data4(b1),
        .read_ready1(ra0),.read_ready2(rb0),.read_ready3(ra1),.read_ready4(rb1)
    );

    // A new physical register can still contain stale data on this edge.
    // The younger member of a RAW pair must wait for the older result.
    wire younger_raw_a = rename0 && sa1==rd0;
    wire younger_raw_b = rename0 && sb1==rd0;

    // Oldest-ready selection, scanning the circular ROB in program order.
    // Control and memory operations cannot bypass earlier ROB entries.
    wire fp_busy = (lane_busy[0] && lane_type[0]==1) ||
                   (lane_busy[1] && lane_type[1]==1);
    wire lsu_busy = (lane_busy[0] && lane_type[0]==2) ||
                    (lane_busy[1] && lane_type[1]==2);
    reg [IDXW-1:0] selected0,selected1;
    integer k,idx;
    always @* begin
        issue0=0; issue1=0; selected0=0; selected1=0; idx=0;
        if (!rst && !halted && !flush && !halt_retire && (!lane_busy[0] || !lane_busy[1])) begin
            for(k=0;k<N;k=k+1) begin
                idx=(head+k)%N;
                if(valid[idx] && !issued[idx] && ready_a[idx] && ready_b[idx] &&
                   ((!serial[idx] && unit_type[idx]!=2) || idx==head) &&
                   (unit_type[idx]!=1 || !fp_busy) &&
                   (unit_type[idx]!=2 || !lsu_busy)) begin
                    if(!issue0) begin
                        issue0=1; selected0=idx;
                    end else if(!issue1 && !lane_busy[0] && !lane_busy[1] &&
                         (unit_type[idx]!=1 || unit_type[selected0]!=1) &&
                         (unit_type[idx]!=2 || unit_type[selected0]!=2)) begin
                        issue1=1; selected1=idx;
                    end
                end
            end
        end
    end

    wire start0 = issue0 && !lane_busy[0];
    wire start1 = issue1 || (issue0 && lane_busy[0] && !lane_busy[1]);
    wire [IDXW-1:0] id0 = selected0;
    wire [IDXW-1:0] id1 = issue1 ? selected1 : selected0;
    wire [31:0] ea0=value_a[id0], eb0=value_b[id0];
    wire [31:0] ea1=value_a[id1], eb1=value_b[id1];

    // Shared FP and memory resources, plus two integer ALUs.
    wire [1:0] et0,et1;
    wire [3:0] lat0,lat1;
    wire fmul0,fmul1,st0,st1,redirect0,redirect1,eh0,eh1;
    wire [31:0] result0,result1,addr0,addr1,target0,target1;
    wire [31:0] fp_result,load_result;
    wire fp_select0 = start0 && et0==1;
    wire lsu_select0 = start0 && et0==2;
    wire [31:0] lsu_address = lsu_select0 ? addr0 : addr1;
    assign load_result = (lsu_address < 1024 && lsu_address[1:0]==0)
                        ? dmem[lsu_address[9:2]] : 32'd0;
    fp_alu fpu(.a(fp_select0 ? ea0 : ea1),
               .b(fp_select0 ? eb0 : eb1),
               .op(fp_select0 ? fmul0 : fmul1),.result(fp_result));

    m3_execute_lane x0(.instr(instruction[id0]),.ip(instruction_pc[id0]),
        .a(ea0),.b(eb0),.fp_value(fp_result),.load_value(load_result),
        .unit_type(et0),.latency(lat0),.fp_mul(fmul0),
        .result(result0),.address(addr0),.store(st0),
        .redirect(redirect0),.target(target0),.halt(eh0));
    m3_execute_lane x1(.instr(instruction[id1]),.ip(instruction_pc[id1]),
        .a(ea1),.b(eb1),.fp_value(fp_result),.load_value(load_result),
        .unit_type(et1),.latency(lat1),.fp_mul(fmul1),
        .result(result1),.address(addr1),.store(st1),
        .redirect(redirect1),.target(target1),.halt(eh1));

    wire [IDXW-1:0] tail2=tail+1'b1;
    integer j;
    always @(posedge clk) begin
        if(rst) begin
            pc<=0; halted<=0; stop_fetch<=0;
            head<=0; tail<=0; count<=0;
            valid<=0; issued<=0; finished<=0; writes_dst<=0;
            ready_a<=0; ready_b<=0; serial<=0;
            saved_store<=0; saved_redirect<=0; saved_halt<=0;
            lane_busy<=0; lane_write<=0; lane_store<=0;
            lane_redirect<=0; lane_halt<=0;
            cycles<=0; completed_instructions<=0; branch_redirects<=0;
            for(j=0;j<N;j=j+1) begin
                instruction[j]<=0; instruction_pc[j]<=0;
                value_a[j]<=0; value_b[j]<=0;
                tag_a[j]<=0; tag_b[j]<=0;
                arch_dst[j]<=0; phys_dst[j]<=0; old_dst[j]<=0;
                unit_type[j]<=0;
                saved_addr[j]<=0; saved_data[j]<=0; saved_target[j]<=0;
            end
            for(j=0;j<2;j=j+1) begin
                lane_count[j]<=0; lane_id[j]<=0; lane_type[j]<=0; lane_dst[j]<=0;
                lane_result[j]<=0; lane_address[j]<=0; lane_data[j]<=0; lane_target[j]<=0;
            end
        end else if(!halted) begin
            cycles<=cycles+1;

            // Architectural retirement happens strictly at ROB head.
            if(retire) begin
                completed_instructions<=completed_instructions+1;
                if(saved_store[head] && saved_addr[head]<1024 && saved_addr[head][1:0]==0)
                    dmem[saved_addr[head][9:2]]<=saved_data[head];
                if(halt_retire) halted<=1;
            end

            if(flush) begin
                // Taken control transfer. Discard all uncommitted work.
                // The RAT and free list restore their committed state.
                pc<=saved_target[head];
                branch_redirects<=branch_redirects+1;
                head<=0; tail<=0; count<=0;
                valid<=0; issued<=0; finished<=0;
                lane_busy<=0; stop_fetch<=0;
            end else begin
                count<=count+
                   (dispatch0 ? 5'd1 : 5'd0)+(dispatch1 ? 5'd1 : 5'd0)
                   -(retire ? 5'd1 : 5'd0);
                if(retire) begin
                    valid[head]<=0; finished[head]<=0; head<=head+1'b1;
                end

                // Wake both operands from either completion bus.
                for(j=0;j<N;j=j+1) begin
                    if(valid[j] && !issued[j]) begin
                        if(wb0 && !ready_a[j] && tag_a[j]==lane_dst[0]) begin
                            ready_a[j]<=1; value_a[j]<=lane_result[0];
                        end
                        if(wb0 && !ready_b[j] && tag_b[j]==lane_dst[0]) begin
                            ready_b[j]<=1; value_b[j]<=lane_result[0];
                        end
                        if(wb1 && !ready_a[j] && tag_a[j]==lane_dst[1]) begin
                            ready_a[j]<=1; value_a[j]<=lane_result[1];
                        end
                        if(wb1 && !ready_b[j] && tag_b[j]==lane_dst[1]) begin
                            ready_b[j]<=1; value_b[j]<=lane_result[1];
                        end
                    end
                end

                // Two in-order dispatch slots. Both are allowed even on
                // architectural RAW/WAR/WAW; renaming resolves false deps.
                if(dispatch0) begin
                    valid[tail]<=1; issued[tail]<=0; finished[tail]<=0;
                    instruction[tail]<=ins0; instruction_pc[tail]<=pc;
                    writes_dst[tail]<=rename0; arch_dst[tail]<=rd0;
                    phys_dst[tail]<=rename0 ? new0 : 6'd0;
                    old_dst[tail]<=old0; unit_type[tail]<=type0; serial[tail]<=ser0;
                    tag_a[tail]<=ps0; tag_b[tail]<=pt0;
                    ready_a[tail]<=ra0; ready_b[tail]<=rb0;
                    value_a[tail]<=a0; value_b[tail]<=b0;
                    tail<=tail+(dispatch1 ? 4'd2 : 4'd1);
                    pc<=pc+(dispatch1 ? 32'd8 : 32'd4);
                    if(halt0 || (dispatch1 && halt1)) stop_fetch<=1;
                end
                if(dispatch1) begin
                    valid[tail2]<=1; issued[tail2]<=0; finished[tail2]<=0;
                    instruction[tail2]<=ins1; instruction_pc[tail2]<=pc_next;
                    writes_dst[tail2]<=rename1; arch_dst[tail2]<=rd1;
                    phys_dst[tail2]<=rename1 ? new1 : 6'd0;
                    old_dst[tail2]<=old1; unit_type[tail2]<=type1; serial[tail2]<=ser1;
                    tag_a[tail2]<=ps1; tag_b[tail2]<=pt1;
                    ready_a[tail2]<=ra1 && !younger_raw_a;
                    ready_b[tail2]<=rb1 && !younger_raw_b;
                    value_a[tail2]<=a1; value_b[tail2]<=b1;
                end

                // Two execution lanes can finish independently.
                for(j=0;j<2;j=j+1) begin
                    if(lane_busy[j]) begin
                        if(lane_count[j]<=1) begin
                            lane_busy[j]<=0; lane_count[j]<=0;
                            finished[lane_id[j]]<=1;
                            saved_store[lane_id[j]]<=lane_store[j];
                            saved_addr[lane_id[j]]<=lane_address[j];
                            saved_data[lane_id[j]]<=lane_data[j];
                            saved_redirect[lane_id[j]]<=lane_redirect[j];
                            saved_target[lane_id[j]]<=lane_target[j];
                            saved_halt[lane_id[j]]<=lane_halt[j];
                        end else lane_count[j]<=lane_count[j]-1'b1;
                    end
                end

                if(start0) begin
                    issued[id0]<=1; lane_busy[0]<=1; lane_count[0]<=lat0;
                    lane_id[0]<=id0; lane_type[0]<=et0;
                    lane_dst[0]<=phys_dst[id0]; lane_write[0]<=writes_dst[id0];
                    lane_result[0]<=result0; lane_address[0]<=addr0; lane_data[0]<=eb0;
                    lane_store[0]<=st0; lane_redirect[0]<=redirect0;
                    lane_target[0]<=target0; lane_halt[0]<=eh0;
                end
                if(start1) begin
                    issued[id1]<=1; lane_busy[1]<=1; lane_count[1]<=lat1;
                    lane_id[1]<=id1; lane_type[1]<=et1;
                    lane_dst[1]<=phys_dst[id1]; lane_write[1]<=writes_dst[id1];
                    lane_result[1]<=result1; lane_address[1]<=addr1; lane_data[1]<=eb1;
                    lane_store[1]<=st1; lane_redirect[1]<=redirect1;
                    lane_target[1]<=target1; lane_halt[1]<=eh1;
                end
            end
        end
    end
endmodule

// Execution datapath shared with the Milestone 2 instruction encoding.
// The model assumes valid aligned addresses and simplified binary32 FP.
module m3_execute_lane(
    input [31:0] instr, ip, a, b, fp_value, load_value,
    output [1:0] unit_type,
    output [3:0] latency,
    output fp_mul,
    output [31:0] result, address,
    output store, redirect,
    output [31:0] target,
    output halt
);
    wire [3:0] ctrl;
    wire imm, shift, mul, load;
    wire [1:0] branch_kind;
    m2_decode dec(.instr(instr),.srca(),.srcb(),.dst(),.writes(),
        .alu_ctrl(ctrl),.unit_type(unit_type),.use_imm(imm),
        .use_shift(shift),.use_mul(mul),.is_load(load),.is_store(store),
        .fp_mul(fp_mul),.branch_kind(branch_kind),.is_halt(halt),
        .serial(),.latency(latency));
    wire [31:0] ext={{16{instr[15]}},instr[15:0]};
    wire [31:0] alu_result;
    alu integer_alu(.a(shift ? {27'd0,instr[10:6]} : a),
        .b(imm ? ext : b),.alu_ctrl(ctrl),.result(alu_result),.zero());
    assign address=a+ext;
    assign result=load ? load_value :
        (unit_type==1) ? fp_value : mul ? a*b : alu_result;
    assign redirect=(branch_kind==1 && a==b) ||
                    (branch_kind==2 && !a[31]) || branch_kind==3;
    wire [31:0] next_ip=ip+32'd4;
    assign target=(branch_kind==3) ? {next_ip[31:28],instr[25:0],2'b00}
                                  : next_ip+(ext<<2);
endmodule
