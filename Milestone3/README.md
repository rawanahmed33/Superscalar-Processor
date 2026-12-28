# ECE447 Milestone 3 – Register Renaming and Out-of-Order Issue

## Included RTL
- `register_alias_table.v`: renames two instructions per cycle, handles dependencies within the pair, and restores the committed map on flush.
- `free_list.v`: allocates and frees two physical registers per cycle, recycles P1–P63, and recovers uncommitted registers on flush.
- `physical_register_file.v`: values and ready bits, four read ports, two write ports, same-cycle result bypass.
- `reservation_station.v`: operand waiting, tag wakeup and lowest-index ready selection (starter).
- `reorder_buffer.v`: out-of-order completion storage and in-order head commit (starter).

## Tests
- `tb/free_list_tb.v`: allocation, recycling and flush recovery.
- `tb/prf_tb.v`: reset, ready bits, writes and bypass.
- `tb/rat_tb.v`: dual renaming, in-pair RAW/WAW, flush and R0.
- `tb/rename_integration_tb.v`: the three renaming blocks working together.

## Build and simulate
With Icarus Verilog, from the `Milestone3` folder:
```sh
iverilog -g2012 -o fl_sim rtl/free_list.v tb/free_list_tb.v
vvp fl_sim
iverilog -g2012 -o prf_sim rtl/physical_register_file.v tb/prf_tb.v
vvp prf_sim
iverilog -g2012 -o rat_sim rtl/register_alias_table.v tb/rat_tb.v
vvp rat_sim
iverilog -g2012 -o m3_sim rtl/free_list.v rtl/register_alias_table.v rtl/physical_register_file.v tb/rename_integration_tb.v
vvp m3_sim
```

## Status
The renaming blocks pass their own tests and one combined test, in which the testbench stands in for the ALUs and reorder buffer. Flush is tested per block, not in the combined test.

Not yet done: integration with the reservation station, reorder buffer and Milestone 2 units, branch recovery for the whole processor, the mandatory course programs, and comparison with a golden reference model. See `docs/architecture.md`.
