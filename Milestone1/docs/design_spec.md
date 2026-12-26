# Milestone 1 design specification

Target: a 32-bit, single-issue processor with a five-stage pipeline: Instruction Fetch (IF), Instruction Decode/Register Read (ID), Execute (EX), Memory Access (MEM), and Write Back (WB).

Required design topics: separate instruction/data memories; integer register file; ALU; control decoder; pipeline registers; forwarding paths for EX/MEM and MEM/WB dependencies; load-use interlock; branch decision/flush behavior; HALT handling.

Verification should cover arithmetic, immediate operations, load/store, RAW hazards, load-use stalls, forwarding from both stages, branches, and register-zero behavior. The provided `scalar_cpu.v` is a compact functional scaffold and is not by itself evidence of a fully pipelined implementation.
