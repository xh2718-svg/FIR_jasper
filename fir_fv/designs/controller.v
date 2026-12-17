// Controller: FSM of the FIR core (clk2 domain). See MERGE_LOG.md D-020.
// States
//   S0  load:  WEN = 0, writes cin into CMEM[cmem_counter] for counter 0..63; once, right after reset
//   S1  idle:  wait for a sample in the FIFO
//   S2  MAC:   counter k = 0..63 is the IMEM and CMEM address (both counters are equal here).
//              k = 0 is the read-latency cycle: CLEAR = 0, the ALU stays cleared.
//              From k = 1 the ALU adds x[n-(k-1)] * b_(k-1).
//   S4  last:  the ALU adds x[n-63] * b_63
//   S3  done:  VALID_OUT = 1 for this one cycle (ALU holds y[n]; CLEAR = 0 clears it at the next edge)
// Starting a sample (S1 or S3, EMPTY = 0): UPDATE = 1 (IMEM shifts in the FIFO output), REN = 1 (FIFO pops),
// counters to 0, go to S2. After that: 64 cycles in S2, 1 in S4, then S3.
// Encodings 010, 100 and 101 are unused; default goes to S1.
module controller (
    input clk2,
    input rstn,                   // async reset, active low -> S0
    input EMPTY,                  // FIFO empty
    output reg WEN,               // CMEM write enable, active low (0 only in S0)
    output reg VALID_OUT,         // dout valid (S3)
    output reg CLEAR,             // ALU clear, active low (1 only while accumulating)
    output reg UPDATE,            // IMEM shift
    output reg REN,               // FIFO read
    output reg [5:0] cmem_counter, imem_counter,   // CMEM / IMEM address
    output reg [2:0] state
);

    reg [2:0] next_state;
    reg [5:0] cmem_next_counter, imem_next_counter;

    localparam S0 = 3'b000; // load coefficients
    localparam S1 = 3'b001; // idle
    localparam S2 = 3'b011; // MAC, k = 0..63
    localparam S3 = 3'b110; // done, output valid
    localparam S4 = 3'b111; // last product

    always @(*) begin
        // defaults: hold state and counters, all controls inactive
        next_state = state;
        cmem_next_counter = cmem_counter;
        imem_next_counter = imem_counter;
        WEN = 1'b1;
        UPDATE = 1'b0;
        CLEAR = 1'b0;
        VALID_OUT = 1'b0;
        REN = 1'b0;

        case (state)
            S0: begin
                WEN = 1'b0;
                if (cmem_counter < 6'd63) begin
                    cmem_next_counter = cmem_counter + 6'd1;
                end
                else begin
                    cmem_next_counter = 6'd0;
                    next_state = S1;
                end
            end
            S1, S3: begin
                VALID_OUT = (state == S3);  // S3: result valid this cycle
                if (~EMPTY) begin           // start the next sample
                    next_state = S2;
                    UPDATE = 1'b1;
                    REN = 1'b1;
                    cmem_next_counter = 6'd0;
                    imem_next_counter = 6'd0;
                end
                else begin
                    next_state = S1;
                end
            end
            S2: begin
                if (imem_counter > 6'd0) begin
                    CLEAR = 1'b1;           // accumulate from k = 1 (k = 0: read latency)
                end
                if (imem_counter < 6'd63) begin
                    cmem_next_counter = cmem_counter + 6'd1;
                    imem_next_counter = imem_counter + 6'd1;
                end
                else begin
                    imem_next_counter = 6'd0;
                    cmem_next_counter = 6'd0;
                    next_state = S4;
                end
            end
            S4: begin
                CLEAR = 1'b1;
                next_state = S3;
            end
            default: begin
                next_state = S1;
            end
        endcase
    end

    always @(posedge clk2 or negedge rstn) begin
        if (~rstn) begin
            imem_counter <= 6'd0;
            cmem_counter <= 6'd0;
            state <= S0;
        end
        else begin
            state <= next_state;
            cmem_counter <= cmem_next_counter;
            imem_counter <= imem_next_counter;
        end
    end

endmodule
