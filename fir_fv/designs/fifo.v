// FIFO: one-entry dual-clock FIFO; write side on clk1 (10 kHz sample clock), read side on clk2 (core clock).
// See MERGE_LOG.md D-016..D-018.
// Ports
//   wen    = top-level valid_in, sampled on every clk1 rising edge: high at k edges = k samples (D-017)
//   ren    = controller REN                   din   sample from outside
//   dout   stored sample, to IMEM             empty 1 = nothing waiting, to controller EMPTY
// Timing
//   clk1 edge, wen = 1 and empty:  dout <= din, wptr flips (empty -> 0); a write while full is ignored (D-018)
//   clk2 edge, ren = 1 and !empty: rptr flips (empty -> 1); dout is already valid (first-word fall-through)
// Clock-domain crossing (D-016): empty compares wptr (clk1) and rptr (clk2) with no synchronizer.
//   Relies on the lab spec: clk1 and clk2 have a fixed ratio and fixed phase (testbench: clk1 rises
//   half a clk2 period away from any clk2 rising edge). Not safe for truly asynchronous clocks.
module fifo (
    input clk1,
    input clk2,
    input rstn,
    input wen, // 1: write enable
    input ren, // 1: read enable
    input [15:0] din,
    output reg [15:0] dout,
    output empty
);

    reg rptr, wptr;

    assign empty = (rptr == wptr);

    always @(posedge clk1 or negedge rstn) begin
        if (~rstn) begin
            wptr <= 1'b0;
            dout <= 16'd0;
        end
        else if (wen && empty) begin
            dout <= din;
            wptr <= ~wptr;
        end
    end

    always @(posedge clk2 or negedge rstn) begin
        if (~rstn) begin
            rptr <= 1'b0;
        end
        else if (ren && ~empty) begin
            rptr <= ~rptr;
        end
    end

endmodule
