# Verification plan

Assumptions (M), assertions (A), helpers (H) and covers (C) per module, written as plans before any SVA.
All asserts are safety properties of the form AG(...); covers are EF(...).

## ALU (`alu.v`)

### Assumptions
| ID | Assumption | Kind | Used by |
|---|---|---|---|
| M1 | `din1[15:12]` is `0000` or `1111` → [−1.0, 1.0) | environment | A5, H1, H2 |
| M2 | `din2[15:12]` is `0000` or `1111` → [−1.0, 1.0) | environment | A5, H1, H2 |
| M3 | `count == 64` → `clr = 0` (at most 64 accumulations in a row) | interface: prove on the controller later | A5, H1, H2 |
| M4 *(optional)* | `clr = 1` → `din1` and `din2` in range; replaces M1 + M2 | environment, weaker | A5, H1, H2 |

`count` (checker only, 7 bits) = number of products in `dout`: asynchronous reset to 0, 0 on `clr = 0`, +1 on `clr = 1`; same edge as `dout`.

### Assertions
| ID | Property | CTL | Assumptions | Expected | Existing |
|---|---|---|---|---|---|
| A1 | `rstn = 0` → `dout = 0`, `fp_out = 0`, same cycle. **No `disable iff`.** | AG(¬rstn → dout=0 ∧ fp=0) | – | proven; fails on a synchronous reset | new |
| A2 | `clr = 0` → next cycle `dout = 0`, `fp_out = 0` | AG(¬clr → AX(dout=0 ∧ fp=0)) | – | proven (depth 1) | `a_clr` |
| A3 | `fp_out == fx2fp(dout)`. **No `disable iff`.** | AG(fp = fx2fp(dout)) | – | proven (1-step induction) | `a_fp_match` |
| A4 | `clr = 1` → next `dout` = `dout` + `din1`×`din2` (mod 2³²); reference = explicit sign extension `{{16{din1[15]}},din1} * {{16{din2[15]}},din2}` | AG(clr → AX(acc′ = acc + d₁d₂)) | – | proven locally (0.5 s, multipliers merged) | `a_mac` |
| A4-acc *(optional)* | same, multiplier abstracted (`cutpoint`): next `dout` = `dout` + p for any p | same form | – | proven (0.3 s) | new |
| A4a–d | special cases: `din2` = `0000`, `0001` (+1 LSB), `FFFF` (−1 LSB); `din1` = `din2` = `F000` (−1.0 × −1.0 = +2²⁴) | same form | – | proven (about 10 s) | `a_mul_*` |
| A5′ | −2³⁰ ≤ $signed(`dout`) ≤ 2³⁰, no assumptions | AG(−2³⁰ ≤ acc ≤ 2³⁰) | – | **counterexample** | replaces `a_no_ovf` form |
| A5 | −2³⁰ ≤ $signed(`dout`) ≤ 2³⁰ (signed range, no `abs`) | same | M1–M3 or M4+M3 | bounded without H1, H2 | new |
| H1 | \|`dout`\| ≤ `count` × 2²⁴ (about 40-bit arithmetic) | AG(…) | same as A5 | proven | new |
| H2 | `count` ≤ 64 | AG(count ≤ 64) | M3 | proven | new |

A5 ∧ H1 ∧ H2 is inductive; A5 alone is not (invariant strengthening).

### Covers
Overlapping covers are merged: if one cover's witness also satisfies another, only the stronger one is kept.

| ID | Cover (CTL) | Model | Guards against | For | Replaces |
|---|---|---|---|---|---|
| C1 | EF(rstn ∧ clr ∧ din1 = F000 ∧ din2 = F000): largest allowed product, −1.0 × −1.0 | M1–M3 | assumptions blocking accumulation; M1/M2 too tight at the negative end | A5 | old C1, C3a |
| C2 | EF(rstn ∧ clr ∧ din1 = 0FFF ∧ din2 = 0FFF): largest allowed positive inputs | M1–M3 | M1/M2 too tight at the positive end | A5 | old C3b |
| C3 | EF(dout < 0 ∧ fp_out ≠ 0): negative sum, nonzero float | M1–M3 | an accumulator that can't go negative; A3 only checked at 0 | A3, A4, A5 | old C2, C8 |
| C4 | EF(count = 64): 64 accumulations in a row (65-cycle trace; cut the multiplier if slow) | M1–M3 | M3 off by one, 6-bit counter | A5, H2 | – |
| C5 | EF(rstn ∧ ¬clr ∧ dout ≠ 0 ∧ EX(rstn ∧ clr ∧ din1 ≠ 0 ∧ din2 ≠ 0 ∧ EX(dout = p_prev))): clear a nonzero sum, then restart with one product | none | clearing only zeros; clear and restart not working together | A2, A4 | old C5, C7 |
| C6 | EF(dout ≠ 0 ∧ EX ¬rstn): reset while holding a value | none | a reset that never happens mid-run, so A1 is vacuous | A1 | – |

