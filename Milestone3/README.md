# ECE447 Milestone 3 – Register Renaming and Out-of-Order Issue

## Included RTL
- `register_alias_table.v`: renames up to two instructions per cycle, handles dependencies within the pair, and restores the committed map on flush.
- `free_list.v`: allocates and frees up to two physical registers per cycle, recycles P1–P63, and recovers uncommitted registers on flush.
- `physical_register_file.v`: values and ready bits, four read ports, two write ports, same-cycle result bypass.
- `reservation_station.v`: 4 entries, operand waiting, tag wakeup, lowest-index ready selection, flush.
- `reorder_buffer.v`: 8 entries, out-of-order completion, in-order commit, returns the old physical register at commit, flush.
- `policy_c_core.v`: connects the modules above into a Policy C core.

## Policy C core
1. **Rename:** each result gets a new physical register.
2. **Wait:** the instruction waits in the reservation station until its operands are ready.
3. **Issue:** a ready instruction may run before an older one.
4. **Commit:** the reorder buffer retires instructions in program order.
5. **Flush:** branches are predicted not taken. A taken branch flushes the younger instructions after it commits.

It renames one instruction per cycle. Supported operations: ADD, SUB, AND, OR, XOR, MUL, BEQ, and an immediate second operand. ALU operations take 1 cycle and MUL takes 3. R0 is always zero.

## Tests
| Testbench | What it checks |
|---|---|
| `free_list_tb.v` | allocation, recycling, flush recovery |
| `prf_tb.v` | reset, ready bits, writes, bypass |
| `rat_tb.v` | dual renaming, in-pair RAW/WAW, flush, R0 |
| `rename_integration_tb.v` | the three renaming blocks together |
| `reservation_station_tb.v` | insert, wakeup, issue, full station |
| `reorder_buffer_tb.v` | ordering, commit, full buffer, wraparound |
| `flush_recovery_tb.v` | reorder buffer flush |
| `rob_rs_integration_tb.v` | reorder buffer with reservation station |
| `five_module_integration_tb.v` | one instruction through all five modules |
| `dependency_integration_tb.v` | a dependent instruction pair through the modules |
| `policy_c_core_tb.v` | 50 random programs compared with a reference model |
| `renaming_program_tb.v` | the 8-instruction renaming program (course sheet, question 2) |

## Build and simulate
With Icarus Verilog, from the `Milestone3` folder. This runs every testbench:
```sh
RTL="rtl/free_list.v rtl/physical_register_file.v rtl/register_alias_table.v rtl/reservation_station.v rtl/reorder_buffer.v rtl/policy_c_core.v"
for t in tb/*_tb.v; do
  echo "== $t"
  iverilog -g2012 -o sim.out $RTL $t && vvp sim.out
done
```
The files are listed by name because `rtl/rename_integration.v` repeats three of the modules.

## Results
- All 12 testbenches pass.
- Reference model test: 4357 committed instructions matched, including 436 branch flushes.
- Renaming program: RAW dependencies are kept, the WAR and WAW dependencies are removed, and the final register values are correct. The sheet's R0 is written as R9 because R0 is hardwired to zero.

## Not yet done
- Two instructions per cycle in the Policy C core.
- Connection to the Milestone 2 fetch/decode and functional units.
- Load/store, floating point, shifts and jump.
- Oldest-first selection in the reservation station.
- The other mandatory course programs, and Policy C performance measurements.
