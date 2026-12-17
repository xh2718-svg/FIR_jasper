# ----------------------------------------
# Jasper Version Info
# tool      : Jasper 2024.06
# platform  : Linux 4.18.0-553.198.1.el8_10.x86_64
# version   : 2024.06p002 64 bits
# build date: 2024.09.02 16:28:38 UTC
# ----------------------------------------
# started   : 2026-12-17 13:16:12 EST
# hostname  : cadpc40.(none)
# pid       : 882557
# arguments : '-label' 'session_0' '-console' '//127.0.0.1:43167' '-nowindow' '-style' 'windows' '-exitonerror' '-data' 'AAAAwnicY2RgYLCp////PwMYMD6A0Aw2jAyoAMRnQhUJbEChGRhYYZoZkAQ4GHQZ0hgKGMqAbB4gO4khkaGEIZkhA8jnAvILGIoY8hmygDw5IJkO56cC1ZQwxKOo5wOycxhKGfTAIjlgOwAxfRV7' '-proj' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/alu/jgproject_batch/sessionLogs/session_0' '-init' '-hidden' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/alu/jgproject_batch/.tmp/.initCmds.tcl' 'alu.tcl' '-hidden' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/alu/jgproject_batch/.tmp/.postCmds.tcl'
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
exit -force
