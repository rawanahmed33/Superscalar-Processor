# Milestone 1 - ISA and Single-Issue Pipeline

## Contents
- `rtl/alu.v`: integer ALU.
- `rtl/register_file.v`: 32-entry integer register file.
- `rtl/scalar_cpu.v`: five-stage pipeline with forwarding, load-use stall and BEQ flush.
- `tb/processor_tb.v`: self-checking testbench.
- `docs/`: ISA, block diagrams and design specification.
- `programs/`: test ideas.

## Run (from this folder)
    iverilog -g2012 -o m1 rtl/*.v tb/*.v
    vvp m1

The baseline uses a 32-bit MIPS-like subset, separate instruction/data memories, and IF/ID/EX/MEM/WB stages. Confirm pipeline control, branch flushing, and forwarding behavior in simulation before treating this as complete.
