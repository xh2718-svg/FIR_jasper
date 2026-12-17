# Project overview

Formal verification of a 64-tap, 16-bit FIR filter (CSEE E6863). Final report + talk due **Dec 18**.
The report is graded on explaining what FV can and cannot do, compared with simulation.

## Design
y[n] = Σ_{i=0..63} b_i · x[n−i]

| Block | Role |
|---|---|
| FIFO | carries samples from `clk1` to `clk2` |
| IMEM | last 64 samples |
| CMEM | 64 coefficients |
| ALU | 16×16 multiply, 32-bit accumulator |
| fx2fp | fixed point → FP16 |
| Controller | load coefficients, 64 MACs, `valid_out` |

## Method
SVA assert / assume / cover; SAT-based BMC and k-induction. Yosys locally, JasperGold for final results.

## Status (Nov 30 report)
- **Proven:** fx2fp P1–P5, ALU Q1–Q4, IMEM R1–R2, end-to-end latency (67 cycles).
- **Bugs found:** fx2fp drops a bit for |x| in [1024, 2048); accumulator overflow.
- **Open:** IMEM ordering, FIFO crossing, controller and memory properties, end-to-end on a smaller design.

## Merge status (Dec 15, `FIR_Final`)
- **Merged (all modules):** ALU, fx2fp (bug fixed), IMEM (`dout` reset), CMEM (one module, no reset), FIFO, datapath, controller, top (`fx_out`, `state` as debug outputs). Details: `MERGE_LOG.md`.
- **Regression:** full 16,384 samples; fixed point all match; FP16 1 difference (the fx2fp fix vs the old golden file).
- **Planned checks:** ALU, fx2fp, IMEM (`a_tracked` proven locally with helpers), CMEM, FIFO. Details: `VERIFICATION_PLAN.md`.
- **Next:** regenerate the FP16 golden file; controller and top-level checks.
