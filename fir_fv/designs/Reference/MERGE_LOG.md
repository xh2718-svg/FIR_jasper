# FIR merge log

Merges `../FIR_Charlie` and `../FIR_Han` into this folder. Both are **read-only**.
Existing checks in `Project/Formal/` target Charlie's RTL; each decision lists the smallest edit those checks need.

**Workflow per module:** understand → merge (log a decision here) → assert / assume / cover.

## Status

| Module | Status | Port / timing change | Edit to existing checks |
|---|---|---|---|
| alu | merged: `alu.v` (matches Charlie's on 200k random cycles) | none | point the RTL path to `FIR_Final/alu.v` |
| fx2fp | merged: `fx2fp.v` (D-009, D-010) | none (outputs change only for \|x\| in [1024, 2048)) | P6, P7 now pass; point the RTL path to `FIR_Final/fx2fp.v` |
| fifo | merged: `fifo.v` (D-016..D-018; Charlie's logic, `begin/end` only; matches Charlie's on 2M random clk2 cycles) | none | early Yosys `fv_fifo.sv` applies unchanged; point the RTL path to `FIR_Final/fifo.v` |
| imem | merged: `imem.v` (D-011, D-012; matches Charlie's on 200k random cycles except during reset) | none (`dout` is 0 during reset) | none; point the RTL path to `FIR_Final/imem.v` |
| cmem | merged: `cmem.v` (D-013..D-015; matches Charlie's `cmem` + `RF1SHD` on 200k random cycles) | none (same module name and ports) | no CMEM checker yet; drop `RF1SHD.v` from file lists |
| controller | merged: `controller.v` (D-020; proven equal to Charlie's: all outputs, every cycle) | none | early Yosys checks (`fv_controller.sv`) apply unchanged |
| datapath | merged: `datapath.v` (D-019; comments only) | none | none |
| fir (top) | merged: `fir.v` (D-021..D-023); all of FIR_Final runs the full regression (fixed point 16,384/16,384; FP16 1 diff, D-009) | **ports added**: `fx_out`, `state` (debug outputs); none removed | none (named connections; `dut.fx_out` still works) |

## Rules
1. Header comment per module: function, ports, timing, what we verify.
2. Asynchronous active-low reset everywhere (D-001), except the CMEM array (SRAM, D-015).
3. No latches; every FSM has a `default` branch.
4. No unused signals.
5. Parameters where they shrink proofs (e.g. number of taps).
6. Clock-domain crossings are marked in the code.

## Differences

| | Charlie | Han |
|---|---|---|
| Clocks | `clk1` FIFO, `clk2` core | one clock (`clk1` unused) |
| Input | 1-entry FIFO, no synchronizer | 2-flop sync of `valid_in` |
| Coefficients | loaded once in S0, SRAM | `caddr`/`cload` any time, flops |
| Multiply | sign-magnitude | signed `*` |
| Accumulator | 32 bits | 37 bits |
| Output | FP16 + 32-bit fixed | 16-bit fixed |
| FSM | 5 states | 3 states |

**Known issues**
- Han: latches on `dout`/`op`; no FSM `default`; a sample during MAC corrupts the result.
- Charlie: FIFO crosses clocks without a synchronizer (OK under the lab's fixed-phase clocks, D-016); accumulator overflow; `imem.dout` not reset (fixed: D-012).

## Decisions

```
### D-XXX <module>: <title>
- Decision / why:
- Port / timing change:
- Edit to existing checks:
```

### ALU (2026-12-06)
Ports, port names and timing are the same as Charlie's `alu`, so `v_alu.sva`, `bindings.sva` and `fv_tops.sv` need no edits.

| ID | Decision | From | Why |
|---|---|---|---|
| D-001 | Asynchronous active-low reset (`posedge clk2 or negedge rstn`) | Charlie's style | matches the other modules; resets both clock domains at once |
| D-002 | Float output `fp_out = fx2fp(dout)`, registered together with `dout` | Charlie | used by MATLAB and the testbench; Han's output loses precision |
| D-003 | 32-bit Q8.24 accumulator (Q4.12 × Q4.12), wraps on overflow | Charlie | data stays within ±1, so \|y\| ≤ 64 < 128; matches `fx2fp` and MATLAB |
| D-004 | 1-bit `clr` (active low) from the controller; `op` dropped | Charlie | 2 behaviors instead of 4; avoids Han's `op` latch bug |
| D-005 | `din1` = IMEM sample, `din2` = CMEM coefficient, both registered one cycle | Charlie | both operands have the same delay; no address offset tricks |
| D-006 | Accumulator inside the ALU; no `acc_in`/`acc_out` | Charlie | the ALU can be proven on its own |
| D-007 | `wire signed [31:0] prod = $signed(din1) * $signed(din2)` | Han | simpler; proven equal to sign-magnitude (Q4). Keep `prod` a separate signed wire: inline, it zero-extends |
| D-008 | Han's fixed-point output `dout_alu` dropped | Charlie | replaced by `fp_out` |

### fx2fp (2026-12-06)
Charlie's module (Han has no float conversion), with one fix. Module name and ports unchanged.

| ID | Decision | Why |
|---|---|---|
| D-009 | `normal = (msb >= 5'd10)` (was `5'd11`) | \|x\| in [1024, 2048) lost its leading 1 (e.g. 1024 → 0, 1500 → 476). Now IEEE: exponent 1. Proven for all 2³² inputs; identical to the old version elsewhere |
| D-010 | Keep truncation (no rounding) | matches MATLAB; error under one step, toward zero |

Open: MATLAB `fx2fp.m` / `fp_output.txt` still have the old behavior (1 of 16,384 samples differs). Lint warning (unused `fx_32_shifted[31:10]`) left as is.

### IMEM (2026-12-15)
Charlie's module (Han's `delay_line` is inline in FIR.v). Module name, ports and timing unchanged, so `v_imem.sva` needs no edits.

| ID | Decision | Why |
|---|---|---|
| D-011 | Keep Charlie's IMEM: own module, registered read, shift on the controller's `update`, `dout <= din` bypass on update | same delay as CMEM (D-005); Han's shift on `start` in any state corrupts a sum in progress; Han's combinational read needs the `+1` CMEM offset; bypass keeps `a_update_out` |
| D-012 | Reset `dout` to 0 (`dout <= 16'd0` in the reset branch) | was the only flop without reset (Yosys: `$dffe` with `rstn` as enable); one reset state for formal; rule 2 |

Not merged from Han: sync reset, combinational read, unused `alu_in`. His 2-flop synchronizer on `valid_in`: see D-016 (not merged).
Closed: no depth parameter; H1, H2 make `a_tracked` provable (VERIFICATION_PLAN.md).

### CMEM (2026-12-15)
Charlie's `cmem` + `RF1SHD`, folded into one module. Module name and ports unchanged (`datapath` needs no edit).

| ID | Decision | Why |
|---|---|---|
| D-013 | Keep Charlie's CMEM: single-port SRAM behavior, loaded by the controller in S0, same address as IMEM, write-through | coefficients can't change during a sum (Han's `cload` any time can); no `+1` address offset (D-005) |
| D-014 | `RF1SHD` folded into `cmem`; array named `CMEM` (like `IMEM`); `cmem` port names | one module, one file; `RF1SHD.v` no longer needed |
| D-015 | No reset on the array or `dout` (exception to rule 2) | SRAMs have no reset; S0 writes all 64 slots before the first read. Formal: CMEM checks start after loading |

Not merged from Han: flops with sync reset, `caddr`/`cload` load ports, separate read address.
`cen` stays a top-level input (D-022).

### FIFO (2026-12-15)
Charlie's one-entry dual-clock FIFO (Han has no FIFO; `clk1` unused). Logic unchanged; `begin/end` added, header states the assumptions.

| ID | Decision | Why |
|---|---|---|
| D-016 | No synchronizers; rely on fixed ratio and fixed phase between `clk1` and `clk2` | allowed by the lab spec (LA8). Adding 2-flop syncs to a 1-entry FIFO drops samples (write side sees the read 2 `clk1` edges late); doing it right needs a 3–4 entry Gray-pointer FIFO and changes latency |
| D-017 | `valid_in` is level-sampled on every `clk1` edge (k edges high = k samples) | standard valid meaning; supports streaming at 10 kS/s. Han's edge detector would drop streamed samples |
| D-018 | Keep 1 entry, no overflow flag; a write while full is ignored | can't happen: `clk1` period (100 `clk2` cycles) > one sum (~67). To prove at the top level (`a_no_drop`, real clock ratio) |

Not merged from Han: `SYN` + edge detector on `valid_in`, `din` read straight from the port.
Report note: FPV treats flops as ideal, so it cannot find metastability; D-016 is an assumption, not a proof.

### Datapath and controller (2026-12-15)
Charlie's; nothing in them depends on the merged modules' internals. Full regression (16,384 samples, `ALD Project/sim/tb_fir.v`) with all FIR_Final modules: fixed point 16,384/16,384 match; FP16 1 mismatch (#2185), the fx2fp fix (D-009) vs the old `fp_output.txt`.

| ID | Decision | Why |
|---|---|---|
| D-019 | Datapath: comments only (header, port polarity, the two `wen`s) | wiring only; datapath `wen` is the CMEM write enable (active low), the FIFO's `wen` is `valid_in` (active high) |
| D-020 | Controller: S1 and S3 share one branch (`VALID_OUT = (state == S3)`); header and port comments | removes duplicated start-a-sample code. Proven equal to Charlie's with Yosys (all outputs incl. state and counters, 1-induction) |

Kept as is (deferred to the top level): two equal counters in S2; result valid for one cycle in S3; S4 / latency.

### Top level (2026-12-15)
Charlie's `fir.v`; datapath and controller instances unchanged. Han's top-level ports (`caddr`, `cload`, fixed-point `dout`, unused `clk1`) follow from choices already rejected (D-008, D-013, D-016).

| ID | Decision | Why |
|---|---|---|
| D-021 | No reset synchronizer; `rstn` is released synchronously to `clk2` (interface assumption) | the testbench does this; a synchronizer delays S0 by 2 cycles and breaks the coefficient timing |
| D-022 | Keep `cen` and the S0 coefficient stream as they are; documented as interface assumptions (`cen = 0`; `cin` = b_k in the k-th `clk2` cycle after reset) | matches the testbench; top-level formal assumes them |
| D-023 | `fx_out` and `state` become debug output ports (were unused internal wires) | removes the lint warnings; top-level checks can read the fixed-point result and state directly |

Data check: all coefficients (max \|b\| = 0.94) and inputs (max \|x\| = 0.9998) are in [−1, 1), so ALU assumptions M1, M2 hold for the real data. The status report's Q5 bound (Σ\|b\| ≤ 16) is wrong (Σ\|b\| = 34.3); A5's bound (64) covers it.
Open: golden `fp_output.txt` still has the old fx2fp behavior (proposed: `FIR_Final/sim/` with a regenerated copy).

