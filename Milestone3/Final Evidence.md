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

```text
# I1: R5 <- R1, #3   becomes  P32 <- P1, #3
# I2: R7 <- R5, #1   becomes  P33 <- P32, #1
# I3: R8 <- R9, R7    becomes  P34 <- P9, P33
# I4: R7 <- R3, #2   becomes  P5 <- P3, #2
# I5: R11 <- R1, #7   becomes  P7 <- P1, #7
# I6: R12 <- R11, R10    becomes  P8 <- P7, P10
# I7: R6 <- R12, R7    becomes  P35 <- P8, P5
# I8: R9 <- R2, #66   becomes  P36 <- P2, #66
# PASS: all 8 instructions committed
# PASS: RAW dependencies are kept
# PASS: WAW on R7 (I2, I4) removed
# PASS: WAR on R7 (I3, I4) removed
# PASS: WAR on R0/R9 (I3, I8) removed
# PASS: final register values are correct
# RENAMING PROGRAM TEST PASSED
# ** Note: $finish    : tb/renaming_program_tb.v(84)
#    Time: 420 ns  Iteration: 1  Instance: /renaming_program_tb
```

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

```text
# Programs: 50  instructions checked: 4357
# Branch flushes: 436  results finished before an older one: 4365
# PASS: all commits match the reference model
# ** Note: $finish    : tb/policy_c_core_tb.v(108)
#    Time: 77640 ns  Iteration: 1  Instance: /policy_c_core_tb
```

![Branch flush waveform](policy_c_images/reference_flush_wave.png)

After a taken branch commits, `flush` goes high, dispatch stops and the PC returns to the branch target (7, then 10). `redirect_pc` is meaningful only while `flush` is high.

### 3. Reorder buffer

```tcl
vsim -voptargs=+acc work.reorder_buffer_tb
run -all
```

```text
# Starting ROB tests...
# PASS: Reset initializes ROB correctly
# PASS: First allocation advances tail to entry 1
# PASS: Second allocation advances tail to entry 2
# PASS: Younger instruction cannot commit before older instruction
# PASS: Older instruction becomes ready to commit with correct data
# PASS: Younger instruction commits second with correct data
# PASS: ROB becomes empty after both commits
# PASS: ROB becomes full after eight allocations
# PASS: Allocation is rejected when ROB is full
# PASS: Completed head entry becomes ready to commit
# PASS: Commit frees an entry and allows allocation
# PASS: Tail advances correctly after reallocation
# PASS: New instruction cannot commit before completion
# --------------------------------
# ALL TESTS PASSED. Errors: 0
# ** Note: $finish    : tb/reorder_buffer_tb.v(194)
#    Time: 206 ns  Iteration: 0  Instance: /reorder_buffer_tb
```

![Reorder buffer waveform](policy_c_images/rob_wave.png)

Entry 1 completes before entry 0, but entry 0 commits first. Allocation stops when all eight entries are in use and resumes after a commit.

### 4. Reservation station

```tcl
vsim -voptargs=+acc work.reservation_station_tb
run -all
```

```text
# Starting Reservation Station tests...
# PASS: Reset clears the station
# PASS: erands are accepted at insertion
# PASS: Issued instruction is removed
# PASS: truction waits for both operands
# PASS: n still waits for second operand
# PASS: broadcasts wake up both operands
# PASS: dy instruction is selected first
# PASS: tion is selected after the first
# PASS: comes full after four insertions
# PASS: ejected when the station is full
# PASS: ng entry 1 makes space available
# PASS: n is inserted into cleared entry
# PASS: can be issued from cleared entry
# PASS:  all reservation station entries
# --------------------------------
# ALL TESTS PASSED. Errors: 0
# ** Note: $finish    : tb/reservation_station_tb.v(241)
#    Time: 207 ns  Iteration: 0  Instance: /reservation_station_tb
```

![Reservation station waveform](policy_c_images/rs_wave.png)

Instructions with ready operands issue. Waiting instructions wake up when their tags are broadcast. A new instruction is rejected while the station is full. Some message text is cut off because the testbench's message field is short.

### 5. Flush recovery

```tcl
vsim -voptargs=+acc work.rob_flush_recovery_tb
run -all
```

```text
# PASS: ROB resets correctly
# PASS: Second allocation receives ID 1
# PASS: Younger entry cannot commit first
# PASS: Older entry commits first
# PASS: Younger entry commits second
# PASS: ROB is empty after both commits
# PASS: Allocation disabled during flush
# PASS: Commit disabled during flush
# PASS: ROB is empty after flush
# DEBUG: flush=0, count=0, tail=0, alloc_ready=1,alloc_id=0
# PASS: ROB pointers reset after flush
# PASS: New instruction completes after flush
# PASS: New instruction commits after flush
# --------------------------------
# ALL ROB FLUSH RECOVERY TESTS PASSED!
# ** Note: $finish    : tb/flush_recovery_tb.v(182)
#    Time: 146 ns  Iteration: 0  Instance: /rob_flush_recovery_tb
```

![Flush recovery waveform](policy_c_images/flush_wave.png)

Flush empties the reorder buffer and resets its pointers. New instructions then complete and commit normally.

## Final processor
`rtl/final_cpu .v` and `tb/final_cpu_tb .v`, added by the team leader, select Policy A, B or C and use the Milestone 2 units. That processor has its own out-of-order core: it shares the alias table, free list and physical register file, but not `policy_c_core.v`, `reservation_station.v` or `reorder_buffer.v`. Its build is not covered by the commands above.

## Limitations of `policy_c_core.v`
- It renames one instruction per cycle.
- It has no load/store, floating point, shifts or jump.
- The reservation station picks by slot number, not oldest first.
