# fx2fp (`fx2fp.v`) formal verification

Combinational converter: 32-bit fixed point (Q8.24, two's complement) to 16-bit float (1 sign, 5 exponent, 10 mantissa bits).
Run setup: free `fx_32` (no assumptions, all 2³² inputs); no clock and no reset (no state); properties in `properties/v_fx2fp.sva`.

Properties are immediate (`assert final` inside `always_comb`), so they are checked on every input value, with no clock edge.
`magnitude`: |`fx_32`| (checker's own copy, `0 − fx_32` when `fx_32[31] == 1`).

## Properties (Assertions)

**a_fp_sign_matches**: the sign bit of `fp_16` must equal the sign bit of `fx_32`.  
CTL: `AG(fp_16[15] ↔ fx_32[31])`

**a_fp_small_magnitude_matches**: when `magnitude < 1024`, `fp_16` must have exponent 0 and the low 10 bits of `magnitude` as the mantissa.  
CTL: `AG((magnitude < 1024) → (fp_16[14:0] = {0, magnitude[9:0]}))`

**a_fp_normal_magnitude_matches**: when the leading 1 of `magnitude` is at bit `k`, the exponent must be `k − 9` and the mantissa must be the 10 bits below the leading 1.  
CTL: `AG((magnitude >> k = 1) → ((fp_16[14:10] = k − 9) ∧ (fp_16[9:0] = magnitude[k−1 : k−10])))`

## Covers

**c_subnormal**: a nonzero subnormal output occurs (`fp_16[14:10] == 0 && fp_16[9:0] != 0`), so the subnormal path is used for more than zero.  
CTL: `EF((fp_16[14:10] = 0) ∧ (fp_16[9:0] ≠ 0))`

**c_exp1**: exponent 1 occurs (`fp_16[14:10] == 1`), so the D-009 range (`magnitude` 1024 … 2047) is reached; unreachable on the code before D-009.  
CTL: `EF(fp_16[14:10] = 1)`

**c_neg_normal**: a negative normal output occurs (`fp_16[15] == 1 && fp_16[14:10] != 0`), so a negative input goes through the absolute value and the normal path.  
CTL: `EF(fp_16[15] ∧ (fp_16[14:10] ≠ 0))`

**c_max_exp**: the largest exponent, 22, occurs (`fp_16[14:10] == 22`); the only input is `0x80000000` (−128), whose negation wraps to 2³¹.  
CTL: `EF(fp_16[14:10] = 22)`

## Results

All properties were run with `FPV/fx2fp/fx2fp.tcl` (JasperGold 2024.06, no clock, no reset, no assumptions). Every assertion is proven and every cover is reached, each in under 0.1 s.

| Property | Type | Result | Bound |
|---|---|---|---|
| `a_fp_sign_matches` | assert | proven | Infinite |
| `a_fp_small_magnitude_matches` | assert | proven | Infinite |
| `g_normal[10]` … `g_normal[31]`.`a_fp_normal_magnitude_matches` (22) | assert | proven | Infinite |
| `c_subnormal`, `c_exp1`, `c_neg_normal`, `c_max_exp` | cover | covered | 1 |

![fx2fp property table](fx2fp_property_table.png)

*Figure 1. Property Table: 24 assertions proven, 4 covers reached.*

Because `fx_32` is free, each proof holds for all 2³² inputs. The three properties form a complete specification: every `magnitude` falls in exactly one case (below 1024, or leading 1 at bit 10 … 31), and each case fixes all 15 non-sign bits, so any converter that passes them gives the same output bit for bit. No Inf/NaN, zero → +0, and nonzero → never ±0 follow from them and need no separate assertion.

All covers are reached at bound 1: with no state, a witness is a single input value. `c_exp1` shows that the D-009 range (1024 … 2047) is used; before D-009, normal numbers started at bit 11 (exponent ≥ 2), so this cover could not be reached. The checker as first written described that old encoding, and `a_fp_small_magnitude_matches` failed on the current `fx2fp.v` until it was updated (2048 → 1024, loop from bit 10).

**Not covered by this run.** The specification follows the design's choice to truncate (no rounding), so rounding accuracy is not checked. `matlab/fir/fx2fp.m` still encodes 1024 … 2047 the old way, so it differs from the RTL in that range. The input range the ALU actually produces is not assumed, so the proofs are stronger than needed inside the FIR.
