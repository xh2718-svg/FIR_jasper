# FIR_Final design guide

How each module works, what it assumes, and what to check.
Decisions and history: `MERGE_LOG.md`. Detailed check plans: `VERIFICATION_PLAN.md`.

## Overview
64-tap FIR: y[n] = Σ b_k · x[n−k], k = 0..63.

```
din (clk1) ─► fifo ─► imem ─► din1 ┐
cin ───────────────► cmem ─► din2 ─┴─► alu (MAC, Q8.24) ─► fx2fp ─► dout (FP16)
controller: REN (fifo), UPDATE (imem), WEN + address (cmem), address (imem), CLEAR (alu), valid_out
```

| Format | Where |
|---|---|
| Q4.12 (16-bit signed, value = int / 2^12) | `din`, `cin`, ALU inputs |
| Q8.24 (32-bit signed) | accumulator `fx_out` |
| FP16 (1 sign, 5 exponent, 10 mantissa, bias 15) | `dout` |

**One sample, in `clk2` cycles:**
1. **Start edge** (S1 or S3 with `EMPTY = 0`): the FIFO pops and IMEM shifts in the sample.
2. **S2, k = 0..63**: address k goes to IMEM and CMEM. At k = 0 the ALU stays cleared (read latency); from k = 1 it adds x[n−(k−1)] · b_(k−1).
3. **S4**: adds the last product, x[n−63] · b₆₃.
4. **S3**: `valid_out = 1` for one cycle; the result is on `dout` and `fx_out`.

## Assumptions (read this first)
An assumption removes behaviors from what the tool explores. A wrong or too-strong one **hides bugs silently**: the proof still says "proven". So every assumption needs:
1. **a reason** (why the real environment behaves this way),
2. **a guarantor** (the neighbor that guarantees it; prove it there: assume-guarantee),
3. **a cover** that still passes under it (otherwise the assumption may have blocked the behavior you meant to check).

Prefer the weakest assumption that works. Never assume on a DUT output: that constrains the design, not the environment.

