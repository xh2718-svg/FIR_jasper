# ----------------------------------------
# Jasper Version Info
# tool      : Jasper 2024.06
# platform  : Linux 4.18.0-553.198.1.el8_10.x86_64
# version   : 2024.06p002 64 bits
# build date: 2024.09.02 16:28:38 UTC
# ----------------------------------------
# started   : 2026-12-16 03:12:56 EST
# hostname  : cadpc40.(none)
# pid       : 448761
# arguments : '-label' 'session_0' '-console' '//127.0.0.1:40847' '-style' 'windows' '-data' 'AAAAhHicY2RgYLCp////PwMYMD6A0Aw2jAyoAMRnQhUJbEChGRhYYZphSkAaOBh0GdIYChjKgGwBICsTiPMZ9BhKGJIZcsCqACPJC2g=' '-proj' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fifo_fv/FPV/jgproject/sessionLogs/session_0' '-init' '-hidden' '/homes/user/stud/fall24/jm5912/Desktop/6863_final_project/fifo_fv/FPV/jgproject/.tmp/.initCmds.tcl' 'fifo.tcl'
# FPV run script for the 4-deep ring FIFO (FIFO homework, Task 1)
# Run from this folder:  cd FPV && jg -fpv fifo.tcl
# Structure follows Jasper's FPV_verilog_sva_example.tcl (jasper_tutorial/FPV)
clear -all

# Locate the source files (path is relative to FPV/, where jg is started)
set DESIGN_PATH ../design

# Read the RTL. -sv12 (not -verilog) because the cover/assume
# properties are written inside fifo.sv itself (no bind, no .sva file)
analyze -sv12 ${DESIGN_PATH}/fifo.sv

# Build the design model. fifo is the only module, so it is the top
elaborate -top fifo

# Define the clock and reset. rst is ACTIVE-HIGH in fifo.sv,
# so it is "rst", not "~rst" as in the tutorial's "~rstN"
clock clk
reset rst

# Inspect the design, run all properties, print the results
get_design_info
prove -all
report
visualize -property <embedded>::fifo.cover_entry_5 -new_window
visualize -property <embedded>::fifo.cover_entry_6 -new_window
