
# Milestone 2 – Dual-Issue Pipeline Verification

## 1. Dual Issue Unit

### Objective
Verify that the processor can issue two instructions in the same cycle when there are no data hazards or resource conflicts.

The unit also prevents simultaneous issue when RAW, WAR, WAW hazards or resource conflicts occur.

### Test Scenarios

The testbench (`tb_dual_issue_unit.v`) verifies the following cases:

| Test | Expected Behavior |
|---|---|
| Both instructions valid, no hazards | Both instructions issue |
| RAW hazard | Only instruction 1 issues |
| WAR hazard | Only instruction 1 issues |
| WAW hazard | Only instruction 1 issues |
| Second resource unavailable | Only instruction 1 issues |
| Only instruction 1 valid | Instruction 1 issues |
| Only instruction 2 valid | Instruction 2 issues |
| Neither instruction valid | No instruction issues |
| First resource unavailable | Neither instruction issues |

### Simulation Results

All 10 test cases passed in ModelSim.

**Verification checks:**
- Correct issue signals for valid instructions.
- Prevention of simultaneous issue when hazards exist.
- Prevention of issue when required resources are unavailable.
- Correct behavior when only one instruction is valid.

### Files
- `dual_issue_unit.v` – Dual issue logic.
- `tb_dual_issue_unit.v` – Dual issue testbench.

### Simulation Evidence

**Transcript:**

![Dual Issue Transcript](<./evidence/Screenshot 2026-12-27 150024.png>)

**Waveform:**

![Dual Issue Waveform](<./evidence/Screenshot 2026-12-27 150547.png>)


---

## 2. Completion Policy

### Objective
Verify that the completion policy supports both in-order and out-of-order instruction completion.

### Test Scenarios

The testbench (`tb_completion_policy.v`) verifies four scenarios:

| Test | Configuration | Expected Behavior |
|---|---|---|
| Policy A | Two instructions, latency 3 and 1 | Slot 0 completes before slot 1 |
| Policy B | Two instructions, latency 3 and 1 | Slot 1 completes before slot 0 |
| Policy A Single | Only slot 0 is valid | Only slot 0 completes |
| Policy B Single | Only slot 0 is valid | Only slot 0 completes |

### Simulation Results

All four test scenarios passed in ModelSim.

| Test | Result |
|---|---|
| Policy A | PASS |
| Policy B | PASS |
| Policy A Single | PASS |
| Policy B Single | PASS |
| **Total** | **4/4 PASS** |

### Key Observations

- **Policy A:** Enforces in-order completion. Slot 1 waits until slot 0 completes, even when slot 1 has a shorter execution latency.
- **Policy B:** Allows out-of-order completion. Slot 1 completes first when its execution latency is shorter.
- Unused slots do not generate completion signals.
- Each instruction generates exactly one completion pulse.

### Files
- `completion_policy.v` – Completion policy implementation.
- `tb_completion_policy.v` – Completion policy testbench.

### Simulation Evidence

**Transcript:**

<table>
  <tr>
    <td align="center">
      <img src="./evidence/Screenshot 2026-12-27 151936.png" width="100%"> 
    </td>
    <td align="center">
      <img src="./evidence/Screenshot 2026-12-27 151946.png" width="100%">
    </td>
  </tr>
</table>

**Waveform:**

![Completion Policy Waveform](<./evidence/Screenshot 2026-12-27 151650.png>)

