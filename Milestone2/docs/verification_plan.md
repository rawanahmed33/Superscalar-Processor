# Milestone 2 verification checklist

- Pair RAW, WAR and WAW dependencies, separately and together.
- Two independent integer instructions issue in the same cycle.
- Two integer instructions contend for integer ALUs.
- Two FP instructions contend for the single FP ALU.
- Two memory instructions contend for the single LSU.
- Integer + FP and integer + memory issue pairs.
- Policy A preserves issue and completion order.
- Policy B allows independent younger work to complete first while preserving ordered commit.
- Run the required 12-instruction mixed integer/FP dependency program and record cycle-by-cycle issue/execute/write-back.
