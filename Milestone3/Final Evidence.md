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

## Results and evidence (Policy C core)

Simulator: ModelSim (Intel FPGA edition). All commands are run from the `Milestone3` folder.

| Test | Testbench | Result |
|---|---|---|
| Renaming program | `renaming_program_tb.v` | Passed |
| Random programs against a reference model | `policy_c_core_tb.v` | Passed |
| Reorder buffer | `reorder_buffer_tb.v` | Passed |
| Reservation station | `reservation_station_tb.v` | Passed |
| Flush recovery | `flush_recovery_tb.v` | Passed |

Compile once before running the tests:

```tcl
vlib work
vlog -sv rtl/free_list.v rtl/physical_register_file.v rtl/register_alias_table.v rtl/reservation_station.v rtl/reorder_buffer.v rtl/policy_c_core.v tb/renaming_program_tb.v tb/policy_c_core_tb.v tb/reorder_buffer_tb.v tb/reservation_station_tb.v tb/flush_recovery_tb.v
```

### 1. Register renaming program

The 8-instruction program from the course sheet (question 2). R0 is hardwired to zero in this processor, so the sheet's R0 is written as R9.

```tcl
vsim -voptargs=+acc work.renaming_program_tb
run -all
```

![Renaming transcript](policy_c_images/renaming_transcript.png)

![Renaming program waveform](policy_c_images/renaming_wave.png)

- R7 receives two different physical registers (P33 and P5), which removes the WAW dependency.
- Instruction 3 still reads the older R7 (P33), which removes the WAR dependency.
- RAW dependencies are kept.
- Results commit in program order. Commit pauses while the multiply is still executing.

### 2. Reference model test

50 random programs run on the core. Each committed instruction is compared with a sequential reference model: 4357 instructions matched, including 436 branch flushes.

```tcl
vsim -voptargs=+acc work.policy_c_core_tb
run -all
```

![Reference transcript](policy_c_images/reference_transcript.png)

![Branch flush waveform](policy_c_images/reference_flush_wave.png)

After a taken branch commits, `flush` goes high, dispatch stops and the PC returns to the branch target (7, then 10). `redirect_pc` is meaningful only while `flush` is high.

### 3. Reorder buffer

```tcl
vsim -voptargs=+acc work.reorder_buffer_tb
run -all
```

![Reorder buffer transcript](policy_c_images/rob_transcript.png)

![Reorder buffer waveform](policy_c_images/rob_wave.png)

Entry 1 completes before entry 0, but entry 0 commits first. Allocation stops when all eight entries are in use and resumes after a commit.

### 4. Reservation station

```tcl
vsim -voptargs=+acc work.reservation_station_tb
run -all
```

![Reservation station transcript](policy_c_images/rs_transcript.png)

![Reservation station waveform](policy_c_images/rs_wave.png)

Instructions with ready operands issue. Waiting instructions wake up when their tags are broadcast. A new instruction is rejected while the station is full. Some message text is cut off because the testbench's message field is short.

### 5. Flush recovery

```tcl
vsim -voptargs=+acc work.rob_flush_recovery_tb
run -all
```

![Flush transcript](policy_c_images/flush_transcript.png)

![Flush recovery waveform](policy_c_images/flush_wave.png)

Flush empties the reorder buffer and resets its pointers. New instructions then complete and commit normally.

## Final processor
`rtl/final_cpu .v` and `tb/final_cpu_tb .v`, added by the team leader, select Policy A, B or C and use the Milestone 2 units. That processor has its own out-of-order core: it shares the alias table, free list and physical register file, but not `policy_c_core.v`, `reservation_station.v` or `reorder_buffer.v`. Its build is not covered by the commands above.

## Limitations of `policy_c_core.v`
- It renames one instruction per cycle.
- It has no load/store, floating point, shifts or jump.
- The reservation station picks by slot number, not oldest first.
