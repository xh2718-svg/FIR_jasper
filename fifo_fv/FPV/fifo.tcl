# FPV run script for the 4-deep ring FIFO (FIFO homework, Task 1)
# Run from this folder:  cd FPV && jg -fpv fifo.tcl
# Structure follows Jasper's FPV_verilog_sva_example.tcl (jasper_tutorial/FPV)
clear -all

# Locate the source files (path is relative to FPV/, where jg is started)
set DESIGN_PATH ../design

# Read the RTL. -sv12 (not -verilog) because the cover/assume
# properties are written inside fifo.sv itself (no bind, no .sva file)
analyze -sv12 ${DESIGN_PATH}/fifo.sv

# Build the design model. fifo is the only module, so it is the top
elaborate -top fifo

# Define the clock and reset. rst is ACTIVE-HIGH in fifo.sv,
# so it is "rst", not "~rst" as in the tutorial's "~rstN"
clock clk
reset rst

# Inspect the design, run all properties, print the results
get_design_info
prove -all
report
