// Datapath: FIFO -> IMEM (samples) and CMEM (coefficients) -> ALU (MAC) -> FP16. Wiring only, no logic.
// See MERGE_LOG.md D-019.
//   samples:      din (clk1) -> fifo -> imem -> din1 of alu
//   coefficients: cin -> cmem (written in S0) -> din2 of alu
// Same address k goes to IMEM and CMEM; both reads are registered, so b_k and x[n-k] reach the ALU together (D-005).
// Note: wen here is the CMEM write enable (active low); the FIFO's own wen port is valid_in (active high).
module datapath (
    input clk1,            // sample clock (FIFO write side)
    input clk2,            // core clock (everything else)
    input rstn,            // async reset, active low
    input clr,             // ALU clear, active low (controller CLEAR)
    input valid_in,        // new sample on din, active high (FIFO write enable)
    input ren,             // FIFO read, active high (controller REN)
    input update,          // IMEM shift, active high (controller UPDATE)
    input [5:0] caddr,     // CMEM address (controller cmem_counter)
    input cen,             // CMEM chip enable, active low (top-level input)
    input wen,             // CMEM write enable, active low (controller WEN: 0 only in S0)
    input [5:0] iaddr,     // IMEM address (controller imem_counter)
    input [15:0] din,      // data input, Q4.12
    input [15:0] cin,      // coefficient input, Q4.12
    output [31:0] fx_out,  // fixed-point accumulator, Q8.24
    output [15:0] dout,    // data output (FP16)
    output [15:0] imem_out, cmem_out,  // ALU operands (also debug outputs)
    output fifo_empty      // to controller EMPTY
);

    wire [15:0] fifo_out;

    alu alu_0 (
        .clk2(clk2),
        .rstn(rstn),
        .clr(clr),
        .din1(imem_out),
        .din2(cmem_out),
        .dout(fx_out),
        .fp_out(dout)
    );

    cmem cmem_0 (
        .clk2(clk2),
        .cen(cen),
        .wen(wen),
        .caddr(caddr),
        .din(cin),
        .dout(cmem_out)
    );

    imem imem_0 (
        .clk2(clk2),
        .rstn(rstn),
        .update(update),
        .iaddr(iaddr),
        .din(fifo_out),
        .dout(imem_out)
    );

    fifo fifo_0 (
        .clk1(clk1),
        .clk2(clk2),
        .rstn(rstn),
        .wen(valid_in),
        .ren(ren),
        .din(din),
        .dout(fifo_out),
        .empty(fifo_empty)
    );

endmodule
