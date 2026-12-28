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

    always @(posedge clk) begin
        if (reset) begin
            active0 <= 0;
            active1 <= 0;

            count0 <= 0;
            count1 <= 0;

            done0 <= 0;
            done1 <= 0;
        end
        else begin

            done0 <= 0;
            done1 <= 0;

            // Accept a new instruction group
            if (!active0 && !active1) begin

                if (valid0) begin
                    active0 <= 1;
                    count0 <= (latency0 == 0) ?
                              1 : latency0;
                end

                if (valid1) begin
                    active1 <= 1;
                    count1 <= (latency1 == 0) ?
                              1 : latency1;
                end

            end
            else begin

                // Older instruction
                if (active0) begin
                    if (count0 <= 1) begin
                        done0 <= 1;
                        active0 <= 0;
                        count0 <= 0;
                    end
                    else
                        count0 <= count0 - 1'b1;
                end

                // Younger instruction
                if (active1) begin

                    if (count1 > 1)
                        count1 <= count1 - 1'b1;

                    else begin

                        // Policy B or older instruction
                        // has already completed
                        if (policy_b ||
                            !active0 ||
                            count0 <= 1) begin

                            done1 <= 1;
                            active1 <= 0;
                            count1 <= 0;

                        end
                    end
                end
            end
        end
    end
endmodule
