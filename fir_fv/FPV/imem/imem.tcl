# FPV run script for the input-sample shift register (fir_fv, module imem)
# Run from this folder:  cd FPV/imem && jg -fpv imem.tcl &
# Results: results/imem/imem.md
clear -all

# Locate the source files (paths are relative to FPV/imem/, where jg is started)
set DESIGN_PATH ../../designs
set PROP_PATH   ../../properties

# Read the RTL (unchanged) and the checker; the checker attaches itself with bind
analyze -sv12 ${DESIGN_PATH}/imem.v
analyze -sv12 ${PROP_PATH}/v_imem.sva

# Build the design model: the IMEM alone is the top
elaborate -top imem

# Clock: clk2; reset: rstn is active low, applied at startup, high afterwards
clock clk2
reset ~rstn

# Inspect the design, run all properties, print the results
get_design_info
prove -all
report
