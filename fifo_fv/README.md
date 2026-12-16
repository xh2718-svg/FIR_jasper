# FIFO homework (FV methodology)

## Design: `design/fifo.sv`

4-entry x 8-bit ring FIFO, single clock (`clk`), synchronous active-high reset (`rst`). `fifo_orig.sv` = untouched original.

### Ports
| Port | Dir | Meaning |
|---|---|---|
| `in_write_ctrl`, `in_write_data[7:0]` | in | push data |
| `in_read_ctrl` | in | pop head |
| `out_read_data[7:0]` | out | popped data, registered (1 cycle after read) |
| `out_is_full`, `out_is_empty` | out | registered flags |

### Internals
| Signal | Width | Role |
|---|---|---|
| `write_ptr`, `read_ptr` | 2 bits | ring pointers, wrap 3 -> 0 |
| `fifo_data` | 4 x 8 bits | storage |
| `head` | 8 bits | `fifo_data[read_ptr]` (combinational) |
| `number_of_current_entries` | 3 bits (0-7) | occupancy; extra bit to hold 4 |

### Count / flag update (flags use the OLD count)
| Case | Count | Empty | Full |
|---|---|---|---|
| reset | 0 | 1 | 0 |
| read only | -1 | count == 1 | 0 |
| write only | +1 | 0 | count == 3 |
| neither | hold | 0 | 0 |
| both | hold | hold | hold |

### Notes
- No full/empty protection: write when full overwrites; read when empty reads stale data; count can reach 5-7 or wrap.
- `fifo_data` and `out_read_data` have no reset (arbitrary start values in formal).
- Read + write together: count/flags hold, both pointers advance.
- Suspicious: idle cycle (neither) clears both flags (check in Task 1F/1G).

## SVA quick reference (Seligman Ch. 3, pp. 49-74)

All concurrent (`property`), written inside the module, outside `always` blocks.

```systemverilog
// ---- assert: must never fail ----
a_max4:        assert property (@(posedge clk) number_of_current_entries <= 3'd4);
a_not_both:    assert property (@(posedge clk) !(out_is_full && out_is_empty));
a_wr_nonempty: assert property (@(posedge clk) (in_write_ctrl && !in_read_ctrl) |=> !out_is_empty);
a_cnt_hold:    assert property (@(posedge clk) (!in_write_ctrl && !in_read_ctrl) |=> $stable(number_of_current_entries));

// ---- assume: constrain the inputs ----
m_no_rd_empty: assume property (@(posedge clk) out_is_empty |-> !in_read_ctrl);
m_no_wr_full:  assume property (@(posedge clk) out_is_full  |-> !in_write_ctrl);

// ---- cover: is this reachable? ----
c_entries_4:   cover property (@(posedge clk) number_of_current_entries == 3'd4);
c_full:        cover property (@(posedge clk) out_is_full);
c_fill_4:      cover property (@(posedge clk) in_write_ctrl [*4] ##1 out_is_full);
c_rd_after_wr: cover property (@(posedge clk) in_write_ctrl ##1 in_read_ctrl);
```

```systemverilog
// ---- operators ----
a |-> b          // b in the same cycle as a
a |=> b          // b in the cycle after a
a ##2 b          // b two cycles after a
a ##[1:3] b      // b 1 to 3 cycles after a
a [*3]           // a three cycles in a row
a [->3]          // a three times, not necessarily consecutive
$past(x)         // x one cycle ago
$rose(x)         // x went 0 -> 1
$stable(x)       // x unchanged

// ---- optional: write clock/reset once ----
default clocking @(posedge clk); endclocking
default disable iff (rst);
c_entries_3: cover property (number_of_current_entries == 3'd3);
```

## How to run (JasperGold, from `FPV/`)

```bash
cd ~/Desktop/6863_final_project/fifo_fv/FPV
```

| Task | Command | Reads | Results in |
|---|---|---|---|
| 1 | `jg -fpv fifo.tcl &` | `design/fifo.sv` (RTL + Task 1 SVA) | `task01.md` |
| 2A | `env TASK=2A jg -fpv -proj jgproject_2A two_fifo_wrapper.tcl &` | `fifo_no_bug.sv` x2 | `task02.md` |
| 2B | `env TASK=2B jg -fpv -proj jgproject_2B two_fifo_wrapper.tcl &` | `fifo_bug.sv` vs `fifo_no_bug.sv` | `task02.md` |
| 2C | `env TASK=2C jg -fpv -proj jgproject_2C two_fifo_wrapper.tcl &` | as 2B + `assume_no_idle` | `task02.md` |

- GUI opens with the Property Table; double-click a cex/cover to see its trace.
- Batch (text only): add `-batch`, then type `exit` when done.
- `-proj` keeps each run in its own project folder, so several GUIs can be open at once.
- After editing a `.sv`, re-run in the open GUI with `source <script>.tcl` (scripts start with `clear -all`).
- `fifo_orig.sv` is the untouched original, kept for reference only.
