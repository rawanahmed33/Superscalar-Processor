# Milestone 3 Hardware Architecture

```mermaid
flowchart TB
  F[Dual Fetch / Decode from M2] --> RN[Rename / Dispatch]
  RN <--> RAT[Register Alias Table]
  RN <--> FL[Physical Register Free List]
  RN --> ROB[Reorder Buffer]
  RN --> RS[Reservation Stations / Instruction Window]
  PRF[Physical Register File] <--> RS
  RS --> WS[Wakeup and Select]
  WS --> I1[Integer ALU 1]
  WS --> I2[Integer ALU 2]
  WS --> FP[FP ALU]
  WS --> LSU[Load / Store Unit]
  LSU <--> DM[Data Memory]
  I1 --> PRF
  I2 --> PRF
  FP --> PRF
  LSU --> PRF
  I1 --> ROB
  I2 --> ROB
  FP --> ROB
  LSU --> ROB
  ROB --> COM[In-order Commit]
  COM --> ARF[Architectural State]
```

Policy C allows ready instructions to issue out of program order. Physical destination registers remove false WAR/WAW dependencies. The ROB preserves architectural program order at commit. RAW dependencies remain and are handled by operand-ready bits and result-tag broadcasts.

This package supplies synthesizable building blocks, not a fully integrated processor. A top-level dispatch/execute/commit controller must connect the blocks, carry ROB IDs through execution, reclaim old physical mappings at commit, and implement branch recovery/flush. The ROB template is a simple teaching model; its allocation metadata and simultaneous allocate/commit corner cases should be extended during integration.
