# FIR_jasper: formal verification with JasperGold (CSEE E6863)

Two parts:

| Folder | What |
|---|---|
| `fifo_fv/` | Homework "Learning Basic FV Methodology": FIFO with SVA (Task 1) and two-FIFO equivalence (Task 2) |
| `fir_fv/` | Project: module-by-module FPV of the FIR filter (fifo, fx2fp, alu, imem, cmem, …) |

Everything runs on cadpc40 with JasperGold 2024.06. Jasper project folders (`jgproject*`) are created by the runs and are not needed in the repo.

## fifo_fv (homework)

```
fifo_fv/
├── design/      fifo.sv (RTL + Task 1 SVA), fifo_orig.sv, fifo_bug.sv, fifo_no_bug.sv, two_fifo_wrapper.sv
├── FPV/         fifo.tcl (Task 1), two_fifo_wrapper.tcl (Task 2A/2B/2C)
├── task01.md, task02.md   answers with screenshots (*.png)
└── README.md    details
```

Run from `fifo_fv/FPV`:

| Task | Command |
|---|---|
| 1 | `jg -fpv fifo.tcl &` |
| 2A | `env TASK=2A jg -fpv -proj jgproject_2A two_fifo_wrapper.tcl &` |
| 2B | `env TASK=2B jg -fpv -proj jgproject_2B two_fifo_wrapper.tcl &` |
| 2C | `env TASK=2C jg -fpv -proj jgproject_2C two_fifo_wrapper.tcl &` |

## fir_fv (project)

```
fir_fv/
├── designs/            RTL (fir.v top; controller, datapath, fifo, imem, cmem, alu, fx2fp) + Reference/ docs
├── properties/         v_<module>.sva: one checker per module, attached with bind (RTL is not edited)
├── FPV/<module>/       <module>.tcl
├── results/<module>/   <module>.md (properties, covers, results), screenshots, <module>_sva.log
└── run_<module>.sh
```

Run from `fir_fv`:

```bash
./run_alu.sh        # GUI
./run_alu.sh -b     # batch: prints results, log in results/alu/alu_sva.log
```

Available: `run_fifo.sh`, `run_fx2fp.sh`, `run_alu.sh`, `run_imem.sh`, `run_cmem.sh`. See `fir_fv/README.md` for details and status.
