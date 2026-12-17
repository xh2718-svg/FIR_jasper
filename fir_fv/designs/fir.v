// Top level: 64-tap, 16-bit FIR filter, y[n] = sum over k = 0..63 of b_k * x[n-k]. See MERGE_LOG.md D-021..D-023.
// Clocks (fixed ratio and fixed phase, D-016)
//   clk1  sample clock, 10 kHz: FIFO write side
//   clk2  core clock, 1 MHz: FIFO read side, controller, IMEM, CMEM, ALU
// Interface assumptions
//   rstn      asserted asynchronously; released synchronously to clk2 (no reset synchronizer, D-021)
//   cin       b_k in the k-th clk2 cycle after reset release (controller S0, 64 cycles) (D-022)
//   cen       held at 0 (D-022)
//   valid_in  sampled on every clk1 edge: high at k edges = k samples (D-017)
// Output: dout (FP16) and fx_out (Q8.24) hold y[n] while valid_out = 1, for one clk2 cycle.
module fir (
    input clk1,             // sample clock
    input clk2,             // core clock
    input rstn,             // async reset, active low
    input valid_in,         // new sample on din, active high
    input cen,              // CMEM chip enable, active low (hold at 0)
    input [15:0] din,       // data input, Q4.12
    input [15:0] cin,       // coefficient input, Q4.12 (used in S0 only)
    output valid_out,       // dout and fx_out valid, one clk2 cycle
    output [15:0] dout,     // data output, FP16
    // debug outputs
    output [31:0] fx_out,   // fixed-point accumulator, Q8.24 (D-023: was an unused internal wire)
    output [15:0] imem_out, cmem_out,
    output [5:0] cmem_counter, imem_counter,
    output [2:0] state      // controller state (D-023: was an unused internal wire)
);

    // controller <-> datapath signals
    wire WEN, EMPTY, UPDATE, REN, CLEAR;

    datapath datapath_0 (
        .clk1(clk1),
        .clk2(clk2),
        .rstn(rstn),
        .clr(CLEAR),
        .valid_in(valid_in),
        .ren(REN),
        .update(UPDATE),
        .caddr(cmem_counter),
        .iaddr(imem_counter),
        .cen(cen),
        .wen(WEN),
        .din(din),
        .cin(cin),
        .fx_out(fx_out),
        .dout(dout),
        .imem_out(imem_out),
        .cmem_out(cmem_out),
        .fifo_empty(EMPTY)
    );

    controller controller_0 (
        .clk2(clk2),
        .rstn(rstn),
        .REN(REN),
        .WEN(WEN),
        .VALID_OUT(valid_out),
        .EMPTY(EMPTY),
        .UPDATE(UPDATE),
        .CLEAR(CLEAR),
        .cmem_counter(cmem_counter),
        .imem_counter(imem_counter),
        .state(state)
    );

endmodule
