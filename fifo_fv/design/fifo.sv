module fifo( 
   clk,              // clock signal
   rst,              // synchronous, active-high reset
   in_read_ctrl,     // active-high read control signal
   in_write_ctrl,    // active-high write control signal
   in_write_data,    // 8-bit write data
   out_read_data,    // 8-bit read data
   out_is_full,      // 1-bit full flag
   out_is_empty      // 1-bit empty flag
);

   
parameter ENTRIES = 4; 
localparam [31:0] ENTRIES_LOG2 = $clog2(ENTRIES); // ENTRIES_LOG2 = log2_ceil(ENTRIES) = 2 for ENTRIES = 4
  
   input  logic       clk; 
   input  logic       rst;
   input  logic       in_read_ctrl;
   input  logic       in_write_ctrl;
   input  logic [7:0] in_write_data;
   output logic [7:0] out_read_data;
   output logic       out_is_full;
   output logic       out_is_empty;

   logic [ENTRIES_LOG2-1:0]  write_ptr;   // logic[1:0] for ENTRIES = 4, position to write in fifo_data
   logic [ENTRIES_LOG2-1:0]  read_ptr;    // logic[1:0] for ENTRIES = 4, position to read in fifo_data
   logic [ENTRIES-1:0] [7:0] fifo_data;   // logic[3:0][7:0] for ENTRIES = 4, FIFO entry, 4 entry, 8-bit
   logic [7:0]               head;        // data currently being read from fifo_data, combinational logic
   logic [ENTRIES_LOG2:0]    number_of_current_entries; // logic[2:0] for ENTRIES = 4, number of entries in fifo_data
   
// write_ptr: pointer to the next write position
// if in_write_ctrl is high, write the in_write_data to the fifo_data at the write_ptr position and increment write_ptr by 1
always_ff @(posedge clk) begin
   if (rst) begin
      write_ptr <= 0;
   end
   else if (in_write_ctrl) begin
      write_ptr <= write_ptr + 1'b1;
      fifo_data[write_ptr] <= in_write_data;
   end
end

// head: data at the read_ptr position, which is the data to be read when in_read_ctrl is high
always_comb begin
   head = fifo_data[read_ptr];
end
   
// read_ptr: pointer to the next read position
// if in_read_ctrl is high, read the data from the fifo_data at the read_ptr position and increment read_ptr by 1
always_ff @(posedge clk) begin
   if (rst) begin
      read_ptr <= 0;
   end
   else if (in_read_ctrl) begin
      read_ptr <= read_ptr + 1'b1;
      out_read_data <= head;
   end
end

// at reset, reset pointer so that fifo_data is empty
// if in_read_ctrl is high and in_write_ctrl is low, eject one entry, ensure full flag is false, empty flag marked if current_entries = 1
// if in_write_ctrl is high and in_read_ctrl is low, append one entry, empty is false, full marked if current_entries = 3
// if neither, mark both flag false
// no both read and write high case
always_ff @(posedge clk) begin
   if (rst) begin
      number_of_current_entries <= 0;
      out_is_empty <= 1;
      out_is_full <= 0;
   end
   else if (in_read_ctrl & ~in_write_ctrl ) begin
      number_of_current_entries <= number_of_current_entries - 1'b1;
      out_is_full <= 0;
      out_is_empty <= (number_of_current_entries == 1'b1);       
   end
   else if (~in_read_ctrl & in_write_ctrl) begin
      number_of_current_entries <= number_of_current_entries + 1'b1;
      out_is_empty <= 0;
      out_is_full <= (number_of_current_entries == (ENTRIES-1'b1)); 
   end
   // else if (~in_read_ctrl & ~in_write_ctrl) begin
   //    out_is_empty <= 0;
   //    out_is_full <= 0; 
   // end
end

// task 1A: cover properties for number_of_current_entries
   cover_entry_0: cover property (@(posedge clk) number_of_current_entries == 3'd0);
   cover_entry_1: cover property (@(posedge clk) number_of_current_entries == 3'd1);
   cover_entry_2: cover property (@(posedge clk) number_of_current_entries == 3'd2);
   cover_entry_3: cover property (@(posedge clk) number_of_current_entries == 3'd3);
   cover_entry_4: cover property (@(posedge clk) number_of_current_entries == 3'd4);
   cover_entry_5: cover property (@(posedge clk) number_of_current_entries == 3'd5);
   cover_entry_6: cover property (@(posedge clk) number_of_current_entries == 3'd6);

// task 1D: assumption to prevent reading from empty FIFO and writing to a full FIFO
   assume_read_empty: assume property (@(posedge clk) out_is_empty |-> ~in_read_ctrl);
   assume_write_full: assume property (@(posedge clk) out_is_full |-> ~in_write_ctrl);

   
endmodule
   
