# IMEM (`imem.v`) formal verification

64 × 16-bit shift register holding the last 64 input samples (`IMEM[0]` = newest x[n], `IMEM[k]` = x[n−k]) on `clk2`; async active-low reset `rstn`.
`update == 1`: shift `din` in and pass it to `dout`. `update == 0`: `dout` ← `IMEM[iaddr]` (registered read, one cycle after the address).
Run setup: free `update`, `iaddr`, `din` (no assumptions); clock `clk2`; properties in `properties/v_imem.sva`, attached with `bind`.

Reset: the start state comes from Jasper's reset analysis (`reset ~rstn`); `rstn` stays high afterwards, so a reset during operation is not checked.
`samples`: the checker's own 1024-bit copy of the history, cleared on reset and shifted by 16 bits on each update (newest sample in bits 15:0).
`read_expected`: slot `iaddr` of `samples` (`samples[16·iaddr +: 16]`).

## Properties (Assertions)

**a_reset_output**: when reset is active, `dout` must be 0 in the same cycle.  
CTL: `AG(¬rstn → (dout = 0))`

**a_update_output**: when update is active, `dout` must be updated with `din` on the next `clk2` edge, regardless of `iaddr`.  
CTL: `AG(rstn ∧ update ∧ (din = v) → AX(dout = v))`

**a_read_output_matches**: when update is not active, `dout` must be updated with the sample at slot `iaddr` of the history on the next `clk2` edge; slots not filled since reset read 0.  
CTL: `AG(rstn ∧ ¬update ∧ (read_expected = v) → AX(dout = v))`

## Covers

**c_update_nonzero**: an update with a nonzero sample and a nonzero address (`update == 1 && iaddr != 0 && din != 0`), so the update path ignores `iaddr`.  
CTL: `EF(rstn ∧ update ∧ (iaddr ≠ 0) ∧ (din ≠ 0))`

**c_read_newest**: a read of the newest slot holding a nonzero sample (`update == 0 && iaddr == 0`).  
CTL: `EF(rstn ∧ ¬update ∧ (iaddr = 0) ∧ (read_expected ≠ 0))`

**c_read_oldest**: a read of the oldest slot holding a nonzero sample (`update == 0 && iaddr == 63`), so a sample has travelled through all 64 slots.  
CTL: `EF(rstn ∧ ¬update ∧ (iaddr = 63) ∧ (read_expected ≠ 0))`