`p_prev` (checker only) = `din1 × din2` registered each cycle. Covers on M1–M3 must run with the same assumptions as A5.

### A4 notes (scratch experiments, 2026-12-06)
- Fast because Yosys merges the design's and the reference's multipliers, so SAT only checks the addition.
- A sign-magnitude reference (Charlie's original style) does not merge: **timeout** (120 s). That is why D-007 made A4 provable locally.
- The inline zero-extension bug is caught as a counterexample in 0.7 s.
- A4 trusts Verilog's built-in `*`; it proves the ALU uses it correctly (signed, 32-bit, fed back, one cycle).

### Runs for the report
| Run | Assumptions | Helpers | A5 expected |
|---|---|---|---|
| 1 | none | – | counterexample |
| 2 | M1, M2, M3 | none | bounded (not inductive) |
| 3 | M1, M2, M3 | H1, H2 | proven |
| 4 | M4, M3 | H1, H2 | proven; weaker assumption, stronger result |
| 5 *(optional)* | A1 on Charlie's original ALU | – | counterexample (synchronous reset) |

## fx2fp (`fx2fp.v`)
Combinational (no state, no reset): every assert is AG(p) with p an input→output relation, every cover is EF(q); all are decided at depth 1, one SAT question each. The checker's clock is only a sampling clock. `mag` = |`fx_32`| (checker's own copy); `e` = `fp_16[14:10]`, `m` = `fp_16[9:0]`.
Names follow `Formal/sva/v_fx2fp.sva`.

### Assumptions
None: fx2fp must be correct for all 2³² inputs. *(Skipped: in the ALU, A5 gives \|dout\| ≤ 2³⁰ → e ≤ 21; adds little.)*

### Assertions
| ID | Property | Old code | FIR_Final | Change vs `v_fx2fp.sva` |
|---|---|---|---|---|
| a_sign | `fp_16[15] == fx_32[31]` | proven | proven | – |
| a_no_inf_nan | `e != 31` | proven | proven | – |
| a_zero | `fx_32 == 0` → `fp_16 == 0` (implied by a_subnormal; kept for readability) | proven | proven | – |
| a_subnormal | `mag < 1024` → `fp_16 == {sign, 0, mag[9:0]}` (exact) | proven | proven | – |
| a_normal_exp | `mag >= 1024` → `1 <= e <= 22` | proven (from 2048) | proven | antecedent 2048 → **1024**, lower bound 2 → **1** |
| a_normal_man | `mag >= 1024` → `(mag >> (e-1)) == {1, m}` (10 bits below the leading 1, truncated) | proven (from 2048) | proven | antecedent 2048 → **1024** |
| a_ieee_1024 | `1024 <= mag < 2048` → `fp_16 == {sign, 1, mag[9:0]}`; D-009 regression (implied by the two above) | **FAIL** | proven | comment "expected to FAIL" → passes |
| a_nonzero | `fx_32 != 0` → `fp_16[14:0] != 0` | **FAIL** | proven | comment "expected to FAIL" → passes |

a_sign ∧ a_subnormal ∧ a_normal_exp ∧ a_normal_man fix every output bit for every input: a **complete spec** (any design passing them equals ours).

### Covers
| ID | Cover (CTL) | Shows | Existing |
|---|---|---|---|
| c_subnormal | EF(e = 0 ∧ m ≠ 0) | subnormal path used | `c_subnormal` |
| c_exp1 | EF(e = 1) | IEEE range 1024–2047 reached; **unreachable on the old code** (exponents were ≥ 2), so this cover alone exposes the D-009 bug | new |
| c_max_exp | EF(e = 22) | only witness is `0x80000000` (= −128; `-x` wraps to 2³¹, read unsigned: correct). Unreachable inside the ALU (A5) | `c_max_exp` |
| c_neg_normal | EF(sign ∧ e ≠ 0) | negative normal path used | new |

