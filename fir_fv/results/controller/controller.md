\# Controller (`controller.v`) formal verification



Five-state finite state machine controlling coefficient loading,

FIFO reads, sample updates, memory addressing, MAC operation

and output validity.



Run setup: free `EMPTY` (no assumptions); clock `clk2`;

properties in `properties/v\_controller.sva`, attached with `bind`.



Reset: the initial state comes from Jasper's reset analysis

(`reset \~rstn`). The controller starts in S0 with both counters

cleared. Mid-operation reset behavior is outside this run.



\## Controller states



| State | Encoding | Function |

|---|---|---|

| S0 | 000 | Load 64 coefficients |

| S1 | 001 | Wait for an available sample |

| S2 | 011 | Read memory addresses and perform MAC operations |

| S4 | 111 | Perform the final MAC operation |

| S3 | 110 | Assert VALID\_OUT and check for the next sample |



\## Reference signals



`ready`: the controller is in S1 or S3.



`start`: the controller is ready and the FIFO is not empty.



`zero\_addr`: both memory counters are zero.



`load\_count`: an independent 7-bit counter that counts the first

64 active clock cycles after reset and saturates at 64.



`reads`: a 66-bit shift register recording the history of REN.

`reads\[d-1]` represents REN sampled d clock cycles earlier.



\## Properties (Assertions)



\### State legality



\*\*a\_legal\_state\*\*: the controller must always be in one of

the five legal states.



CTL: `AG(state ∈ {S0, S1, S2, S3, S4})`



\### Coefficient loading



\*\*a\_load\_window\*\*: S0 must occupy exactly the first 64 active

clock cycles after reset. WEN must be low exactly in S0.



CTL: `AG((state = S0 ↔ load\_count < 64) ∧ (¬WEN ↔ state = S0))`



\*\*a\_load\_address\*\*: during coefficient loading, cmem\_counter

must follow the independent load counter, while imem\_counter

remains zero.



CTL: `AG(state = S0 → (cmem\_counter = load\_count ∧ imem\_counter = 0))`



\*\*a\_load\_done\*\*: after writing coefficient 63, the controller

must enter S1 with both counters cleared.



CTL: `AG((state = S0 ∧ cmem\_counter = 63) → AX(state = S1 ∧ zero\_addr))`



\### FIFO read and sample update



\*\*a\_start\_controls\*\*: REN and UPDATE must be asserted together

exactly when the controller is in S1 or S3 and the FIFO is not empty.



CTL: `AG((REN ↔ start) ∧ (UPDATE ↔ start))`



\*\*a\_start\_run\*\*: accepting a new sample must lead to S2 with

both memory counters cleared.



CTL: `AG(start → AX(state = S2 ∧ zero\_addr))`



\*\*a\_wait\_empty\*\*: when the controller is ready and the FIFO

is empty, the next state must be S1 with both counters cleared.



CTL: `AG((ready ∧ EMPTY) → AX(state = S1 ∧ zero\_addr))`



\### Memory addressing and state transitions



\*\*a\_address\_match\*\*: IMEM and CMEM must receive the same address

throughout S2.



CTL: `AG(state = S2 → imem\_counter = cmem\_counter)`



\*\*a\_address\_step\*\*: while the address is below 63 in S2,

the address must increment by one on the next clock edge.



CTL: `AG((state = S2 ∧ imem\_counter = k ∧ k < 63) → AX(state = S2 ∧ imem\_counter = k+1))`



\*\*a\_last\_tap\*\*: after address 63 in S2, the controller must

enter S4 and clear both memory counters.



CTL: `AG((state = S2 ∧ imem\_counter = 63) → AX(state = S4 ∧ zero\_addr))`



\*\*a\_finish\*\*: S4 must be followed by S3 with both counters zero.



CTL: `AG(state = S4 → AX(state = S3 ∧ zero\_addr))`



\### MAC control



\*\*a\_clear\_window\*\*: CLEAR must be high for exactly 64 cycles

per accepted sample, covering cycles 2 through 65 after REN.

The first cycle after REN accounts for the registered memory

