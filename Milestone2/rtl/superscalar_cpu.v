// ECE447 Milestone 2 - pair-based dual-issue demonstration core.
// Requires the updated completion_policy, resource_checker, register_file_dual,
// dual_issue_unit, dependency_checker, fp_alu and Milestone1 alu modules.
// Instruction/data memory: 256 words each, byte-addressed, word-aligned.
// Unified register file (simplified FP); floating-point operands are binary32 bits.
// One group at a time; execution results are latched at issue and completion
// latency is modeled by the completion controller. No overlapping groups.
module superscalar_cpu(
    input clk,
    input rst,
    input policy_b,
    output reg halted,
    output reg [31:0] pc,
    output issue0, issue1,
    output done0, done1,
    output busy,
    output reg [31:0] cycles,
    output reg [31:0] completed_instructions,
    output reg [31:0] data_block_cycles,
    output reg [31:0] resource_block_cycles,
    output reg [31:0] branch_redirects
);
    reg [31:0] imem [0:255];
    reg [31:0] dmem [0:255];

    // Pending metadata stays stable until its completion pulse is consumed.
    reg pending0, pending1;
    reg write0_q, write1_q, store0_q, store1_q;
    reg halt0_q, redirect0_q;
    reg [4:0] dst0_q, dst1_q;
    reg [31:0] result0_q, result1_q;
    reg [31:0] addr0_q, addr1_q, storedata0_q, storedata1_q;
    reg [31:0] target0_q;
    assign busy = pending0 || pending1;

    // Dual fetch; no wraparound at the end of instruction memory.
    // Out-of-range PC terminates this demonstration.
    wire [31:0] pc_next = pc + 32'd4;
    wire [31:0] instr0 = (pc < 1024 && pc[1:0] == 0)
                          ? imem[pc[9:2]] : 32'hFC000000;
    wire [31:0] instr1 = (pc < 1020 && pc[1:0] == 0)
                          ? imem[pc_next[9:2]] : 32'd0;

    wire [4:0] s0a, s0b, d0, s1a, s1b, d1;
    wire w0, w1, imm0, imm1, shift0, shift1, mul0, mul1;
    wire load0, load1, store0, store1, fp_mul0, fp_mul1;
    wire halt0, halt1, serial0, serial1;
    wire [1:0] type0, type1, branch0, branch1;
    wire [3:0] ctrl0, ctrl1, latency0, latency1;

    m2_decode dec0(instr0, s0a, s0b, d0, w0, ctrl0, type0,
                   imm0, shift0, mul0, load0, store0, fp_mul0,
                   branch0, halt0, serial0, latency0);
    m2_decode dec1(instr1, s1a, s1b, d1, w1, ctrl1, type1,
                   imm1, shift1, mul1, load1, store1, fp_mul1,
                   branch1, halt1, serial1, latency1);

    // Pairwise hazard detection. Control instructions issue alone.
    wire valid0 = !rst && !halted && !busy;
    wire valid1 = valid0 && pc < 1020 && !serial0 && !serial1;
    wire raw, war, waw, dependency_conflict;
    dependency_checker dependencies(
        .v0(valid0), .s0a(s0a), .s0b(s0b), .d0(d0), .w0(w0),
        .v1(valid1), .s1a(s1a), .s1b(s1b), .d1(d1), .w1(w1),
        .raw(raw), .war(war), .waw(waw), .conflict(dependency_conflict)
    );

    wire allow0, allow1, resource_conflict, pair_blocked;
    // All units are available at group boundaries. The checker prevents
    // conflicts within a pair (only one FP unit and one load/store unit).
    resource_checker resources(
        .type0(type0), .type1(type1),
        .int0_free(!busy), .int1_free(!busy),
        .fp_free(!busy), .lsu_free(!busy),
        .allow0(allow0), .allow1(allow1),
        .resource_conflict(resource_conflict)
    );

    dual_issue_unit scheduler(
        .valid1(valid0), .valid2(valid1),
        .raw(raw), .war(war), .waw(waw),
        .resource1_ok(allow0), .resource2_ok(allow1),
        .issue1(issue0), .issue2(issue1), .pair_blocked(pair_blocked)
    );

    // Four reads and two completion/write-back ports.
    wire [31:0] a0, b0, a1, b1;
    register_file_dual rf(
        .clk(clk), .rst(rst),
        .rs0(s0a), .rt0(s0b), .a0(a0), .b0(b0),
        .rs1(s1a), .rt1(s1b), .a1(a1), .b1(b1),
        .we0(done0 && pending0 && write0_q), .rd0(dst0_q), .wd0(result0_q),
        .we1(done1 && pending1 && write1_q), .rd1(dst1_q), .wd1(result1_q)
    );

    // Execution units: two integer lanes, shared floating-point unit and LSU.
    wire [31:0] ext0 = {{16{instr0[15]}}, instr0[15:0]};
    wire [31:0] ext1 = {{16{instr1[15]}}, instr1[15:0]};
    wire [31:0] alu_a0 = shift0 ? {27'd0,instr0[10:6]} : a0;
    wire [31:0] alu_a1 = shift1 ? {27'd0,instr1[10:6]} : a1;
    wire [31:0] alu_b0 = imm0 ? ext0 : b0;
    wire [31:0] alu_b1 = imm1 ? ext1 : b1;
    wire [31:0] int_result0, int_result1;
    wire zero0, zero1;
    alu alu0(alu_a0, alu_b0, ctrl0, int_result0, zero0);
    alu alu1(alu_a1, alu_b1, ctrl1, int_result1, zero1);

    wire use_fp0 = (type0 == 2'd1);
    wire [31:0] fp_result;
    fp_alu fpu(
        .a(use_fp0 ? a0 : a1), .b(use_fp0 ? b0 : b1),
        .op(use_fp0 ? fp_mul0 : fp_mul1), .result(fp_result)
    );

    wire [31:0] address0 = a0 + ext0;
    wire [31:0] address1 = a1 + ext1;
    wire use_lsu0 = (type0 == 2'd2);
    wire [31:0] lsu_addr = use_lsu0 ? address0 : address1;
    wire lsu_addr_ok = (lsu_addr < 1024 && lsu_addr[1:0] == 0);
    // This teaching model assumes valid aligned memory accesses;
    // invalid loads return 0 and invalid stores are ignored.
    wire [31:0] load_result = lsu_addr_ok ? dmem[lsu_addr[9:2]] : 32'd0;
    wire [31:0] result0 = load0 ? load_result :
                    (type0 == 2'd1) ? fp_result :
                    mul0 ? (a0 * b0) : int_result0;
    wire [31:0] result1 = load1 ? load_result :
                    (type1 == 2'd1) ? fp_result :
                    mul1 ? (a1 * b1) : int_result1;

    // Predict sequential PC; serialize control instructions.
    // Redirect on taken branch/jump at completion. No younger group is
    // allowed to issue while a control instruction is unresolved.
    wire taken0 = (branch0 == 2'd1 && a0 == b0) ||
                  (branch0 == 2'd2 && !a0[31]) ||
                  (branch0 == 2'd3);
    wire [31:0] branch_target = pc_next + (ext0 << 2);
    wire [31:0] jump_target = {pc_next[31:28],instr0[25:0],2'b00};
    wire [31:0] target0 = (branch0 == 2'd3) ? jump_target : branch_target;

    completion_policy completion(
        .clk(clk), .reset(rst), .policy_b(policy_b),
        .valid0(issue0), .valid1(issue1),
        .latency0(latency0), .latency1(latency1),
        .done0(done0), .done1(done1)
    );

    always @(posedge clk) begin
        if (rst) begin
            pc <= 0;
            halted <= 0;
            pending0 <= 0; pending1 <= 0;
            write0_q <= 0; write1_q <= 0;
            store0_q <= 0; store1_q <= 0;
            halt0_q <= 0; redirect0_q <= 0;
            dst0_q <= 0; dst1_q <= 0;
            result0_q <= 0; result1_q <= 0;
            addr0_q <= 0; addr1_q <= 0;
            storedata0_q <= 0; storedata1_q <= 0;
            target0_q <= 0;
            cycles <= 0;
            completed_instructions <= 0;
            data_block_cycles <= 0;
            resource_block_cycles <= 0;
            branch_redirects <= 0;
            // Memory is initialized by the testbench, not reset here.
        end else if (!halted) begin
            cycles <= cycles + 1;

            if (valid1 && issue0 && !issue1) begin
                if (dependency_conflict)
                    data_block_cycles <= data_block_cycles + 1;
                else if (!allow1)
                    resource_block_cycles <= resource_block_cycles + 1;
            end

            if (issue0) begin
                pending0 <= 1;
                write0_q <= w0;
                dst0_q <= d0;
                result0_q <= result0;
                store0_q <= store0;
                addr0_q <= address0;
                storedata0_q <= b0;
                halt0_q <= halt0;
                redirect0_q <= taken0;
                target0_q <= target0;
                pc <= pc + (issue1 ? 32'd8 : 32'd4);
            end

            if (issue1) begin
                pending1 <= 1;
                write1_q <= w1;
                dst1_q <= d1;
                result1_q <= result1;
                store1_q <= store1;
                addr1_q <= address1;
                storedata1_q <= b1;
            end

            // Consume registered completion pulses; writes occur at this edge.
            // HALT is counted as a completed instruction by this convention.
            completed_instructions <= completed_instructions
                 + ((done0 && pending0) ? 32'd1 : 32'd0)
                 + ((done1 && pending1) ? 32'd1 : 32'd0);

            if (done0 && pending0) begin
                pending0 <= 0;
                if (store0_q && addr0_q < 1024 && addr0_q[1:0] == 0)
                    dmem[addr0_q[9:2]] <= storedata0_q;
                if (redirect0_q) begin
                    pc <= target0_q;
                    branch_redirects <= branch_redirects + 1;
                end
                if (halt0_q)
                    halted <= 1;
            end

            if (done1 && pending1) begin
                pending1 <= 0;
                if (store1_q && addr1_q < 1024 && addr1_q[1:0] == 0)
                    dmem[addr1_q[9:2]] <= storedata1_q;
            end
        end
    end
endmodule

// Decoder produces *actual* source registers for hazard checking.
// Unused operands map to R0. Custom R-type extensions are documented below.
// Invalid/unsupported instructions terminate instead of silently writing.
module m2_decode(
    input [31:0] instr,
    output reg [4:0] srca, srcb, dst,
    output reg writes,
    output reg [3:0] alu_ctrl,
    output reg [1:0] unit_type,
    output reg use_imm, use_shift, use_mul,
    output reg is_load, is_store, fp_mul,
    output reg [1:0] branch_kind,
    output reg is_halt, serial,
    output reg [3:0] latency
);
    wire [5:0] opcode = instr[31:26];
    always @* begin
        srca = 0; srcb = 0; dst = 0;
        writes = 0; alu_ctrl = 0; unit_type = 0;
        use_imm = 0; use_shift = 0; use_mul = 0;
        is_load = 0; is_store = 0; fp_mul = 0;
        branch_kind = 0; is_halt = 0; serial = 0;
        latency = 1;

        case (opcode)
            6'h00: begin
                if (instr != 32'd0) begin
                    srca = instr[25:21];
                    srcb = instr[20:16];
                    dst = instr[15:11];
                    writes = 1;
                    case (instr[5:0])
                        6'h20: alu_ctrl = 0; // ADD
                        6'h22: alu_ctrl = 1; // SUB
                        6'h24: alu_ctrl = 2; // AND
                        6'h25: alu_ctrl = 3; // OR
                        6'h26: alu_ctrl = 4; // XOR
                        6'h27: alu_ctrl = 5; // NOR
                        6'h00: begin alu_ctrl = 6; srca = 0; use_shift = 1; end // SLL
                        6'h02: begin alu_ctrl = 7; srca = 0; use_shift = 1; end // SRL
                        6'h2A: alu_ctrl = 8; // SLT
                        6'h18: begin use_mul = 1; latency = 3; end // custom MUL rd,rs,rt
                        6'h30: begin unit_type = 1; latency = 3; end // custom FADD
                        6'h31: begin unit_type = 1; fp_mul = 1; latency = 4; end // custom FMUL
                        default: begin writes = 0; is_halt = 1; serial = 1; end
                    endcase
                end
            end
            6'h08: begin // ADDI
                srca = instr[25:21]; dst = instr[20:16];
                writes = 1; use_imm = 1;
            end
            6'h23: begin // LW
                srca = instr[25:21]; dst = instr[20:16];
                writes = 1; use_imm = 1; is_load = 1;
                unit_type = 2; latency = 2;
            end
            6'h2B: begin // SW
                srca = instr[25:21]; srcb = instr[20:16];
                use_imm = 1; is_store = 1;
                unit_type = 2; latency = 2;
            end
            6'h04: begin // BEQ
                srca = instr[25:21]; srcb = instr[20:16];
                unit_type = 3; branch_kind = 1; serial = 1;
            end
            6'h01: begin // BGEZ with rt=1
                srca = instr[25:21]; unit_type = 3; serial = 1;
                if (instr[20:16] == 5'd1) branch_kind = 2;
                else is_halt = 1;
            end
            6'h02: begin // J
                unit_type = 3; branch_kind = 3; serial = 1;
            end
            6'h3F: begin // HALT
                unit_type = 3; is_halt = 1; serial = 1;
            end
            default: begin unit_type = 3; is_halt = 1; serial = 1; end
        endcase
    end
endmodule
