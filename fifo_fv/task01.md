# Task 1: Coverage of `number_of_current_entries`

Setup: `design/fifo.sv` (inline SVA), `FPV/fifo.tcl` (`analyze -sv12`, `elaborate -top fifo`, `clock clk`, `reset rst`, `prove -all`). JasperGold 2024.06, cadpc40.

## 1A. Cover properties
```systemverilog
cover_entry_0: cover property (@(posedge clk) number_of_current_entries == 3'd0);
// ... same for 3'd1 .. 3'd5
cover_entry_6: cover property (@(posedge clk) number_of_current_entries == 3'd6);
```

## 1B. Result: all values 0-6 coverable
| Count | 0 | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|---|
| Result | covered | covered | covered | covered | covered | covered | covered |
| Bound | 1 | 2 | 3 | 4 | 5 | **4** | **3** |

![1B](1B_property_table.png)

## 1C. Unexpected: 5 and 6 in a 4-deep FIFO
- 5 and 6 are reached *faster* than 4, so not by overflow (would need 5-6 writes).
- Trace: `in_read_ctrl=1` while `out_is_empty=1` -> count underflows 0 -> 7 -> 6 -> 5 (3-bit wrap).
- Cause: inputs are unconstrained; the design does not guard reads/writes.

![1C cover 6](1C_cover_06.png)
![1C cover 5](1C_cover_05.png)

## 1D. Assumptions
```systemverilog
assume_read_empty: assume property (@(posedge clk) out_is_empty |-> ~in_read_ctrl);
assume_write_full: assume property (@(posedge clk) out_is_full  |-> ~in_write_ctrl);
```

## 1E. Rerun: 5 and 6 still covered
| Count | 0 | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|---|
| Result | covered | covered | covered | covered | covered | covered | covered |
| Bound | 1 | 2 | 3 | 4 | 5 | **5** | **4** |

- Both precondition covers (`out_is_empty`, `out_is_full`) covered -> assumptions not vacuous.
- 5 and 6 now take exactly one extra cycle.

![1E](1E_property_table.png)

## 1F. Waveform
| Cycle | write | read | empty | count |
|---|---|---|---|---|
| 0-1 | 0 | 0 | 1 | 0 |
| 1-2 | 0 | 1 | **0** | **0** |
| 2-3 | 0 | 1 | 0 | 7 |
| 3-4 | 0 | 1 | 0 | 6 |

The extra cycle is an idle cycle; after it `out_is_empty` drops to 0 while the FIFO is still empty, so the assumption allows the read.

![1F cover 6](1F_cover_06.png)
![1F cover 5](1F_cover_05.png)

## 1G. Bug
Idle branch of the count/flag block clears both flags:
```systemverilog
else if (~in_read_ctrl & ~in_write_ctrl) begin
   out_is_empty <= 0;   // empty FIFO reports "not empty" after one idle cycle
   out_is_full  <= 0;   // full FIFO reports "not full" after one idle cycle
end
```
On an idle cycle the contents do not change, so the flags must not change. The wrong flags defeat the 1D assumptions (they trust the flags), so reads on empty (and writes on full) still happen.

## 1H. Fix
Removed (commented out) the idle branch: on an idle cycle no branch matches, so count and both flags hold.

## 1I. Result after fix
| Count | 0 | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|---|
| Result | covered | covered | covered | covered | covered | **unreachable** | **unreachable** |
| Bound | 1 | 2 | 3 | 4 | 5 | Infinite | Infinite |

- 0-4 coverable, 5-6 proven unreachable (Bound Infinite = full proof, not a timeout).
- Precondition covers still covered -> assumptions not over-constraining.

![1I](1I_property_table.png)
