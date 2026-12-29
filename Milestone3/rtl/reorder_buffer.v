`timescale 1ns/1ps
// Circular ROB: out-of-order completion, in-order commit.
// Flush clears all entries and resets the ROB.
module reorder_buffer #(parameter N=8, TAGW=6, IDXW=3)(
    input wire clk,
    input wire reset,
    input wire flush,
    input wire alloc_en,
    input wire [TAGW-1:0] alloc_arch_dst,
    input wire [TAGW-1:0] alloc_phys_dst,
    input wire [TAGW-1:0] alloc_old_dst,   // register this instruction replaces
    output reg alloc_ready,
    output reg [IDXW-1:0] alloc_id,
    input wire complete_en,
    input wire [IDXW-1:0] complete_id,
    input wire [31:0] complete_value,
    input wire commit_ready,
    output reg commit_valid,
    output reg [IDXW-1:0] commit_id,
    output reg [31:0] commit_value,
    output reg [TAGW-1:0] commit_arch_dst,
    output reg [TAGW-1:0] commit_phys_dst,
    output reg [TAGW-1:0] commit_old_dst   // goes back to the free list
);

    reg valid[0:N-1], done[0:N-1];
    reg [31:0] value[0:N-1];
    reg [TAGW-1:0] archdst[0:N-1], physdst[0:N-1];

    reg [TAGW-1:0] olddst[0:N-1];

    reg [IDXW-1:0] head, tail;
    reg [IDXW:0] count;
    integer i;

    always @* begin
        alloc_ready = (count < N) && !flush;
        alloc_id = tail;

        commit_valid = (count != 0) &&
                       valid[head] && done[head] && !flush;

        commit_id = head;
        commit_value = value[head];
        commit_arch_dst = archdst[head];
        commit_phys_dst = physdst[head];
        commit_old_dst = olddst[head];
    end

    always @(posedge clk) begin
        if (reset) begin
            head <= 0;
            tail <= 0;
            count <= 0;

            for (i=0; i<N; i=i+1) begin
                valid[i] <= 0;
                done[i] <= 0;
            end
        end
        else if (flush) begin
            head <= 0;
            tail <= 0;
            count <= 0;

            for (i=0; i<N; i=i+1) begin
                valid[i] <= 0;
                done[i] <= 0;
            end
        end
        else begin
            if (alloc_en && alloc_ready) begin
                valid[tail] <= 1;
                done[tail] <= 0;
                archdst[tail] <= alloc_arch_dst;
                physdst[tail] <= alloc_phys_dst;
                olddst[tail] <= alloc_old_dst;
                tail <= (tail == N-1) ? 0 : tail+1'b1;
            end

            if (complete_en && (complete_id < N) &&
                valid[complete_id]) begin
                done[complete_id] <= 1;
                value[complete_id] <= complete_value;
            end

            if (commit_ready && commit_valid) begin
                valid[head] <= 0;
                done[head] <= 0;
                head <= (head == N-1) ? 0 : head+1'b1;
            end

            case ({alloc_en && alloc_ready,
                   commit_ready && commit_valid})
                2'b10: count <= count+1'b1;
                2'b01: count <= count-1'b1;
                default: count <= count;
            endcase
        end
    end

endmodule
