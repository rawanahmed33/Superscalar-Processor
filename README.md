# Design and Verification of a Superscalar Processor in Verilog

A Verilog-based processor design developed for **ECE447 – Advanced Computer Architecture**.

## Project Overview

The project explores the design and verification of a processor across three architectural milestones, progressing from a scalar processor to a dual-issue architecture and finally to an out-of-order execution design with register renaming.

The final processor supports three execution policies:

| Policy | Architecture | Execution Behavior |
|---|---|---|
| Policy A | Dual-issue | In-order issue and in-order completion |
| Policy B | Dual-issue | In-order issue and out-of-order completion |
| Policy C | Out-of-order | Register renaming and out-of-order execution |

## Instruction Set Architecture

The processor uses a 32-bit instruction format with:
- 32 architectural registers
- R-type, I-type, and J-type instruction formats
- Integer arithmetic and logical operations
- Integer multiplication
- Floating-point operations
- Load and store instructions
- Conditional branches and jumps
- NOP and HALT instructions

The instruction set includes standard MIPS-like encodings and custom encodings for selected operations.

## Project Milestones

### Milestone 1 – Scalar Processor

Designed and verified a basic single-issue processor in Verilog.

**Main components:**
- Program Counter (PC)
- Instruction Memory
- Instruction Decoder and Control Unit
- Register File
- Arithmetic Logic Unit (ALU)
- Data Memory
- Write-back logic
- Branch and jump handling



### Milestone 2 – Dual-Issue Processor

Extended the scalar architecture to support issuing up to two compatible instructions per cycle.

**Main features:**
- Dual-issue instruction handling
- RAW, WAR, and WAW dependency detection
- Execution resource conflict checking
- Two integer ALUs
- Floating-point ALU
- Load/store unit
- Two completion policies:
  - Policy A: In-order completion
  - Policy B: Out-of-order completion

[View Milestone 2 README](./Milestone2/README.md)

### Milestone 3 – Out-of-Order Execution

Introduced register renaming and dynamic instruction scheduling.

**Main components:**
- Register Alias Table (RAT)
- Physical Register File (PRF)
- Free List
- Reservation Station
- Reorder Buffer (ROB)
- Execution and commit logic

Instructions can execute when their operands and resources are ready, while retirement follows program order to preserve architectural correctness.

[View Milestone 3 README](./Milestone3/README.md)

### Milestone 4 – Verification and Testing

The processor was evaluated using Verilog testbenches and simulation waveforms.

**Verification covers:**
- Instruction execution and write-back
- Dependency and resource conflict detection
- Dual-issue behavior
- In-order and out-of-order completion
- Register renaming
- Instruction scheduling
- Branch handling
- Reorder Buffer retirement
- Final integration of the three policies

**Benchmark programs include:**
- Mixed integer and floating-point dependency tests
- Register renaming tests
- Bubble sort
- Array processing
- Loop-unrolled array processing

Performance was evaluated using cycle count, CPI, IPC, and execution-unit utilization.