Expected: all asserts proven, all covers covered, depth 1, under 1 s each.

## IMEM (`imem.v`)
Sequential, 64 slots. Shift order is checked by **symbolic tracking**: a free input `track` picks one arbitrary sample; the checker keeps its value `tdata` and slot `tpos` (shifts since it entered; 64 = shifted out). Proven for an arbitrary sample = proven for every sample. Names follow `Formal/sva/v_imem.sva`.

### Assumptions
None: IMEM must work for any `update`, `iaddr`, `din`. `track` is a free input, not an assumption. (No `update` during a sum is a controller property, proven there.)

### Assertions
| ID | Property | CTL | Expected | Existing |
|---|---|---|---|---|
| a_reset | `rstn = 0` → `dout = 0`, same cycle. **No `disable iff`** | AG(¬rstn → dout=0) | proven; fails on Charlie's (D-012) | new |
| a_update_out | `update` → next `dout` = this `din` | AG(update ∧ din=v → AX(dout=v)) | proven | `a_update_out` |
| a_reset_zero | no update since reset ∧ ¬`update` → next `dout = 0` | AG(¬seen ∧ ¬update → AX(dout=0)) | proven | `a_reset_zero` |
| a_tracked | tracking ∧ ¬`update` ∧ `tpos` < 64 ∧ `iaddr` = `tpos` → next `dout` = `tdata` | AG(… → AX(dout=tdata)) | timeout alone; **proven with H1, H2** | `a_tracked` |
| H1 | tracking ∧ `tpos` < 64 → `IMEM[tpos]` = `tdata` (white-box: reads the array) | AG(…) | proven | new |
| H2 | `tpos` ≤ 64 | AG(tpos ≤ 64) | proven | new |

a_tracked alone is not inductive: from an unreachable state with `IMEM[tpos]` ≠ `tdata`, any number of idle cycles keeps it wrong, so no k closes. H1 states that invariant; H1 alone still fails (`tpos` = 127 wraps to 0), so H2 is needed. a_tracked ∧ H1 ∧ H2 is 1-inductive.

### Covers
| ID | Cover (CTL) | Shows | Existing |
|---|---|---|---|
| c_oldest | EF(tracking ∧ tpos = 63 ∧ ¬update ∧ iaddr = 63) | a sample reaches the last slot and is read there (a_tracked not vacuous at the deepest slot) | `c_oldest` (65 cycles) |
| c_shifted_out | EF(tracking ∧ tpos = 64) | a sample leaves after 64 shifts | `c_shifted_out` (66 cycles) |
| c_reset_mid | EF(dout ≠ 0 ∧ EX ¬rstn) | reset while holding data (a_reset not vacuous) | new |

