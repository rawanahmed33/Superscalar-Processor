# Basic directed test ideas

1. ADD/SUB result check.
2. AND/OR/XOR result check.
3. ADDI with positive and negative immediates.
4. Store then load the same word.
5. ALU RAW dependency on the immediately preceding instruction.
6. RAW dependency requiring MEM/WB forwarding.
7. Load-use dependency requiring a stall.
8. Taken and not-taken BEQ.
9. Verify writes to R0 are ignored.
10. HALT stops instruction progress.
