# Task 2: Equivalence of two FIFOs

Setup: `design/two_fifo_wrapper.sv` (module `TWOFIFOWRAPPER`) drives `FIFO1` and `FIFO2` with the same inputs and compares their outputs. `FPV/two_fifo_wrapper.tcl` selects the sub-task with `TASK=2A|2B|2C`.

| File | Module | Content |
|---|---|---|
| `design/fifo_no_bug.sv` | `fifo_no_bug` | Fixed RTL from 1H, no SVA |
| `design/fifo_bug.sv` | `fifo_bug` | Original RTL (idle-branch bug), no SVA |

| Run | FIFO1 | FIFO2 | Defines |
|---|---|---|---|
| 2A | `fifo_no_bug` | `fifo_no_bug` | none |
| 2B | `fifo_bug` | `fifo_no_bug` | `+define+TASK2B` |
| 2C | `fifo_bug` | `fifo_no_bug` | `+define+TASK2B +define+TASK2C` |

## Properties (in the wrapper)
```systemverilog
// assumptions: legal use, based on the reference FIFO2 (same rules as 1D)
assume_read_empty: assume property (@(posedge clk) out2_is_empty |-> ~in_read_ctrl);
assume_write_full: assume property (@(posedge clk) out2_is_full  |-> ~in_write_ctrl);
// assertions: outputs must match
assert_same_full:  assert property (@(posedge clk) out1_is_full  == out2_is_full);
assert_same_empty: assert property (@(posedge clk) out1_is_empty == out2_is_empty);
assert_same_data:  assert property (@(posedge clk) in_read_ctrl |=> (out1_read_data == out2_read_data));
// covers: the environment still exercises the FIFO
cover_full:      cover property (@(posedge clk) out2_is_full);
cover_read_full: cover property (@(posedge clk) out2_is_full ##1 in_read_ctrl);
cover_idle:      cover property (@(posedge clk) ~in_read_ctrl && ~in_write_ctrl);
```
- Inputs are shared, so assertions compare outputs only.
- `fifo_data` / `out_read_data` have no reset: each copy starts with its own arbitrary values. Without the assumptions, reading an empty FIFO returns different garbage, so `assert_same_data` fails even in 2A (bound 2). For the same reason data is compared only the cycle after a read; comparing every cycle fails at bound 1.
- Assumptions use FIFO2's flags: the trusted reference defines legal input, not the design under test.

## 2A. Same design twice: equivalent
| Property | Result | Bound |
|---|---|---|
| `assert_same_full` / `_empty` / `_data` | proven | Infinite |
| precondition covers (empty, full, read) | covered | 1 / 5 / 2 |
| `cover_full` / `cover_read_full` / `cover_idle` | covered | 5 / 6 / 1 |

All outputs proven equal; covers show the proof is not vacuous.

![2A](2A_property_table.png)

## 2B. Buggy vs fixed: not equivalent
| Property | Result | Bound |
|---|---|---|
| `assert_same_full` | **cex** | 6 |
| `assert_same_empty` | **cex** | 2 |
| `assert_same_data` | proven | Infinite |
| all covers | covered | same as 2A |

![2B](2B_property_table.png)

Empty cex: reset, then one idle cycle; `fifo_bug` clears `out1_is_empty`, `fifo_no_bug` keeps 1.

| Cycle | write | read | out1_is_empty | out2_is_empty |
|---|---|---|---|---|
| 0-1 | 0 | 0 | 1 | 1 |
| 1-2 | 0 | 0 | **0** | 1 |

![2B empty](2B_assert_empty.png)

Full cex: 4 writes (both full), then one idle cycle; `out1_is_full` drops, `out2_is_full` stays 1.

| Cycle | write | read | out1_is_full | out2_is_full |
|---|---|---|---|---|
| 0-4 | 1 | 0 | 0 -> 1 | 0 -> 1 |
| 4-5 | 0 | 0 | **0** | 1 |

![2B full](2B_assert_full.png)

- Both mismatches occur on an idle cycle -> the idle-branch bug from 1G, found with no FIFO-specific property.
- Data stays equal: the bug only affects the flags, and the assumptions use FIFO2's correct flags.

## 2C. Over-constraint hides the bug
Added (2C only):
```systemverilog
assume_no_idle: assume property (@(posedge clk) in_read_ctrl || in_write_ctrl);
```
| Property | 2B | 2C |
|---|---|---|
| `assert_same_full` | cex | **proven** (false) |
| `assert_same_empty` | cex | **proven** (false) |
| `assert_same_data` | proven | proven |
| precondition covers, `cover_full`, `cover_read_full` | covered | covered |
| `cover_idle` | covered | **unreachable** |

![2C](2C_property_table.png)

- Same buggy design; banning idle cycles removes the only trigger of the bug, so the proof is true only under a wrong environment.
- Not caught by Jasper's precondition covers (`assume_no_idle` has no `|->`) or by the general covers (FIFO still fills and drains).
- Caught by `cover_idle` turning unreachable: cover the behavior each assumption forbids; an unreachable cover means the proofs may be hollow.
