ADDI R1, R0, 0        # i = 0
ADDI R2, R0, 28       # end = 7*4
loop:
LW   R3, 0(R1)        # a[i]
LW   R4, 4(R1)        # a[i+1]
SUB  R5, R4, R3       # d = a[i+1] - a[i]
BGEZ R5, noswap       # if d >= 0 -> no swap
SW   R4, 0(R1)
SW   R3, 4(R1)
noswap:
ADDI R1, R1, 4
BNE  R1, R2, loop
HALT