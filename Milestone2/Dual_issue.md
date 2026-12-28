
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

![Dual Issue Transcript](<./screenshots/Screenshot 2026-12-27 150024.png>)

**Waveform:**

![Dual Issue Waveform](<./screenshots/Screenshot 2026-12-27 150547.png>)


---

## 2. Completion Policy

### Objective

Verify that the completion policy supports both in-order and out-of-order instruction completion.

- **Policy A:** Enforces in-order completion.
- **Policy B:** Allows independent, out-of-order completion based on instruction execution latency.

### Test Scenarios

The testbench (`tb_completion_policy.v`) verifies the following 10 scenarios:

| Test | Configuration | Expected Behavior |
|---|---|---|
| Policy A: Older Slower | Latency 3 and 1 | Older instruction must complete first |
| Policy B: Younger Faster | Latency 3 and 1 | Younger instruction completes first |
| Policy A: Equal Latency | Latency 3 and 3 | Both instructions complete together |
| Policy B: Equal Latency | Latency 3 and 3 | Both instructions complete together |
| Policy A: Older Faster | Latency 1 and 3 | Older instruction completes first |
| Policy B: Older Faster | Latency 1 and 3 | Older instruction completes first |
| Policy A: Zero Latency | Latency 0 and 0 | Both instructions complete together |
| Policy B: Zero Latency | Latency 0 and 0 | Both instructions complete together |
| Policy A: Single Slot | Only slot 0 valid | Only slot 0 completes |
| Policy B: Single Slot | Only slot 0 valid | Only slot 0 completes |

### Simulation Results

All 10 testbench checks passed in ModelSim.

| Test | Result |
|---|---|
| Policy A: Older Slower | PASS* |
| Policy B: Younger Faster | PASS |
| Policy A: Equal Latency | PASS |
| Policy B: Equal Latency | PASS |
| Policy A: Older Faster | PASS |
| Policy B: Older Faster | PASS |
| Policy A: Zero Latency | PASS |
| Policy B: Zero Latency | PASS |
| Policy A: Single Slot | PASS |
| Policy B: Single Slot | PASS |
| **Total** | **10/10 PASS** |


### Key Observations

- **Policy A:** The younger instruction must wait until the older instruction completes, regardless of its execution latency.
- **Policy B:** Instructions can complete independently according to their execution latencies.
- Equal execution latencies can result in simultaneous completion.
- Zero latency inputs are treated as a minimum one-cycle execution latency by the implementation.
- Unused slots do not generate completion signals.
- Each instruction generates exactly one completion pulse.

### Files

- `completion_policy.v` – Completion policy implementation.
- `tb_completion_policy.v` – Completion policy testbench.

### Simulation Evidence

**Transcript:**

### Simulation Evidence

**Transcript and Waveform Screenshots:**

<table>
  <tr>
    <td align="center">
      <img src="./screenshots/Screenshot 2026-12-28 141144.png" width="100%">
      <br>Policy A – Older Slower & Policy B – Younger Faster
    </td>
    <td align="center">
      <img src="./screenshots/Screenshot 2026-12-28 141154.png" width="100%">
      <br>Equal Latency Tests
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="./screenshots/Screenshot 2026-12-28 141206.png" width="100%">
      <br>Older Faster Tests
    </td>
    <td align="center">
      <img src="./screenshots/Screenshot 2026-12-28 141129.png" width="100%">
      <br>Zero Latency
    </td>
  </tr>
  <tr>
    <td colspan="2" align="center">
      <img src="./screenshots/Screenshot 2026-12-28 141117.png" width="70%">
      <br>Single Slot Tests
    </td>
  </tr>
</table>

**Waveform:**

![Completion Policy Waveform](<./screenshots/Screenshot 2026-12-28 140750.png>)
