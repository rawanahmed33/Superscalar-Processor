# Milestone 2 – Dual Issue and Policies A/B

Milestone 2 extends the ISA/datapath with dual fetch/decode and pairwise dependency/resource checks. The checker modules below are reusable building blocks; they do not constitute a complete integrated dual-issue CPU.

- Policy A: in-order issue and in-order completion.
- Policy B: in-order issue and out-of-order completion (completion can be recorded independently; architectural state must remain correct).
- Functional resources: two integer ALUs, one FP ALU and one load/store unit.
