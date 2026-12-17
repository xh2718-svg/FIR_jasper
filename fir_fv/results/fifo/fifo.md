# FIFO (`fifo.v`) formal verification

One-entry dual-clock FIFO: write on `clk1`, read on `clk2`, async active-low reset `rstn`.
Run setup: free `wen`, `ren`, `din` (no assumptions); free clocks; properties in `properties/v_fifo.sva`, attached with `bind`.

Reset: the start state comes from Jasper's reset analysis (`reset ~rstn`); `rstn` stays high afterwards, so a reset during operation is not checked. The reset branch assigns constants to both pointers and `dout`, so the reset state does not depend on the state before reset.
Properties have no `disable iff`: with `reset ~rstn`, `rstn` stays high after startup, so it would never trigger.

## Properties (Assertions)

### Write side (`clk1`)

**fifo_write_data**: when write is enabled and the FIFO is empty, `dout` must be updated with `din` on the next `clk1` edge.  
CTL: `AG(wen ∧ empty ∧ (din = v) → AX(dout = v))`

**fifo_write_hold**: when write is not enabled or the FIFO is full, `dout` must keep its value on the next `clk1` edge.  
CTL: `AG(¬(wen ∧ empty) ∧ (dout = v) → AX(dout = v))`

### Read side (`clk2`)

**fifo_read_ptr**: when read is enabled and the FIFO is not empty, `rptr` must flip on the next `clk2` edge.  
CTL: `AG(ren ∧ ¬empty ∧ (rptr = p) → AX(rptr = ¬p))`

**fifo_read_hold**: when read is not enabled or the FIFO is empty, `rptr` must keep its value on the next `clk2` edge.  
CTL: `AG(¬(ren ∧ ¬empty) ∧ (rptr = p) → AX(rptr = p))`

### Count model (both clocks)

`W[1:0]`: number of accepted writes (`wen == 1 && empty == 1` at a `clk1` positive edge).  
`R[1:0]`: number of accepted reads (`ren == 1 && empty == 0` at a `clk2` positive edge).  

**fifo_count**: at every `clk1` and `clk2` edge, `W − R` must be 0 or 1; new sample was lost (two consecutive accepted write) or duplicated (two consecutive read).  
CTL: `AG((W − R) ∈ {0, 1})`

**fifo_empty**: at every `clk1` and `clk2` edge, `empty == 1` exactly when `W` equals `R`, FIFO onlny becomes empty after accepted read operation  
CTL: `AG(empty ↔ (W = R))`

## Covers

**fifo_write_full**: a write arrives while the FIFO is full (`wen == 1 && empty == 0` at a `clk1` positive edge).  
CTL: `EF(wen ∧ ¬empty)`

**fifo_read_empty**: a read arrives while the FIFO is empty (`ren == 1 && empty == 1` at a `clk2` positive edge).  
CTL: `EF(ren ∧ empty)`

**fifo_read2**: two samples have been read (`R == 2`), indicating more samples can be read.  
CTL: `EF(R = 2)`

## Results

All properties were run with `FPV/fifo/fifo.tcl` (JasperGold 2024.06, free clocks, `reset ~rstn`, no assumptions). Every assertion is proven with an unbounded proof and every cover is reached.

| Property | Type | Result | Bound |
|---|---|---|---|
| `fifo_write_data`, `fifo_write_hold` | assert | proven | Infinite |
| `fifo_read_ptr`, `fifo_read_hold` | assert | proven | Infinite |
| `fifo_count_clk1`, `fifo_count_clk2` | assert | proven | Infinite |
| `fifo_empty_clk1`, `fifo_empty_clk2` | assert | proven | Infinite |
| `fifo_write_full` | cover | covered | 3 |
| `fifo_read_empty` | cover | covered | 1 |
| `fifo_read2` | cover | covered | 6 |
| precondition covers (4, automatic) | cover | covered | 1–2 |

![FIFO property table](fifo_property_table.png)

*Figure 1. Property Table: 8 assertions proven, 7 covers reached.*

Because the clocks are free, the proofs hold for any ratio and order of `clk1` and `clk2` edges, including the system's 1:100 ratio. The covers show that the proofs are not vacuous: a write while full and a read while empty both occur, so the ignore cases of `fifo_write_hold` and `fifo_read_hold` are exercised.

Figure 2 shows the `fifo_read2` witness. Although `wen` and `ren` stay high the whole time, accepted writes (`clk1` edges 1 and 3) and accepted reads (`clk2` edges 2 and 4) alternate, and `empty` toggles with them: the `empty` guards alone enforce the one-entry behavior that `fifo_count` proves. `W` and `R` count each accepted operation, and `dout` takes the new sample at the second write.

![fifo_read2 cover trace](fifo_cover_read2.png)

*Figure 2. `fifo_read2` cover trace: write, read, write, read; `W` and `R` reach 2.*

The count model is necessary: in two deliberately broken copies of `fifo.v` (write without flipping `wptr`; `empty` stuck at 1), the four write/read properties were still proven, while `fifo_count` and `fifo_empty` failed.

**Not covered by this run.** Metastability at the unsynchronized clock crossing (D-016) cannot be seen by FPV, which models ideal flops. A reset during operation is not checked (see Reset above). That no sample is dropped (no write while full at the 1:100 ratio) and that the controller reads only when `empty == 0` are system properties, checked at the top level and in the controller run.
