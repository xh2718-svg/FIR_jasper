#!/bin/bash
# fx2fp formal run
#   ./run_fx2fp.sh      open the JasperGold GUI (project: FPV/fx2fp/jgproject)
#   ./run_fx2fp.sh -b   batch, no GUI (project: FPV/fx2fp/jgproject_batch, so it works while the GUI is open);
#                      full output in results/fx2fp/fx2fp_sva.log, result lines printed
ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT/FPV/fx2fp" || exit 1

if [ "$1" = "-b" ]; then
    jg -fpv -batch -proj jgproject_batch fx2fp.tcl < /dev/null > "$ROOT/results/fx2fp/fx2fp_sva.log" 2>&1
    grep -aE "^\[[0-9]+\] " "$ROOT/results/fx2fp/fx2fp_sva.log"
else
    jg -fpv fx2fp.tcl &
fi
