// CMEM: 64x16 coefficient memory (clk2 domain); behaves like the single-port SRAM RF1SHD,
// folded into this one module. See MERGE_LOG.md D-013..D-015.
// CMEM[k] is coefficient b_k. One address per cycle: write or read, not both.
// Ports
//   cen    chip enable, active low (top-level input)     wen   write enable, active low (controller: 0 only in S0)
//   caddr  address (controller's cmem_counter)            din   coefficient to write (top-level cin)
//   dout   to the ALU as din2
// Timing (registered, like IMEM, so both ALU operands arrive one cycle after the address):
//   cen = 1:           nothing happens, dout holds
//   cen = 0, wen = 0:  CMEM[caddr] <= din, dout <= din (write-through)
//   cen = 0, wen = 1:  dout <= CMEM[caddr]
// No reset (SRAM, D-015): S0 writes all 64 slots right after reset, before the first read.
module cmem (
    input clk2,
    input cen,
    input wen,
    input [5:0] caddr,
    input [15:0] din,
    output reg [15:0] dout
);

    reg [15:0] CMEM [0:63];

    always @(posedge clk2) begin
        if (~cen) begin
            if (~wen) begin
                CMEM[caddr] <= din;
                dout <= din;   // write-through
            end
            else begin
                dout <= CMEM[caddr];
            end
        end
    end

endmodule
