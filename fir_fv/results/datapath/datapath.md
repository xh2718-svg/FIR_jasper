# Datapath (`datapath.v`) formal verification

## Scope and setup

The datapath connects four instances. Following the datapath section of
[DESIGN_GUIDE.md](../../designs/Reference/DESIGN_GUIDE.md), the checker compares
all 27 child ports with their intended parent nets. The parent includes the
internal wire `fifo_out`. The checker observes child ports through explicit
hierarchical connections in the [bind statement](../../properties/v_datapath.sva).
Parent signals use matching names.

Each property has the CTL form **AG(actual pins = expected nets)**. Each row
lists corresponding pins and nets in the same order. Deferred immediate
assertions compare settled values using case equality so matching unknowns on
uninitialized signals do not cause simulation failures. These are value checks.
Two different nets that always have equal values cannot be distinguished.

The [FPV script](../../FPV/datapath/datapath.tcl) loads only this checker and
the six required RTL files. Both clocks and reset are observed as signals
(`clock -none`, `reset -none`). No assumptions, cover properties, reference
memories or arithmetic models are used.

## Properties

| Assertion | Actual child pins | Expected parent nets |
|---|---|---|
| `a_fifo_input_connection` | fifo_0.{clk1, rstn, wen, din} | clk1, rstn, valid_in, din |
| `a_fifo_read_connection` | fifo_0.{clk2, ren, empty} | clk2, ren, fifo_empty |
| `a_fifo_imem_connection` | fifo_0.dout, imem_0.din | fifo_out, fifo_out |
| `a_imem_connection` | imem_0.{clk2, rstn, update, iaddr, dout} | clk2, rstn, update, iaddr, imem_out |
| `a_cmem_connection` | cmem_0.{clk2, cen, wen, caddr, din, dout} | clk2, cen, wen, caddr, cin, cmem_out |
| `a_alu_input_connection` | alu_0.{din1, din2} | imem_out, cmem_out |
| `a_alu_control_connection` | alu_0.{clk2, rstn, clr} | clk2, rstn, clr |
| `a_output_connection` | alu_0.{dout, fp_out} | fx_out, dout |

## Results

**JasperGold FPV is pending for all eight properties.** JasperGold was unavailable
in the local environment. Proof status and bounds remain unreported. A Tcl
dry run with command stubs resolved all seven files and selected `datapath`.

**Local checks.** Verilator 5.054 passed lint and elaboration. The original RTL
ran with assertions enabled through reset, directed stimulus and 1,000 randomized
input steps without a failure. A temporary copy then enabled one wiring fault per
run. All eight faults triggered the expected assertion. The project RTL is unchanged.

| Injected wiring fault | Observed assertion failure |
|---|---|
| Feed FIFO wen from wen instead of valid_in | `a_fifo_input_connection` |
| Feed FIFO ren from update | `a_fifo_read_connection` |
| Feed IMEM din from cin | `a_fifo_imem_connection` |
| Feed IMEM iaddr from caddr | `a_imem_connection` |
| Feed CMEM din from din | `a_cmem_connection` |
| Exchange the two ALU operand connections | `a_alu_input_connection` |
| Feed ALU clr from cen | `a_alu_control_connection` |
| Invert the ALU fixed-point output before fx_out | `a_output_connection` |

The operand swap illustrates why pin order matters even when the product is
unchanged. The checks do not establish sample transfer timing, memory contents,
MAC behavior, clock-domain safety or controller sequencing.

## Reproduce the JasperGold run

From `fir_fv`, run the following commands in Bash.

```bash
cd FPV/datapath
jg -fpv -batch -proj jgproject_batch datapath.tcl < /dev/null > ../../results/datapath/datapath_sva.log 2>&1
```

Check that all eight named assertions appear in the report before recording
the status and bound for each one. For the GUI, run `jg -fpv datapath.tcl`
from the same directory.
