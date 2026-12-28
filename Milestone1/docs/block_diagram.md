# Block diagrams

## Target: 2-way superscalar processor
```mermaid
flowchart TB
  PC[PC + branch prediction] --> IM[Instruction memory]
  IM -->|2 instructions| DEC[Dual decode]
  DEC --> REN[Dependency check and register renaming]
  REN --> ISS[Issue queue]
  REN --> ROB[Reorder buffer]
  RF[Integer and FP registers] --> ISS
  ISS --> ALU0[Integer ALU 0]
  ISS --> ALU1[Integer ALU 1]
  ISS --> FPU[FP ALU]
  ISS --> LSU[Load/store unit]
  LSU <--> DM[Data memory]
  ALU0 --> WB[Write-back and forwarding]
  ALU1 --> WB
  FPU --> WB
  LSU --> WB
  WB --> ISS
  WB --> ROB
  ROB -->|in-order commit, policy C| RF
  WB -->|policies A and B| RF
```

## Milestone 1: scalar pipeline
```mermaid
flowchart LR
  PC --> IF --> ID --> EX --> MEM --> WB
  EX -. taken branch .-> PC
  MEM -. forward .-> EX
  WB -. forward .-> EX
  HZ[Load-use detection] -. stall .-> ID
  WB --> ID
```
