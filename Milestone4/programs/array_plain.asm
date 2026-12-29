ADDI R1, R0, 0
ADDI R2, R0, 256      # 64*4
ADDI R3, R0, 1        # s = 1
loop:
LW   R4, 0(R1)
ADD  R4, R4, R3
SW   R4, 0(R1)
ADDI R1, R1, 4
BNE  R1, R2, loop
HALT