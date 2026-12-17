// fx2fp: 32-bit fixed point (Q8.24, two's complement) to 16-bit float
// (1 sign, 5 exponent, 10 mantissa bits; bias 15). Combinational. See MERGE_LOG.md D-009, D-010.
//   leading 1 at bit 10 or above: normal,    exp = msb - 9, mantissa = 10 bits below the leading 1
//   otherwise (|x| < 1024):        subnormal, exp = 0,       mantissa = |x|[9:0] (exact)
// Truncates (no rounding), like matlab/fir/fx2fp.m.
// Fixed vs Charlie's version (D-009): normal starts at bit 10, not 11, so |x| in [1024, 2048)
// keeps its leading 1 (IEEE). matlab/fir/fx2fp.m still has the old behavior.
// Verified (Formal/sva/v_fx2fp.sva): sign, no Inf/NaN, zero, subnormal, normal, IEEE at 1024, no false zero.
module fx2fp (
    input [31:0] fx_32,
    output [15:0] fp_16
);

    wire sign;
    wire [31:0] fx_32_abs;
    reg [4:0] msb; // position of the leading 1 among bits 31..9 (0 if none)
    wire normal;
    wire [31:0] fx_32_shifted;
    wire [4:0] exp;
    wire [9:0] mantissa;
    integer k;

    // absolute value
    assign sign = fx_32[31];
    assign fx_32_abs = sign ? ~fx_32 + 1'b1 : fx_32;

    // priority encoder: the highest set bit wins
    always @(*) begin
        msb = 5'd0;
        for (k = 9; k < 32; k = k + 1) begin
            if (fx_32_abs[k]) begin
                msb = k[4:0];
            end
        end
    end

    // leading 1 at bit 10 or above: normal number, 10 bits below the leading 1
    // otherwise: exponent 0 and the low 10 bits
    assign normal = (msb >= 5'd10);   // D-009: was 5'd11
    assign fx_32_shifted = fx_32_abs >> (msb - 5'd10);
    assign exp = normal ? msb - 5'd9 : 5'd0;
    assign mantissa = normal ? fx_32_shifted[9:0] : fx_32_abs[9:0];
    assign fp_16 = {sign, exp, mantissa};

endmodule
