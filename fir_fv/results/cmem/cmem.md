# CMEM (`cmem.v`) formal verification

64 × 16-bit coefficient memory (`CMEM[k]` = b_k) on `clk2`, modelled like a single-port SRAM: no reset, one access per cycle.
`cen == 1`: nothing happens, `dout` holds. `cen == 0 && wen == 0`: `CMEM[caddr]` ← `din`, `dout` ← `din` (write-through). `cen == 0 && wen == 1`: `dout` ← `CMEM[caddr]`.
Run setup: free `cen`, `wen`, `caddr`, `din` (no assumptions); clock `clk2`; properties in `properties/v_cmem.sva`, attached with `bind`.

Initial state: `cmem.v` has no reset, so the run uses `reset -none -non_resettable_regs 0` (every register starts at 0). Without it, the checker's `written` flags start at arbitrary values and `a_read_output_matches` gets a false counterexample (an address marked as written that never was). Starting `CMEM` at 0 does not weaken the checks: reads are only checked at written addresses.
`coefficients`: the checker's own copy of the memory, written on every enabled write.
`written[k]`: 1 once address `k` has been written. `read_expected`: `coefficients[caddr]`.

## Properties (Assertions)

**a_write_output**: when the chip is enabled and write is enabled, `dout` must be updated with `din` on the next `clk2` edge (write-through).  
CTL: `AG(¬cen ∧ ¬wen ∧ (din = v) → AX(dout = v))`

**a_hold_output**: when the chip is disabled, `dout` must keep its value on the next `clk2` edge.  
CTL: `AG(cen ∧ (dout = v) → AX(dout = v))`

**a_read_output_matches**: when the chip is enabled for a read at a written address, `dout` must be updated with the last coefficient written there on the next `clk2` edge.  
CTL: `AG(¬cen ∧ wen ∧ written[caddr] ∧ (read_expected = v) → AX(dout = v))`

## Covers

**c_read_back**: a read of a written address holding a nonzero coefficient.  
CTL: `EF(¬cen ∧ wen ∧ written[caddr] ∧ (read_expected ≠ 0))`

**c_overwrite**: a write to an already-written address with a different value.  
CTL: `EF(¬cen ∧ ¬wen ∧ written[caddr] ∧ (din ≠ read_expected))`

**c_hold_after_write**: a nonzero write followed by a disabled cycle, so `dout` holds a written value.  
CTL: `EF(¬cen ∧ ¬wen ∧ (din ≠ 0) ∧ EX(cen))`
