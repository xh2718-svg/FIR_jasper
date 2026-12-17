# FPV run script for the coefficient memory (fir_fv, module cmem)
# Run from this folder:  cd FPV/cmem && jg -fpv cmem.tcl &
# Results: results/cmem/cmem.md
clear -all

# Locate the source files (paths are relative to FPV/cmem/, where jg is started)
set DESIGN_PATH ../../designs
set PROP_PATH   ../../properties

# Read the RTL (unchanged) and the checker; the checker attaches itself with bind
analyze -sv12 ${DESIGN_PATH}/cmem.v
analyze -sv12 ${PROP_PATH}/v_cmem.sva

# Build the design model: the CMEM alone is the top
elaborate -top cmem

# Clock: clk2
clock clk2

# Reset: cmem.v has no reset (SRAM model), so every register starts at 0.
# Without this, the checker's written flags start arbitrary and give false counterexamples.
reset -none -non_resettable_regs 0

# Inspect the design, run all properties, print the results
get_design_info
prove -all
report