### Global (environment) assumptions
| ID | Assumption | How to model | If violated | Sanity cover |
|---|---|---|---|---|
| G1 | `clk1` (10 kHz) and `clk2` (1 MHz): fixed ratio and fixed phase; `clk1` never rises on a `clk2` rising edge | Jasper clock setup (Tcl), not an SVA assume | FIFO crossing can go metastable (no synchronizers, D-016). **FPV can't check this**: state it as a limitation | – |
| G2 | `rstn` asserts asynchronously, is released in step with `clk2` | reset setup (Tcl) | S0 may start a cycle off; coefficients load one slot off (D-021) | – |
| G3 | `cen = 0` | assume, top level | CMEM never loads or reads; outputs are garbage | `valid_out` reachable |
| G4 | `cin` = b_k in the k-th `clk2` cycle after reset release (S0) | assume `cin` = coef[`cmem_counter`] during S0, with coef a free but **constant** array; or leave `cin` free if only control/timing is checked | wrong coefficients, no error flag | S0 → S1 reached |
| G5 | `valid_in` is sampled on every `clk1` edge (k edges high = k samples) | nothing: a free input | – (it's the definition, D-017) | – |
| G6 | `din`, `cin` in [−1, 1): bits [15:12] all 0 or all 1 | assume, only for "no overflow" | accumulator can overflow (counterexample without it). Real data satisfies it (max \|b\| = 0.94, max \|x\| = 0.9998) | inputs `0xF000` and `0x0FFF` reachable |

### Module assumptions and who guarantees them
When a module is proven alone, its inputs are free unless listed here. Each row is assumed on one side and **must be proven** on the other.

| Used by | Assumption | Guaranteed by (prove there) |
|---|---|---|
| alu (no overflow) | at most 64 accumulations between clears | controller: CLEAR = 1 in exactly 64 cycles per sample |
| alu (no overflow) | inputs in [−1, 1) | G6 (IMEM, CMEM only pass values through) |
| imem | no shift during a sum | controller: UPDATE only at a start edge, never in S2/S4 |
| cmem | written before read; no write after loading | controller: WEN = 0 only in S0, 64 writes; plus G3, G4 |
| fifo | never written while full | top level: `clk1` period (100 cycles) > one sample (~67), `a_no_drop` with the real ratio |

### Not assumptions (don't write them as `assume`)
- **Free inputs that pick what to track** (`track` in the IMEM, CMEM checkers): the tool tries every choice, so the proof covers every sample/address.
- **CMEM's unknown start contents**: no reset is intended (D-015). Leave them free; check contents only after a write.
- **Controller's `EMPTY`** when proving the controller alone: free, so every arrival pattern is covered.
- **Checker helpers** (H-properties): asserted and proven, then used to make induction close. They add no trust.

---

## alu (`alu.v`)
**How it works.** One register `dout` (Q8.24) with an asynchronous reset.
- Each `clk2` edge: `clr = 0` → `dout ← 0`; `clr = 1` → `dout ← dout + din1 × din2` (signed, wraps mod 2³²).
- `fp_out ← fx2fp(next dout)` on the same edge, so `fp_out` always equals `fx2fp(dout)`.
- `prod` is a separate signed wire. Written inline in `dout + …`, the operands would be zero-extended.

**Assumptions.** None for the functional properties. "No overflow" needs inputs in [−1, 1) and at most 64 accumulations in a row (table above).

**Properties (ideas).** reset clears; `clr = 0` clears next cycle; `fp_out == fx2fp(dout)`; MAC step (`dout + din1·din2`); no overflow under the assumptions.
*Hints:* compare MAC against the same signed `*` (a sign-magnitude reference times out); no overflow needs a checker counter and helpers.

**Covers (ideas).** largest products; negative sum; 64 accumulations in a row; clear then restart; reset mid-sum.

## fx2fp (`fx2fp.v`)
**How it works.** Combinational.
1. `sign` = bit 31; `mag` = \|x\|.
2. A priority encoder finds the leading 1, `msb`.
3. `msb ≥ 10` → normal: exponent = `msb` − 9, mantissa = the 10 bits below the leading 1 (truncated).
4. Otherwise → subnormal: exponent 0, mantissa = `mag[9:0]` (exact).

In Q8.24, 1024 = 2⁻¹⁴, the smallest normal FP16 value. The D-009 fix makes 1024–2047 encode with exponent 1, as IEEE requires.

**Assumptions.** None: it must be correct for all 2³² inputs. Every check is decided at depth 1.

**Properties (ideas).** sign copied; no Inf/NaN; zero → +0; subnormal exact; normal exponent and mantissa; 1024–2047 → exponent 1; nonzero never ±0.

**Covers (ideas).** subnormal; exponent 1 (unreachable before the fix); exponent 22 (only 0x80000000); negative normal.

## imem (`imem.v`)
**How it works.** A 64 × 16 shift register built from flops. `IMEM[0]` is the newest sample; `IMEM[k]` = x[n−k].
- `update = 1`: shift in `din` and set `dout ← din`.
- Otherwise: `dout ← IMEM[iaddr]`. The read is registered: data arrives one cycle after the address.
- Asynchronous reset clears the array and `dout`.

**Assumptions.** None alone. In the system, there's no `update` during a sum (the controller guarantees this).

**Properties (ideas).** reset clears `dout`; `update` → `din` on `dout`; zeros before any sample; shift order for every slot.
*Hint:* shift order with symbolic tracking needs helpers (tracked slot holds the tracked value; slot counter ≤ 64), otherwise induction doesn't close.

**Covers (ideas).** a sample read at slot 63; a sample shifted out; reset while holding data.

## cmem (`cmem.v`)
**How it works.** Behaves like a single-port SRAM (RF1SHD folded in). There is **no reset**.

| `cen` | `wen` | At the edge |
|---|---|---|
| 1 | – | nothing; `dout` holds |
| 0 | 0 | `CMEM[caddr] ← din`, `dout ← din` (write-through) |
| 0 | 1 | `dout ← CMEM[caddr]` (registered read) |

**Assumptions.** None alone. The memory starts with arbitrary contents, so checks about contents must start after a write. In the system: `cen = 0`, and S0 writes all 64 slots before the first read.

**Properties (ideas).** write-through; hold when `cen = 1`; read returns the last value written to that address.
*Hint:* the read-back check needs a helper (tracked slot holds the tracked value); contents only after a write.

**Covers (ideas).** write then read back; overwrite; `cen = 1` after a write.

## fifo (`fifo.v`)
**How it works.** One entry.
- **Write side (`clk1`):** if `wen` and `empty`, then `dout ← din` and `wptr` flips. A write while full is ignored.
- **Read side (`clk2`):** if `ren` and not `empty`, `rptr` flips. The data is already on `dout` (first-word fall-through).
- `empty = (wptr == rptr)`, with no synchronizers (G1).

**Assumptions.** None on the inputs. The clocks can be free (every interleaving, as in the early Yosys `fv_fifo.sv`) or use a small ratio. Timing claims need the real ratio.

**Properties (ideas).** reset → empty; write stores `din`; `dout` changes only on an accepted write; count model (writes − reads is 0 or 1, `empty` ⇔ equal).
*Hint:* count model needs a helper linking the pointers to the counts.

**Covers (ideas).** two samples pass; write while full (alone only; unreachable at the top); read on empty; reset while full.

## controller (`controller.v`)
**How it works.** An FSM:
- A combinational block sets `next_state` and the outputs, starting from defaults (hold, all controls inactive).
- A register block holds `state` and two 6-bit counters, with asynchronous reset to S0.
- The two counters are equal in S2.
- Unused encodings go to S1.

| State | Code | Does | Outputs |
|---|---|---|---|
| S0 load | 000 | counter 0..63, then S1 (once after reset) | WEN = 0 |
| S1 idle | 001 | `EMPTY = 0` → start, go to S2 | start: UPDATE = REN = 1, counters ← 0 |
| S2 MAC | 011 | k = 0..63, then S4 | CLEAR = 1 when k > 0 |
| S4 last | 111 | → S3 | CLEAR = 1 |
| S3 done | 110 | `EMPTY = 0` → start, otherwise S1 | VALID_OUT = 1 |

`CLEAR` is active low at the ALU, so the default `CLEAR = 0` clears the sum in S0, S1 and S3.

**Assumptions.** None (`EMPTY` free).

**Properties (ideas).** legal state codes; WEN = 0 only in S0 (64 writes); CLEAR = 1 in exactly 64 cycles per sample; UPDATE/REN only at a start edge; addresses equal in S2; `valid_out` one-cycle pulse, 66 cycles after the FIFO read.

**Covers (ideas).** back-to-back samples (S3 → S2); idle (S3 → S1); k = 63.

## datapath (`datapath.v`)
**How it works.** Wiring only (fifo, imem, cmem, alu). Note: the datapath's `wen` is the CMEM write enable (active low), while the FIFO's `wen` port is `valid_in` (active high).

**Check:** connectivity only; there's nothing to prove on it alone.

## fir (`fir.v`)
**How it works.** Connects the datapath and controller. Debug outputs: `fx_out` (Q8.24), `state`, `imem_out`, `cmem_out`, and both counters.

**Assumptions.** G1–G6.

**Properties (ideas).** no sample dropped; one output per input; result = Σ b_k · x[n−k].
*Hint:* full 64-tap end-to-end is too big: compose the module proofs with the controller schedule, or use fewer taps.

**Covers (ideas).** first `valid_out` after reset; two outputs back to back.
