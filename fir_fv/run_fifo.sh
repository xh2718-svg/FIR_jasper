#!/bin/bash
# FIFO formal run
#   ./run_fifo.sh      open the JasperGold GUI (project: FPV/fifo/jgproject)
#   ./run_fifo.sh -b   batch, no GUI (project: FPV/fifo/jgproject_batch, so it works while the GUI is open);
#                      full output in results/fifo/fifo_sva.log, result lines printed
ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT/FPV/fifo" || exit 1

if [ "$1" = "-b" ]; then
    jg -fpv -batch -proj jgproject_batch fifo.tcl < /dev/null > "$ROOT/results/fifo/fifo_sva.log" 2>&1
    grep -aE "^\[[0-9]+\] " "$ROOT/results/fifo/fifo_sva.log"
else
    jg -fpv fifo.tcl &
fi
