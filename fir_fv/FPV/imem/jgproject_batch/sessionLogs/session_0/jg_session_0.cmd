# ----------------------------------------
# Jasper Version Info
# tool      : Jasper 2024.06
# platform  : Linux 4.18.0-553.198.1.el8_10.x86_64
# version   : 2024.06p002 64 bits
# build date: 2024.09.02 16:28:38 UTC
# ----------------------------------------
# started   : 2026-12-17 13:16:55 EST
# hostname  : cadpc40.(none)
# pid       : 883488
# arguments : '-label' 'session_0' '-console' '//127.0.0.1:34129' '-nowindow' '-style' 'windows' '-exitonerror' '-data' 'AAAAxHicY2RgYLCp////PwMYMD6A0Aw2jAyoAMRnQhUJbEChGRhYYZoZkAQ4GHQZ0hgKGMqAbB4gO4khkaGEIZkhA8jnAvILGIoY8hmygDw5IJkO56cC1ZQwxKOoF2DIZMgFyuQy6IHFcsC2AABfZRXj' '-proj' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/imem/jgproject_batch/sessionLogs/session_0' '-init' '-hidden' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/imem/jgproject_batch/.tmp/.initCmds.tcl' 'imem.tcl' '-hidden' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/imem/jgproject_batch/.tmp/.postCmds.tcl'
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
exit -force
