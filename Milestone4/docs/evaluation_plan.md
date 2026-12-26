# Evaluation plan

## Required comparison

Run each benchmark under Policy A (in-order issue/completion), Policy B (in-order issue, out-of-order completion) and Policy C (out-of-order issue/execution with register renaming and in-order commit).

## Metrics

- Total cycles to complete the program.
- Retired instructions.
- IPC = retired instructions / total cycles.
- Stall cycles, categorized by data dependency, structural hazard and control hazard.
- Functional-unit utilization (integer ALUs, FP ALU, LSU).
- Correctness: final architectural register and memory state compared with a golden sequential reference.

## Required benchmark set

- 12-instruction mixed integer/FP dependency test.
- 8-instruction renaming test.
- Bubble-sort inner loop.
- `x[i] = x[i] + s` array loop with at least 64 elements: plain, unrolled by 2 and unrolled by 4.

## Method

Use identical initial register/memory state and ISA semantics for all policies. Count cycles from first fetch to final retirement. State whether branch prediction, memory latency and FP latency are fixed or variable. Repeat runs if any randomized test is used, recording the seed.
