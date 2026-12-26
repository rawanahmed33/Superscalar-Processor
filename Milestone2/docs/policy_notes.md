# Policies A and B

**Policy A** issues in program order and completes in program order. A conservative implementation can hold the younger instruction whenever a pair has RAW, WAR or WAW dependency or a shared functional-unit conflict.

**Policy B** still issues in program order, but independent instructions may finish out of order. Completion status/results must be tracked per instruction. To preserve precise architectural state, use ordered retirement/commit (e.g. a small completion queue or ROB).

Pair checks:
- RAW: older instruction writes a register read by younger instruction.
- WAR: older instruction reads a register written by younger instruction.
- WAW: both write the same architectural destination.

A true dual-issue implementation must also support two integer execution lanes, one FP unit, one LSU, dual fetch/decode and valid/ready bookkeeping. These files provide starter logic only.