read latency.



CTL: `AG(CLEAR ↔ (reads\[1] ∨ ... ∨ reads\[64]))`



\### Output validity



\*\*a\_valid\_state\*\*: VALID\_OUT must be asserted exactly in S3.



CTL: `AG(VALID\_OUT ↔ state = S3)`



\*\*a\_valid\_latency\*\*: VALID\_OUT must equal REN delayed by

66 clock cycles. This checks both missing and unexpected outputs.



CTL: `AG(VALID\_OUT ↔ reads\[65])`



\*\*a\_valid\_pulse\*\*: VALID\_OUT must remain high for only one

clock cycle.



CTL: `AG(VALID\_OUT → AX(¬VALID\_OUT))`



\## Covers



\*\*c\_back\_to\_back\*\*: the controller accepts another sample in S3

and directly enters S2 without returning to idle.



CTL: `EF(state = S3 ∧ REN ∧ UPDATE ∧ EX(state = S2))`



\*\*c\_return\_idle\*\*: the controller returns to S1 after producing

a result when the FIFO is empty.



CTL: `EF(state = S3 ∧ EMPTY ∧ EX(state = S1))`



\*\*c\_last\_address\*\*: both memory counters reach address 63 in S2.



CTL: `EF(state = S2 ∧ imem\_counter = 63 ∧ cmem\_counter = 63)`



\## Timing analysis



The timing reference is the clock edge on which REN is asserted.



| Cycle | State | CLEAR | VALID\_OUT | Operation |

|---|---|---|---|---|

| 0 | S1 or S3 | 0 | Depends on state | FIFO read and IMEM update |

| 1 | S2, k = 0 | 0 | 0 | Memory read latency |

| 2–64 | S2, k = 1–63 | 1 | 0 | First 63 MAC operations |

| 65 | S4 | 1 | 0 | Final MAC operation |

| 66 | S3 | 0 | 1 | Output valid |



The controller performs 64 MAC operations per sample.

VALID\_OUT is asserted 66 clock cycles after REN.

A new sample may be accepted in the same cycle as VALID\_OUT.



\## Results



\### Local simulation



The controller checker was tested using Verilator 5.054

with assertions and user coverage enabled.



Four reset-separated runs of 4,096 clock cycles each were

performed using the following EMPTY patterns:



\- Always low.

\- Always high.

\- Low only during the first idle cycle.

\- Pseudorandom values.



All 16,384 active clock cycles completed without assertion failures.



| Cover | Simulation hits |

|---|---:|

| c\_back\_to\_back | 91 |

| c\_return\_idle | 31 |

| c\_last\_address | 122 |



A total of 122 output pulses were observed, including 91 immediate

restarts and 31 returns to idle.



\### JasperGold formal verification



Formal verification results are pending.



| Property | Type | Status | Bound |

|---|---|---|---|

| a\_legal\_state | assert | Pending | - |

| a\_load\_window | assert | Pending | - |

| a\_load\_address | assert | Pending | - |

| a\_load\_done | assert | Pending | - |

| a\_start\_controls | assert | Pending | - |

| a\_start\_run | assert | Pending | - |

| a\_wait\_empty | assert | Pending | - |

| a\_address\_match | assert | Pending | - |

| a\_address\_step | assert | Pending | - |

| a\_last\_tap | assert | Pending | - |

| a\_finish | assert | Pending | - |

| a\_clear\_window | assert | Pending | - |

| a\_valid\_state | assert | Pending | - |

| a\_valid\_latency | assert | Pending | - |

| a\_valid\_pulse | assert | Pending | - |

| c\_back\_to\_back | cover | Pending | - |

| c\_return\_idle | cover | Pending | - |

| c\_last\_address | cover | Pending | - |



\## Limitations



The controller verification checks state transitions,

control signal generation, memory addressing and output timing.



EMPTY is unconstrained, so the controller may remain idle

indefinitely when no sample is available.



FIFO capacity, clock-domain crossing, coefficient values,

sample ordering and numerical FIR results are outside the

scope of the controller verification.

