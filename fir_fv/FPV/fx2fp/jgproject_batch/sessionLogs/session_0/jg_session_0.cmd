# ----------------------------------------
# Jasper Version Info
# tool      : Jasper 2024.06
# platform  : Linux 4.18.0-553.198.1.el8_10.x86_64
# version   : 2024.06p002 64 bits
# build date: 2024.09.02 16:28:38 UTC
# ----------------------------------------
# started   : 2026-12-16 06:30:29 EST
# hostname  : cadpc40.(none)
# pid       : 501816
# arguments : '-label' 'session_0' '-console' '//127.0.0.1:45331' '-nowindow' '-style' 'windows' '-exitonerror' '-data' 'AAAAxnicY2RgYLCp////PwMYMD6A0Aw2jAyoAMRnQhUJbEChGRhYYZoZkAQ4GHQZ0hgKGMqAbB4gO4khkaGEIZkhA8jnAvILGIoY8hmygDw5IJkO56cC1ZQwxKOoFwKaVMFgBDZPDyyaA7YHAIstFiM=' '-proj' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/fx2fp/jgproject_batch/sessionLogs/session_0' '-init' '-hidden' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/fx2fp/jgproject_batch/.tmp/.initCmds.tcl' 'fx2fp.tcl' '-hidden' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fir_fv/FPV/fx2fp/jgproject_batch/.tmp/.postCmds.tcl'
# FPV run script for the fixed-to-float converter (fir_fv, module fx2fp)
# Run from this folder:  cd FPV/fx2fp && jg -fpv fx2fp.tcl &
# Results: results/fx2fp/fx2fp.md
clear -all

# Locate the source files (paths are relative to FPV/fx2fp/, where jg is started)
set DESIGN_PATH ../../designs
set PROP_PATH   ../../properties

# Read the RTL (unchanged) and the checker; the checker attaches itself with bind
# fx2fp.v uses always @(*), which Jasper rejects in -verilog mode, so both files use -sv12
analyze -sv12 ${DESIGN_PATH}/fx2fp.v
analyze -sv12 ${PROP_PATH}/v_fx2fp.sva

# Build the design model: the converter alone is the top
elaborate -top fx2fp

# Clock and reset: none (combinational, no state); fx_32 is a free input
clock -none
reset -none

# Inspect the design, run all properties, print the results
get_design_info
prove -all
report
exit -force
