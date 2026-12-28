# Milestone 1 - ISA and Single-Issue Pipeline

A 32-bit, MIPS-like, single-issue processor with five stages: IF, ID, EX, MEM and WB.

## Features
- Separate instruction and data memories (256 words each).
- 32 x 32-bit register file; R0 is always zero; same-cycle write/read bypass.
- Forwarding from EX/MEM and MEM/WB.
- One-cycle stall on a load-use dependency.
- BEQ resolved in EX; a taken branch flushes two instructions.
- HALT stops the processor.

## Supported instructions
ADD, SUB, AND, OR, XOR, ADDI, LW, SW, BEQ, NOP, HALT

## Files
- `rtl/alu.v`: integer ALU
- `rtl/register_file.v`: register file
- `rtl/scalar_cpu.v`: pipelined processor
- `tb/processor_tb.v`: self-checking testbench
- `docs/`: ISA, block diagrams and design specification
- `programs/`: test ideas

## Run (from this folder)
    iverilog -g2012 -o m1 rtl/*.v tb/*.v
    vvp m1

## Verification
All testbench checks pass in Icarus Verilog 12.0 (EDA Playground).

## Limitations
- Shifts, MUL, jump and floating point are not implemented.
- Unimplemented R-type instructions currently execute as ADD.

The baseline uses a 32-bit MIPS-like subset, separate instruction/data memories, and IF/ID/EX/MEM/WB stages. Confirm pipeline control, branch flushing, and forwarding behavior in simulation before treating this as complete.
