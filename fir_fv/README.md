# fir_fv: formal verification of the FIR filter (JasperGold FPV)

Module-by-module formal property verification of the merged FIR design, bottom-up.
The RTL is never edited: each checker (`properties/v_<module>.sva`) is attached to its module with `bind`.

## Folder structure

```
fir_fv/
├── designs/                 RTL (copy of FIR_Final, do not edit)
│   ├── fir.v                top
│   ├── controller.v, datapath.v
│   ├── fifo.v, imem.v, cmem.v, alu.v   (inside datapath)
│   ├── fx2fp.v              (inside alu)
│   └── Reference/           design guide, merge log, verification plan
├── properties/              one checker per module: v_<module>.sva (ends with its bind line)
├── FPV/<module>/            <module>.tcl (Jasper script); Jasper project folders are created here
├── results/<module>/        <module>.md (properties, covers, results), screenshots, <module>_sva.log
└── run_<module>.sh          runs one module (GUI or batch)
```

Hierarchy: `fir` → `controller`, `datapath` → `fifo`, `imem`, `cmem`, `alu` → `fx2fp`.

## How to run

Run on cadpc40 (JasperGold 2024.06), from the `fir_fv` folder:

```bash
./run_fifo.sh        # GUI: opens JasperGold with the Property Table
./run_fifo.sh -b     # batch, no GUI: prints the results, full log in results/fifo/fifo_sva.log
```

Same for `run_fx2fp.sh`, `run_alu.sh`, `run_imem.sh`, `run_cmem.sh`.

- GUI and batch use different project folders (`jgproject`, `jgproject_batch`), so a batch run works while the GUI is open.
- Do not start two batch runs of the same module at once: they share `jgproject_batch` and the second one fails and overwrites the log.
- Without the scripts: `cd FPV/<module> && jg -fpv <module>.tcl &` (add `-batch` and `< /dev/null` for batch).
- After editing a `.sva`, re-run in the open GUI with `source <module>.tcl` (each script starts with `clear -all`).

## Status

| Module | Proven | Covered | Notes |
|---|---|---|---|
| fifo | 8 | 7 | free clocks (any clk1 : clk2 ratio) |
| fx2fp | 24 | 4 | all 2³² inputs; D-009 range checked |
| alu | 3 | 8 | needs `-bbox_mul 64`; overflow is reachable without input assumptions |
| imem | 3 | 5 | `a_reset_output` is vacuous (precondition unreachable) |
| cmem | 3 | 6 | no reset: `reset -none -non_resettable_regs 0` |
| datapath, controller, fir | – | – | not started |

Covered counts include Jasper's automatic precondition covers. Details per module in `results/<module>/<module>.md`.
