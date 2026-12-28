module resource_checker(
    input [1:0] type0, type1,
    input int0_free, int1_free,
    input fp_free, lsu_free,

    output reg allow0, allow1,
    output reg resource_conflict
);

    always @* begin
        allow0 = 1;
        allow1 = 1;

        // Resources for first instruction
        case (type0)
            2'd0: allow0 = int0_free || int1_free;
            2'd1: allow0 = fp_free;
            2'd2: allow0 = lsu_free;
            default: allow0 = 1;
        endcase

        // Resources for second instruction
        case (type1)
            2'd0: allow1 = int0_free || int1_free;
            2'd1: allow1 = fp_free;
            2'd2: allow1 = lsu_free;
            default: allow1 = 1;
        endcase

        // Two instructions competing for resources
        if (allow0 && type0 == type1) begin
            case (type0)
                2'd0: allow1 = int0_free && int1_free;
                2'd1: allow1 = 0;
                2'd2: allow1 = 0;
                default: allow1 = 0;
            endcase
        end

        resource_conflict = !allow0 || !allow1;
    end

endmodule
