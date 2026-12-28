module fp_alu(
    input [31:0] a,
    input [31:0] b,
    input op,
    output reg [31:0] result
);

    reg sign_a, sign_b, sign_r;

    integer exp_a, exp_b, exp_r;
    integer diff, i;

    reg [23:0] mant_a, mant_b;

    reg [27:0] ma, mb, mr;
    reg [47:0] product;
    reg [24:0] rounded;

    // Right shift with sticky bit
    function [27:0] shift_sticky;
        input [27:0] value;
        input integer amount;
        integer j;
        begin
            shift_sticky = value;

            for (j = 0; j < 28; j = j + 1)
                if (j < amount)
                    shift_sticky =
                        {1'b0, shift_sticky[27:2],
                         shift_sticky[1] | shift_sticky[0]};
        end
    endfunction

    always @* begin

        sign_a = a[31];
        sign_b = b[31];

        exp_a = a[30:23];
        exp_b = b[30:23];

        mant_a = {1'b1, a[22:0]};
        mant_b = {1'b1, b[22:0]};

        sign_r = 0;
        exp_r = 0;
        diff = 0;

        ma = 0;
        mb = 0;
        mr = 0;
        product = 0;
        rounded = 0;

        result = 32'd0;

        // Unsupported NaN or infinity inputs
        if (exp_a == 255 || exp_b == 255)
            result = 32'h7FC00000;

        // Multiplication involving zero
        else if (op && (exp_a == 0 || exp_b == 0))
            result = 32'd0;

        // Addition involving zero
        else if (!op && exp_a == 0)
            result = (exp_b == 0) ? 32'd0 : b;

        else if (!op && exp_b == 0)
            result = a;

        else begin

            // FADD
            if (op == 0) begin

                ma = {1'b0, mant_a, 3'b000};
                mb = {1'b0, mant_b, 3'b000};

                // Align exponents
                if (exp_a >= exp_b) begin
                    diff = exp_a - exp_b;
                    mb = shift_sticky(mb, diff);
                    exp_r = exp_a;
                end
                else begin
                    diff = exp_b - exp_a;
                    ma = shift_sticky(ma, diff);
                    exp_r = exp_b;
                end

                // Add or subtract significands
                if (sign_a == sign_b) begin
                    mr = ma + mb;
                    sign_r = sign_a;
                end
                else if (ma >= mb) begin
                    mr = ma - mb;
                    sign_r = sign_a;
                end
                else begin
                    mr = mb - ma;
                    sign_r = sign_b;
                end

                // Normalize
                if (mr[27]) begin
                    mr = shift_sticky(mr, 1);
                    exp_r = exp_r + 1;
                end

                for (i = 0; i < 27; i = i + 1)
                    if (mr != 0 && !mr[26]) begin
                        mr = mr << 1;
                        exp_r = exp_r - 1;
                    end

            end

            // FMUL
            else begin

                sign_r = sign_a ^ sign_b;
                exp_r = exp_a + exp_b - 127;

                product = mant_a * mant_b;

                if (product[47]) begin
                    mr = {1'b0, product[47:24],
                          product[23], product[22],
                          |product[21:0]};

                    exp_r = exp_r + 1;
                end
                else begin
                    mr = {1'b0, product[46:23],
                          product[22], product[21],
                          |product[20:0]};
                end
            end

            // Round to nearest, ties to even
            rounded = {1'b0, mr[26:3]};

            if (mr[2] && (mr[1] || mr[0] || mr[3]))
                rounded = rounded + 1'b1;

            if (rounded[24]) begin
                rounded = rounded >> 1;
                exp_r = exp_r + 1;
            end

            // Pack final result
            if (mr == 0 || exp_r <= 0)
                result = 32'd0;

            else if (exp_r >= 255)
                result = {sign_r, 8'hFF, 23'd0};

            else
                result = {sign_r, exp_r[7:0],
                          rounded[22:0]};

        end
    end

endmodule
