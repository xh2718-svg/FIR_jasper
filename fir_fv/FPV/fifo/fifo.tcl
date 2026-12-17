# FPV run script for the dual-clock FIFO (fir_fv, module fifo)
# Run from this folder:  cd FPV/fifo && jg -fpv fifo.tcl &
# Results: results/fifo/fifo.md
clear -all

# Locate the source files (paths are relative to FPV/fifo/, where jg is started)
set DESIGN_PATH ../../designs
set PROP_PATH   ../../properties

# Read the RTL (unchanged) and the checker; the checker attaches itself with bind
analyze -verilog ${DESIGN_PATH}/fifo.v
analyze -sv12    ${PROP_PATH}/v_fifo.sva

# Build the design model: the FIFO alone is the top
elaborate -top fifo

# Clocks: free (clk1 and clk2 are free inputs), so every ratio and edge order is checked
clock -none

# Reset: rstn is active low; Jasper applies it at startup and keeps it high afterwards
reset ~rstn

# Inspect the design, run all properties, print the results
get_design_info
prove -all
report
