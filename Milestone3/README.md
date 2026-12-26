# ECE447 Milestone 3 – Register Renaming and Out-of-Order Issue

## Included RTL
- `register_alias_table.v`: architectural-to-physical mapping.
- `free_list.v`: first-free physical register allocator (P0–P31 reserved; P32+ allocatable).
- `physical_register_file.v`: physical values and ready bits.
- `reservation_station.v`: operand waiting, tag wakeup and oldest-index ready selection.
- `reorder_buffer.v`: out-of-order completion storage and in-order head commit.
- `rename_unit.v`: small RAT/allocator interface helper.
- `tb/milestone3_blocks_tb.v`: basic allocator and rename-map test.

## Build and simulate
With Icarus Verilog:
```sh
iverilog -g2012 -o m3_sim rtl/register_alias_table.v rtl/free_list.v rtl/physical_register_file.v rtl/reservation_station.v rtl/reorder_buffer.v rtl/rename_unit.v tb/milestone3_blocks_tb.v
vvp m3_sim
```

## Important scope note
This is a modular Milestone 3 RTL foundation, not yet a complete superscalar CPU. It does not yet integrate the Milestone 2 fetch/decode, functional units, branch recovery, ROB tags, complete rename/commit bookkeeping, or the mandatory course programs. The project handout requires a working rename/out-of-order design, evidence that WAR/WAW are removed, and comparison against a golden reference model. See `docs/architecture.md`.

The current simple testbench is a smoke test only. Run it in your simulator and expand it before claiming verification. In particular, test simultaneous ROB allocation/commit, full/empty wraparound, freeing old physical registers only after commit, and wrong-path flush recovery.
