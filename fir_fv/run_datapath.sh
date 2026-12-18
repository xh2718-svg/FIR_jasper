#!/bin/bash
# Datapath formal run
#   ./run_datapath.sh      open the JasperGold GUI (project: FPV/datapath/jgproject)
#   ./run_datapath.sh -b   batch, no GUI (project: FPV/datapath/jgproject_batch, so it works while the GUI is open);
#                      full output in results/datapath/datapath_sva.log, result lines printed
ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT/FPV/datapath" || exit 1

if [ "$1" = "-b" ]; then
    jg -fpv -batch -proj jgproject_batch datapath.tcl < /dev/null > "$ROOT/results/datapath/datapath_sva.log" 2>&1
    grep -aE "^\[[0-9]+\] " "$ROOT/results/datapath/datapath_sva.log"
else
    jg -fpv datapath.tcl &
fi