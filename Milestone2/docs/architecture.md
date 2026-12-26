```mermaid
flowchart LR
 IM[Instruction Memory] --> F[Dual Fetch]
 F --> D[Dual Decode]
 D --> H[RAW/WAR/WAW + Resource Checks]
 H --> Q[In-order Issue Queue]
 Q --> I0[Integer ALU 0]
 Q --> I1[Integer ALU 1]
 Q --> FP[FP ALU]
 Q --> LSU[Load/Store Unit]
 I0 --> C[Completion Tracking]
 I1 --> C
 FP --> C
 LSU --> C
 C --> WB[Write Back / Ordered Commit]
```
