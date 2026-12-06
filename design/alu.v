// ALU: multiply-accumulate for the 64-tap FIR (clk2 domain). See MERGE_LOG.md D-001..D-008.
//   dout   <= dout + din1 * din2   signed, Q4.12 x Q4.12 -> Q8.24, wraps mod 2^32  (D-003, D-007)
//   fp_out <= fx2fp(new dout)      so fp_out == fx2fp(dout) after every edge        (D-002)
// Ports
//   rstn   async reset, active low (D-001)     clr    clear, active low, from controller (D-004)
//   din1   sample x[n-k] from IMEM (D-005)      din2   coefficient b_k from CMEM (D-005)
//   dout   accumulator, Q8.24 (D-006)           fp_out dout as 16-bit float
// Timing: one MAC per clk2 edge; din1/din2 arrive one cycle after the controller's address.
// Verified (Formal/sva/v_alu.sva): clear, fp_out matches dout, MAC result, no overflow.
module alu (
    input             clk2, rstn, clr,
    input      [15:0] din1, din2,
    output reg [31:0] dout,
    output reg [15:0] fp_out
);
    // keep prod a separate signed wire: inline in "dout + ..." it would be zero-extended
    wire signed [31:0] prod  = $signed(din1) * $signed(din2);
    wire        [31:0] ndout = dout + prod;
    wire        [15:0] nfp_out;
    fx2fp fx2fp_0 (.fx_32(ndout), .fp_16(nfp_out));

    always @(posedge clk2 or negedge rstn) begin
        if (!rstn) begin
            dout   <= 32'd0;
            fp_out <= 16'd0;
        end
        else if (!clr) begin
            dout   <= 32'd0;
            fp_out <= 16'd0;
        end
        else begin
            dout   <= ndout;
            fp_out <= nfp_out;
        end
    end
endmodule
