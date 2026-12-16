// Task 2: two FIFOs driven by the same inputs; assertions check their outputs match.
// 2A: FIFO1 = FIFO2 = fifo_no_bug (default)          -> all asserts expected proven
// 2B: FIFO1 = fifo_bug, FIFO2 = fifo_no_bug           -> analyze with +define+TASK2B, expect cex
// 2C: as 2B + over-constraint (no idle cycles)       -> +define+TASK2B +define+TASK2C, false proof
module TWOFIFOWRAPPER (
   input  logic       clk,
   input  logic       rst,
   input  logic       in_read_ctrl,
   input  logic       in_write_ctrl,
   input  logic [7:0] in_write_data,
   output logic [7:0] out1_read_data,
   output logic       out1_is_full,
   output logic       out1_is_empty,
   output logic [7:0] out2_read_data,
   output logic       out2_is_full,
   output logic       out2_is_empty
);

// FIFO1: design under test
`ifdef TASK2B
   fifo_bug FIFO1 (
`else
   fifo_no_bug FIFO1 (
`endif
      .clk           (clk),
      .rst           (rst),
      .in_read_ctrl  (in_read_ctrl),
      .in_write_ctrl (in_write_ctrl),
      .in_write_data (in_write_data),
      .out_read_data (out1_read_data),
      .out_is_full   (out1_is_full),
      .out_is_empty  (out1_is_empty)
   );

// FIFO2: reference (fixed design)
   fifo_no_bug FIFO2 (
      .clk           (clk),
      .rst           (rst),
      .in_read_ctrl  (in_read_ctrl),
      .in_write_ctrl (in_write_ctrl),
      .in_write_data (in_write_data),
      .out_read_data (out2_read_data),
      .out_is_full   (out2_is_full),
      .out_is_empty  (out2_is_empty)
   );

// assumptions: same from task01 to ensure FIFO function correctly
   assume_read_empty: assume property (@(posedge clk) out2_is_empty |-> ~in_read_ctrl);
   assume_write_full: assume property (@(posedge clk) out2_is_full |-> ~in_write_ctrl);

// 2C only: over-constraint "the FIFO is never idle" (always a read or a write).
// The bug lives in the idle branch, so this hides it and 2B falsely proves.
`ifdef TASK2C
   assume_no_idle: assume property (@(posedge clk) in_read_ctrl || in_write_ctrl);
`endif

// assertions: full and empty flas should match at any time, and out_read_data should match 1 cycle after in_read_ctrl high
   assert_same_full:  assert property (@(posedge clk) out1_is_full == out2_is_full);
   assert_same_empty: assert property (@(posedge clk) out1_is_empty == out2_is_empty);
   assert_same_data:  assert property (@(posedge clk) in_read_ctrl |=> (out1_read_data == out2_read_data));

// covers: task 2C overconstrain the inputs
   cover_full:      cover property (@(posedge clk) out2_is_full);
   cover_read_full: cover property (@(posedge clk) out2_is_full ##1 in_read_ctrl);
// idle cycle (no read, no write): becomes unreachable under the 2C over-constraint
   cover_idle:      cover property (@(posedge clk) ~in_read_ctrl && ~in_write_ctrl);

endmodule
