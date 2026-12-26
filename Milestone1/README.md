# Milestone 1 – ISA and Single-Issue Pipeline

## Contents
- `rtl/alu.v`: integer ALU.
- `rtl/register_file.v`: 32-entry integer register file; R0 is hardwired to zero.
- `rtl/scalar_cpu.v`: single-issue five-stage pipeline starter.
- `tb/processor_tb.v`: basic testbench scaffold.
- `docs/`: ISA and design notes.
- `programs/`: sample instruction sequences.

The baseline uses a 32-bit MIPS-like subset, separate instruction/data memories, and IF/ID/EX/MEM/WB stages. Confirm pipeline control, branch flushing, and forwarding behavior in simulation before treating this as complete.
