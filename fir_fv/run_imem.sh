#!/bin/bash
# IMEM formal run
#   ./run_imem.sh      open the JasperGold GUI (project: FPV/imem/jgproject)
#   ./run_imem.sh -b   batch, no GUI (project: FPV/imem/jgproject_batch, so it works while the GUI is open);
#                      full output in results/imem/imem_sva.log, result lines printed
ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT/FPV/imem" || exit 1

if [ "$1" = "-b" ]; then
    jg -fpv -batch -proj jgproject_batch imem.tcl < /dev/null > "$ROOT/results/imem/imem_sva.log" 2>&1
    grep -aE "^\[[0-9]+\] " "$ROOT/results/imem/imem_sva.log"
else
    jg -fpv imem.tcl &
fi