### Runs for the report (local Yosys, 2026-12-15)
| Run | Asserts | a_tracked |
|---|---|---|
| 1 | a_tracked | induction never closes (timeout; teammates' local run: 600 s) |
| 2 | + H1 | induction counterexample: `tpos` 127 → 0 |
| 3 | + H1, H2 | **proven**, induction length 1, about 1 s |

## CMEM (`cmem.v`)
Sequential, single-port SRAM behavior, **no reset**: the array and `dout` start with any value, so every proof covers every initial content. Checked like IMEM by **symbolic tracking**: a free input `track` picks one write; the checker keeps its address `taddr` and value `tdata` (updated by later writes to `taddr`). The checker's own registers need a reset input (checker only; CMEM has none). No existing checker; names are new.

### Assumptions
None for CMEM alone. *(At the top level: `cen = 0`, while `cen` is a top-level input; see MERGE_LOG open item.)*

### Assertions
| ID | Property | CTL | Expected |
|---|---|---|---|
| a_write | ¬`cen` ∧ ¬`wen` → next `dout` = this `din` (write-through) | AG(¬cen ∧ ¬wen ∧ din=v → AX(dout=v)) | proven |
| a_hold | `cen` → next `dout` = this `dout` | AG(cen ∧ dout=v → AX(dout=v)) | proven |
| a_tracked | tracking ∧ ¬`cen` ∧ `wen` ∧ `caddr` = `taddr` → next `dout` = `tdata` | AG(… → AX(dout=tdata)) | not inductive alone; proven with H1 |
| H1 | tracking → `CMEM[taddr]` = `tdata` (white-box) | AG(…) | proven |

a_tracked also catches a write to the wrong slot, a read that changes memory, and a write while `cen = 1` (each makes `CMEM[taddr]` differ from `tdata`). Same strengthening as IMEM H1; no `tpos`, so no H2.

### Covers
| ID | Cover (CTL) | Shows |
|---|---|---|
| c_read_back | EF(tracking ∧ ¬cen ∧ wen ∧ caddr = taddr) | a tracked write is read back (a_tracked not vacuous) |
| c_overwrite | EF(tracking ∧ ¬cen ∧ ¬wen ∧ caddr = taddr) | a second write to `taddr` updates `tdata` |
| c_hold | EF(¬cen ∧ ¬wen ∧ EX cen) | `cen = 1` right after a write (a_hold sees a known value) |

At the top level (later): after S0, `CMEM[k]` = b_k for all k, and no write outside S0.

## FIFO (`fifo.v`)
Two clocks. Checked against a **count model**: checker counters `W` (accepted writes: `clk1` edge with `wen` ∧ `empty`) and `R` (accepted reads: `clk2` edge with `ren` ∧ ¬`empty`), 2 bits each, wrap mod 4, reset to 0. A 1-entry FIFO is correct iff `W − R` is always 0 or 1 and `empty` ⇔ `W = R`. Same model as the early Yosys `Formal/early_yosys/props/fv_fifo.sv` (`wcnt`, `rcnt`); names here are new.

### Setup (Jasper Tcl, not SVA)
- `clk1` and `clk2` with a **fixed ratio and fixed phase** (D-016); `clk1` rising edges never on a `clk2` rising edge.
- Use a **small ratio** (e.g. 1:4): FIFO correctness does not depend on it. (Stronger: free clocks, every interleaving, as `fv_fifo.sv` does with `clk2fflogic`.) Timing properties (`a_no_drop`) need the real ratio and belong to the top level.

### Assumptions
None: `wen`, `ren`, `din` are free. (Write-while-full is allowed here; the FIFO must ignore it.)

### Assertions
| ID | Property | Clock | CTL | Expected |
|---|---|---|---|---|
| a_reset | `rstn = 0` → `empty = 1` ∧ `dout = 0`, same time. **No `disable iff`** | – | AG(¬rstn → empty ∧ dout=0) | proven |
| a_write | `wen` ∧ `empty` → next `clk1` edge: `dout` = this `din` | `clk1` | AG(wen ∧ empty ∧ din=v → AX(dout=v)) | proven |
| a_hold | ¬(`wen` ∧ `empty`) → `dout` unchanged (a write while full can't overwrite a waiting sample) | `clk1` | AG(¬(wen ∧ empty) ∧ dout=v → AX(dout=v)) | proven |
| a_count | `W − R` ∈ {0, 1} (mod 4) ∧ (`empty` ⇔ `W = R`) | both | AG(…) | not inductive alone; proven with H1 |
| H1 | `wptr` = `W[0]` ∧ `rptr` = `R[0]` | both | AG(…) | proven |

a_count rules out a read from empty (R passes W), a lost or doubled sample (W − R = 2), and a wrong `empty`. With a_write and a_hold: every accepted sample is delivered exactly once, unchanged, in order.

### Covers
| ID | Cover (CTL) | Shows |
|---|---|---|
| c_pass2 | EF(R = 2) | two samples pass through (both pointers wrap) |
| c_write_full | EF(wen ∧ ¬empty at a `clk1` edge) | a write while full happens (a_hold's ignored-write case not vacuous). **Should be unreachable at the top level** (= `a_no_drop`) |
| c_read_empty | EF(ren ∧ empty at a `clk2` edge) | a read on empty happens (read guard exercised) |
| c_reset_full | EF(¬empty ∧ EX ¬rstn) | reset while a sample waits (a_reset not vacuous) |

At the top level (later): `a_no_drop`: `valid_in` at a `clk1` edge → `empty` (real ratio, or `clk1` modeled as a pulse at least 67 `clk2` cycles apart). FPV cannot check metastability (D-016).
