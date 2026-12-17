#!/bin/bash
# CMEM formal run
#   ./run_cmem.sh      open the JasperGold GUI (project: FPV/cmem/jgproject)
#   ./run_cmem.sh -b   batch, no GUI (project: FPV/cmem/jgproject_batch, so it works while the GUI is open);
#                      full output in results/cmem/cmem_sva.log, result lines printed
ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT/FPV/cmem" || exit 1

if [ "$1" = "-b" ]; then
    jg -fpv -batch -proj jgproject_batch cmem.tcl < /dev/null > "$ROOT/results/cmem/cmem_sva.log" 2>&1
    grep -aE "^\[[0-9]+\] " "$ROOT/results/cmem/cmem_sva.log"
else
    jg -fpv cmem.tcl &
fi
