// IMEM: 64x16 shift register holding the last 64 input samples (clk2 domain). See MERGE_LOG.md D-011, D-012.
// IMEM[0] is the newest sample x[n], IMEM[k] is x[n-k].
// Ports
//   rstn    async reset, active low: all slots and dout to 0 (D-012)
//   update  1 = shift din in (from the controller, S1/S3); din comes from the FIFO
//   iaddr   slot to read (controller's imem_counter)       dout  to the ALU as din1
// Timing (registered, like the CMEM SRAM, so both ALU operands arrive one cycle after the address):
//   update = 1: IMEM[0] <= din, IMEM[k] <= IMEM[k-1], dout <= din (iaddr ignored)
//   update = 0: dout <= IMEM[iaddr]
// Checks (Formal/sva/v_imem.sva): new sample on dout, zeros after reset (proven); shift order for all 64 slots (timed out).
module imem (
    input clk2,
    input rstn,
    input update,
    input [5:0] iaddr,
    input [15:0] din,
    output reg [15:0] dout
);

    integer i;
    reg [15:0] IMEM [0:63];

    always @(posedge clk2 or negedge rstn) begin
        if (~rstn) begin
            for (i = 0; i < 64; i = i + 1) begin
                IMEM[i] <= 16'd0;
            end
            dout <= 16'd0;   // D-012: was not reset
        end
        else if (update) begin
            IMEM[0] <= din;
            for (i = 1; i < 64; i = i + 1) begin
                IMEM[i] <= IMEM[i-1];
            end
            dout <= din;
        end
        else begin
            dout <= IMEM[iaddr];
        end
    end

endmodule
