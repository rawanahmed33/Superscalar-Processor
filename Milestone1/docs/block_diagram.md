```mermaid
flowchart LR
 PC --> IF[Instruction Fetch]
 IF --> IFID[IF/ID]
 IFID --> ID[Decode + Register Read]
 ID --> IDEX[ID/EX]
 IDEX --> EX[Integer ALU]
 EX --> EXMEM[EX/MEM]
 EXMEM --> MEM[Data Memory]
 MEM --> MEMWB[MEM/WB]
 MEMWB --> WB[Write Back]
 WB --> RF[Register File]
 RF --> ID
 EX --> FWD[Forwarding / Hazard Unit]
 MEMWB --> FWD
 FWD --> EX
```
