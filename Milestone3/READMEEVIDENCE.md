
# Register Renaming – Testbench Results

## 1. Free List Testbench (`free_list_tb`)

This testbench checks the free list, which tracks the unused physical registers.

**All 8 checks passed:**

1. The first registers allocated are P32 and P33.
2. The next pair allocated is P34 and P35.
3. The free list becomes empty after 32 allocations.
4. P0 is never freed.
5. A freed register (P5) can be allocated again.
6. Registers can be allocated and freed in the same cycle.
7. Reset restores the free list.
8. After a flush, committed allocations remain in use, while uncommitted allocations become free.

### Simulation Results

- `n1` and `n2` show two registers being allocated per cycle.
- `v1` and `v2` go low when the free list is empty.
- Freed registers become available for allocation again.
- After the flush, `n1 = P1` and `n2 = P33`.

---

## 2. Physical Register File Testbench

This testbench checks the physical register file, which stores a value and a ready bit for each of the 64 physical registers.

**All 6 checks passed:**

1. P0 and P5 are ready after reset.
2. P32 and P33 are not ready after reset.
3. A result can be read in the same cycle it arrives.
4. Two results can be stored in one cycle.
5. A reallocated register is marked as not ready, preventing its old value from being used.
6. P0 always stays zero.

### Simulation Results

- `y3` shows P32 becoming ready when its result (`111`) is written.
- When P32 is reallocated, it becomes not ready again.

---

## 3. Register Alias Table Testbench (`register_alias_table`)

This testbench checks the register alias table and its role in mapping architectural registers to physical registers.

**All 6 checks passed:**

1. Renaming the first instruction.
2. Handling a RAW dependency inside an instruction pair.
3. Handling a WAW dependency inside an instruction pair.
4. Ensuring the younger instruction's write takes priority.
5. Restoring the committed mapping after a flush.
6. Ensuring R0 is never renamed.

### Simulation Results

- The second instruction receives P32 from the first instruction through `ps2`.
- After the flush, `ps1` returns from P35 to the committed P32.

---

## 4. Rename Integration Testbench (`rename_integration.v`)

This testbench connects the free list, register alias table, and physical register file to test the complete register-renaming process.

Four instructions were renamed, two per cycle.

**All 8 checks passed:**

- RAW and WAW dependencies were handled correctly.
- Results were written out of order.
- Both versions of R1 kept their own values.
- Old physical registers became free after commit.

The testbench uses simulated execution units and a reorder buffer.

### Simulation Results

- The free list supplies physical registers P32 to P35.
- Signal `wt` shows P34 being written before P32.
- The third instruction's result arrives before the first instruction's result without overwriting it.
- Signals `ce1` and `ce2` commit two instructions at a time.

---

## Overall Results

| Testbench | Checks Passed | Status |
|---|---:|---|
| Free List | 8/8 | PASS |
| Physical Register File | 6/6 | PASS |
| Register Alias Table | 6/6 | PASS |
| Rename Integration | 8/8 | PASS |
| **Total** | **28/28** | **ALL PASSED** |

## Conclusion

All four testbenches completed successfully, with **28 out of 28 checks passing**.

The results verify the correct operation of the free list, physical register file, register alias table, and their integration in the register-renaming process. The combined simulation also confirms that multiple instructions can be renamed per cycle, dependencies are handled correctly, results can be written out of order, and committed mappings are preserved after a flush.
