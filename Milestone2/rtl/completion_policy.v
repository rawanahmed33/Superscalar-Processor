
module completion_policy(
    input wire clk,
    input wire reset,
    input wire policy_b,

    input wire valid0,
    input wire valid1,

    input wire [3:0] latency0,
    input wire [3:0] latency1,

    output reg done0,
    output reg done1
);

    reg active0, active1;
    reg [3:0] count0, count1;

    reg finished0, finished1;

    reg slot0_required;
    reg slot0_retired;

    always @(posedge clk) begin

        if (reset) begin
            active0 <= 0;
            active1 <= 0;

            count0 <= 0;
            count1 <= 0;

            finished0 <= 0;
            finished1 <= 0;

            done0 <= 0;
            done1 <= 0;

            slot0_required <= 0;
            slot0_retired <= 0;
        end

        else begin

            done0 <= 0;
            done1 <= 0;

      
            if (valid0 && !active0 && !finished0) begin
                active0 <= 1;
                count0 <= (latency0 == 0) ? 1 : latency0;
                slot0_required <= 1;
            end

          
            if (valid1 && !active1 && !finished1) begin
                active1 <= 1;
                count1 <= (latency1 == 0) ? 1 : latency1;

              
                if (!valid0 && !active0 && !finished0)
                    slot0_retired <= 1;
            end

         
            if (active0) begin
                if (count0 <= 1) begin
                    active0 <= 0;
                    finished0 <= 1;
                end
                else begin
                    count0 <= count0 - 1'b1;
                end
            end

            if (active1) begin
                if (count1 <= 1) begin
                    active1 <= 0;
                    finished1 <= 1;
                end
                else begin
                    count1 <= count1 - 1'b1;
                end
            end

            if (!policy_b) begin

                if (finished0) begin
                    done0 <= 1;
                    finished0 <= 0;
                    slot0_retired <= 1;
                end

                if (finished1 &&
                    (!slot0_required || slot0_retired)) begin

                    done1 <= 1;
                    finished1 <= 0;
                end
            end

         
            else begin

                if (finished0) begin
                    done0 <= 1;
                    finished0 <= 0;
                    slot0_retired <= 1;
                end

                if (finished1) begin
                    done1 <= 1;
                    finished1 <= 0;
                end

            end

        end
    end

endmodule

