# ----------------------------------------
# Jasper Version Info
# tool      : Jasper 2024.06
# platform  : Linux 4.18.0-553.198.1.el8_10.x86_64
# version   : 2024.06p002 64 bits
# build date: 2024.09.02 16:28:38 UTC
# ----------------------------------------
# started   : 2026-12-16 03:50:49 EST
# hostname  : cadpc40.(none)
# pid       : 460888
# arguments : '-label' 'session_0' '-console' '//127.0.0.1:36965' '-style' 'windows' '-data' 'AAAAxnicY2RgYLCp////PwMYMD6A0Aw2jAyoAMRnQhUJbEChGRhYYZphSliAmINBlyGNoYChDMjmArILGIoY8hmygDwJIJkO56cyJDOUMMQzGDE4AeU0gOxyoHg8UG8mEINY5UCViUD1BUC1RQx6QBXJDDlgewC2lxdA' '-proj' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fifo_fv/FPV/jgproject_2B/sessionLogs/session_0' '-init' '-hidden' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fifo_fv/FPV/jgproject_2B/.tmp/.initCmds.tcl' 'two_fifo_wrapper.tcl'
# FPV run script for Task 2: two FIFOs compared in TWOFIFOWRAPPER
# Pick the sub-task with the TASK environment variable (default 2A):
#   cd FPV && env TASK=2A jg -fpv -proj jgproject_2A two_fifo_wrapper.tcl &
#   cd FPV && env TASK=2B jg -fpv -proj jgproject_2B two_fifo_wrapper.tcl &
#   cd FPV && env TASK=2C jg -fpv -proj jgproject_2C two_fifo_wrapper.tcl &
#   2A: FIFO1 = FIFO2 = fifo_no_bug                -> asserts proven
#   2B: FIFO1 = fifo_bug, FIFO2 = fifo_no_bug       -> flag asserts cex
#   2C: as 2B + assume_no_idle (over-constraint)   -> asserts falsely proven, cover_idle unreachable
clear -all

# Select the sub-task
if {[info exists env(TASK)]} {
   set TASK $env(TASK)
} else {
   set TASK 2A
}
if {$TASK eq "2A"} {
   set DEFINES {}
} elseif {$TASK eq "2B"} {
   set DEFINES {+define+TASK2B}
} elseif {$TASK eq "2C"} {
   set DEFINES {+define+TASK2B +define+TASK2C}
} else {
   error "TASK must be 2A, 2B or 2C (got $TASK)"
}
puts "=== Running Task $TASK (defines: $DEFINES) ==="

# Locate the source files (path is relative to FPV/, where jg is started)
set DESIGN_PATH ../design

# Read the RTL: both FIFO versions (unique module names) and the wrapper with the SVA
analyze -sv12 {*}$DEFINES \
   ${DESIGN_PATH}/fifo_bug.sv \
   ${DESIGN_PATH}/fifo_no_bug.sv \
   ${DESIGN_PATH}/two_fifo_wrapper.sv

# Build the design model: the wrapper is the top
elaborate -top TWOFIFOWRAPPER

# Clock and active-high reset, shared by both FIFOs
clock clk
reset rst

# Inspect the design, run all properties, print the results
get_design_info
prove -all
report
visualize -violation -property <embedded>::TWOFIFOWRAPPER.assert_same_full -new_window
visualize -violation -property <embedded>::TWOFIFOWRAPPER.assert_same_empty -new_window
