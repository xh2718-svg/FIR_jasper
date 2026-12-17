# ----------------------------------------
# Jasper Version Info
# tool      : Jasper 2024.06
# platform  : Linux 4.18.0-553.198.1.el8_10.x86_64
# version   : 2024.06p002 64 bits
# build date: 2024.09.02 16:28:38 UTC
# ----------------------------------------
# started   : 2026-12-16 06:17:01 EST
# hostname  : cadpc40.(none)
# pid       : 497880
# arguments : '-label' 'session_0' '-console' '//127.0.0.1:42787' '-nowindow' '-style' 'windows' '-exitonerror' '-data' 'AAAAxHicY2RgYLCp////PwMYMD6A0Aw2jAyoAMRnQhUJbEChGRhYYZoZkAQ4GHQZ0hgKGMqAbB4gO4khkaGEIZkhA8jnAvILGIoY8hmygDw5IJkO56cC1ZQwxKOoFwCalAnE+Qx6YLEcsC0AXw0V3w==' '-proj' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/fifo/jgproject_batch/sessionLogs/session_0' '-init' '-hidden' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/fifo/jgproject_batch/.tmp/.initCmds.tcl' 'fifo.tcl' '-hidden' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/fifo/jgproject_batch/.tmp/.postCmds.tcl'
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
exit -force
