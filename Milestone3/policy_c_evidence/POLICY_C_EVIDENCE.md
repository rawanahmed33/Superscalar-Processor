# Policy C (Out-of-Order) – Simulation Evidence

Simulator: ModelSim (Intel FPGA edition). All commands are run from the `Milestone3` folder.

## Summary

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

## 1. Register renaming program

The 8-instruction program from the course sheet (question 2). R0 is hardwired to zero in this processor, so the sheet's R0 is written as R9.

```tcl
vsim -voptargs=+acc work.renaming_program_tb
run -all
```

![Renaming program transcript](policy_c_images/renaming_transcript.png)

![Renaming program waveform](policy_c_images/renaming_wave.png)

- R7 receives two different physical registers (P33 and P5), which removes the WAW dependency.
- Instruction 3 still reads the older R7 (P33), which removes the WAR dependency.
- RAW dependencies are kept.
- Results commit in program order. Commit pauses while the multiply is still executing.

## 2. Reference model test

50 random programs run on the core. Each committed instruction is compared with a sequential reference model: 4357 instructions matched, including 436 branch flushes.

```tcl
vsim -voptargs=+acc work.policy_c_core_tb
run -all
```

![Reference model transcript](policy_c_images/reference_transcript.png)

![Branch flush waveform](policy_c_images/reference_flush_wave.png)

After a taken branch commits, `flush` goes high, dispatch stops and the PC returns to the branch target (7, then 10). `redirect_pc` is meaningful only while `flush` is high.

## 3. Reorder buffer

```tcl
vsim -voptargs=+acc work.reorder_buffer_tb
run -all
```

![Reorder buffer transcript](policy_c_images/rob_transcript.png)

![Reorder buffer waveform](policy_c_images/rob_wave.png)

Entry 1 completes before entry 0, but entry 0 commits first. Allocation stops when all eight entries are in use and resumes after a commit.

## 4. Reservation station

```tcl
vsim -voptargs=+acc work.reservation_station_tb
run -all
```

![Reservation station transcript](policy_c_images/rs_transcript.png)

![Reservation station waveform](policy_c_images/rs_wave.png)

Instructions with ready operands issue. Waiting instructions wake up when their tags are broadcast. A new instruction is rejected while the station is full. Some message text is cut off because the testbench's message field is short.

## 5. Flush recovery

```tcl
vsim -voptargs=+acc work.rob_flush_recovery_tb
run -all
```

![Flush recovery transcript](policy_c_images/flush_transcript.png)

![Flush recovery waveform](policy_c_images/flush_wave.png)

Flush empties the reorder buffer and resets its pointers. New instructions then complete and commit normally.

## Limitations

- The core renames one instruction per cycle; the project requires two.
- There are no load/store, floating-point, shift or jump instructions.
- The core is not yet connected to the Milestone 2 processor.
