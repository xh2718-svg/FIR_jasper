#!/bin/bash
# ALU formal run
#   ./run_alu.sh      open the JasperGold GUI (project: FPV/alu/jgproject)
#   ./run_alu.sh -b   batch, no GUI (project: FPV/alu/jgproject_batch, so it works while the GUI is open);
#                      full output in results/alu/alu_sva.log, result lines printed
ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT/FPV/alu" || exit 1

if [ "$1" = "-b" ]; then
    jg -fpv -batch -proj jgproject_batch alu.tcl < /dev/null > "$ROOT/results/alu/alu_sva.log" 2>&1
    grep -aE "^\[[0-9]+\] " "$ROOT/results/alu/alu_sva.log"
else
    jg -fpv alu.tcl &
fi
