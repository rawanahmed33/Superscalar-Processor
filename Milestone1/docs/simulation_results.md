
# Milestone 1 simulation results

Simulator: Icarus Verilog 12.0 (EDA Playground)
Date: 28 December 2026
Command: iverilog -Wall -g2012 design.sv testbench.sv && vvp a.out

Output:
    ALL TESTS PASSED
    testbench.sv:113: $finish called at 960000 (1ps)

Covered: arithmetic and logic, signed immediates, load/store,
forwarding, load-use stall, taken and not-taken branches,
R0 and HALT.

## Screenshot
![Milestone 1 testbench passing](sim_pass.png)
