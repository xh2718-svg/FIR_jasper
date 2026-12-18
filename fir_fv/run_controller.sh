#!/bin/bash
# Controller formal run
#   ./run_controller.sh      open the JasperGold GUI (project: FPV/controller/jgproject)
#   ./run_controller.sh -b   batch, no GUI (project: FPV/controller/jgproject_batch, so it works while the GUI is open);
#                      full output in results/controller/controller_sva.log, result lines printed
ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT/FPV/controller" || exit 1

if [ "$1" = "-b" ]; then
    jg -fpv -batch -proj jgproject_batch controller.tcl < /dev/null > "$ROOT/results/controller/controller_sva.log" 2>&1
    grep -aE "^\[[0-9]+\] " "$ROOT/results/controller/controller_sva.log"
else
    jg -fpv controller.tcl &
fi