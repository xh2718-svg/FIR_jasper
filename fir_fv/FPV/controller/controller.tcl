# FPV run script for the FIR controller (fir_fv, module controller)
# Run from this folder: cd FPV/controller && jg -fpv controller.tcl &
# Results: results/controller/controller.md

clear -all

# Locate the source files
set DESIGN_PATH ../../designs
set PROP_PATH   ../../properties

# Read the RTL and the checker
# The checker attaches itself with bind
analyze -sv12 ${DESIGN_PATH}/controller.v
analyze -sv12 ${PROP_PATH}/v_controller.sva

# Build the design model
elaborate -top controller

# Set up clock and reset
# EMPTY is a free input, no assumptions
clock clk2
reset ~rstn

# Inspect the design
get_design_info

# Prove all properties
prove -all

# Report proof results
report