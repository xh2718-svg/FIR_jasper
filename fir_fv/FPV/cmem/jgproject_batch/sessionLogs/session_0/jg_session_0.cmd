# ----------------------------------------
# Jasper Version Info
# tool      : Jasper 2024.06
# platform  : Linux 4.18.0-553.198.1.el8_10.x86_64
# version   : 2024.06p002 64 bits
# build date: 2024.09.02 16:28:38 UTC
# ----------------------------------------
# started   : 2026-12-17 13:26:09 EST
# hostname  : cadpc40.(none)
# pid       : 889747
# arguments : '-label' 'session_0' '-console' '//127.0.0.1:36423' '-nowindow' '-style' 'windows' '-exitonerror' '-data' 'AAAAxHicY2RgYLCp////PwMYMD6A0Aw2jAyoAMRnQhUJbEChGRhYYZoZkAQ4GHQZ0hgKGMqAbB4gO4khkaGEIZkhA8jnAvILGIoY8hmygDw5IJkO56cC1ZQwxKOoFwDSuUCZXAY9sFgO2BYAXu0V3Q==' '-proj' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/cmem/jgproject_batch/sessionLogs/session_0' '-init' '-hidden' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/cmem/jgproject_batch/.tmp/.initCmds.tcl' 'cmem.tcl' '-hidden' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/cmem/jgproject_batch/.tmp/.postCmds.tcl'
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
exit -force
