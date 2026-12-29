ADDI R1, R0, 1        # R1 = 1
ADDI R2, R0, 2        # R2 = 2
ADD  R3, R1, R2       # R3 = 3
ADDI R1, R0, 5        # WAW R1, WAR instr 3
ADD  R4, R1, R2       # R4 = 7  (RAW new R1)
ADDI R2, R0, 7        # WAW R2, WAR instr 5
ADD  R5, R1, R2       # R5 = 12 (RAW new R2)
HALT