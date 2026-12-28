# Milestone 1 design specification

A 32-bit, single-issue processor with five stages: IF, ID, EX, MEM and WB.

## Design
- Separate instruction and data memories, 256 words each.
- 32-entry register file; R0 is zero; same-cycle write-then-read bypass.
- Integer ALU, control decoder and four pipeline registers.
- Forwarding from EX/MEM and MEM/WB, with EX/MEM taking priority.
- One-cycle stall for a load-use dependency.
- BEQ predicted not taken and resolved in EX; a taken branch flushes two instructions.
- HALT stops fetching and halts the processor when it reaches WB.
- Shifts, MUL, jump and floating point are not yet implemented.

## Verification
The self-checking testbench covers arithmetic, logic, signed immediates, load/store, forwarding, load-use stalls, branches, R0 and HALT. All tests pass in Icarus Verilog.
