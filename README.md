# ECE447 – Design and Verification of a Superscalar Processor in Verilog

This workspace groups the course project by milestone. Each milestone has its own RTL, testbench, documentation, and/or benchmark folders.

## Folder map

- `Milestone1/` – ISA, single-issue five-stage pipeline foundation, forwarding/stall design and tests.
- `Milestone2/` – dual-issue dependency/resource checks, FP ALU starter, Policies A and B.
- `Milestone3/` – register renaming, physical register file, reservation station and ROB starter blocks for Policy C.
- `Milestone4/` – benchmark/evaluation plan, results template and final report checklist.
- `common/` – shared project notes and integration checklist.

## Important status note

This is an organized project workspace and implementation starter, not a claim that the entire superscalar processor is already integrated or verified. The milestone RTL modules are building blocks. Integrate them into the top-level processor and run the testbenches in your simulator before reporting results. No simulation pass is claimed here.

The Milestone 3 starter is modular and does not yet include complete dispatch/execute/commit integration, branch recovery, or all required course programs. Milestone 4 results are intentionally blank templates to be filled using measured simulation results.

## Suggested tools

- Icarus Verilog + GTKWave, or ModelSim/Questa.
- Use Verilog/SystemVerilog mode consistently (`iverilog -g2012` for Icarus).

## Suggested workflow

1. Complete and verify Milestone 1 before extending its datapath.
2. Reuse the Milestone 1 ISA and execution units in Milestone 2.
3. Reuse Milestone 2 dual-fetch/decode and functional units in Milestone 3; add renaming, an instruction window and an ROB.
4. Run identical benchmark programs under Policies A, B and C. Record cycles and IPC from actual simulator traces.
