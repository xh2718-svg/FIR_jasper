# ALU (`alu.v`) formal verification

Multiply-accumulate unit on `clk2`: `dout` ← `dout + din1 × din2` (signed, Q4.12 × Q4.12 → Q8.24, wraps mod 2³²) and `fp_out` ← fx2fp(new `dout`); async active-low reset `rstn`, active-low clear `clr`.
Run setup: free `din1`, `din2`, `clr` (no assumptions); clock `clk2`; properties in `properties/v_alu.sva`, attached with `bind`.

Reset: the start state comes from Jasper's reset analysis (`reset ~rstn`); `rstn` stays high afterwards, so a reset during operation is not checked. Properties have no `disable iff` for the same reason.
Multipliers: Jasper black-boxes multipliers by default (their outputs become free values), which gives false counterexamples; `elaborate -bbox_mul 64` keeps them.

`product`: `din1 × din2` (signed, 32 bits). `sum33`: `dout + product` computed in 33 bits, so it keeps the carry that the 32-bit accumulator drops.
`fp_expected`: fx2fp(`dout`), from the checker's own `fx2fp` instance.

## Properties (Assertions)

**a_clear_outputs**: when clear is active, `dout` and `fp_out` must be 0 on the next `clk2` edge.  
CTL: `AG(¬clr → AX((dout = 0) ∧ (fp_out = 0)))`

**a_mac_reference**: when clear is not active, `dout` must be updated with the low 32 bits of `sum33` on the next `clk2` edge (the sum wraps mod 2³²).  
CTL: `AG(clr ∧ (sum33[31:0] = v) → AX(dout = v))`

**a_fp_out_matches**: `fp_out` must always equal fx2fp(`dout`), also after reset and clear (fx2fp(0) = 0).  
CTL: `AG(fp_out = fx2fp(dout))`

## Covers

**c_clear_nonzero**: clear occurs while the accumulator holds a value (`clr == 0 && dout != 0`), so a nonzero sum is cleared.  
CTL: `EF(¬clr ∧ (dout ≠ 0))`

**c_clear_mac_mac**: clear, then a MAC with a nonzero product, then another MAC, so clear and restart work together.  
CTL: `EF(¬clr ∧ EX(clr ∧ (product ≠ 0) ∧ EX(clr)))`

**c_negative_operand**: a MAC with the most negative input (`din1 == 0x8000`, −8.0), so the signed multiply is used at its extreme.  
CTL: `EF(clr ∧ (din1 = 0x8000))`

**c_negative_sum**: the accumulator is negative with a nonzero float (`dout[31] == 1 && fp_out != 0`), so `a_fp_out_matches` is exercised away from 0.  
CTL: `EF(dout[31] ∧ (fp_out ≠ 0))`

**c_positive_overflow**: a MAC whose true sum is above 2³¹ − 1 (`sum33[32] == 0 && sum33[31] == 1`), so the accumulator wraps to negative.  
CTL: `EF(clr ∧ ¬sum33[32] ∧ sum33[31])`

**c_negative_overflow**: a MAC whose true sum is below −2³¹ (`sum33[32] == 1 && sum33[31] == 0`), so the accumulator wraps to positive.  
CTL: `EF(clr ∧ sum33[32] ∧ ¬sum33[31])`
