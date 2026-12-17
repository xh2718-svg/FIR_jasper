# FPV run script for the multiply-accumulate ALU (fir_fv, module alu)
# Run from this folder:  cd FPV/alu && jg -fpv alu.tcl &
# Results: results/alu/alu.md
clear -all

# Locate the source files (paths are relative to FPV/alu/, where jg is started)
set DESIGN_PATH ../../designs
set PROP_PATH   ../../properties

# Read the RTL (unchanged) and the checker; the checker attaches itself with bind
# alu.v instantiates fx2fp, so both RTL files are read
analyze -sv12 ${DESIGN_PATH}/alu.v ${DESIGN_PATH}/fx2fp.v
analyze -sv12 ${PROP_PATH}/v_alu.sva

# Build the design model: the ALU alone is the top
# -bbox_mul 64: keep multipliers up to 64 bits (Jasper black-boxes them by default,
# which makes their outputs free and gives false counterexamples)
elaborate -top alu -bbox_mul 64

# Clock: clk2; reset: rstn is active low, applied at startup, high afterwards
clock clk2
reset ~rstn

# Inspect the design, run all properties, print the results
get_design_info
prove -all
report
