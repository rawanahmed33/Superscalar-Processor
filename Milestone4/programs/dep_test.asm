ADDI R1, R0, 4        # R1 = 4
ADDI R2, R0, 6        # R2 = 6  (independent)
ADD  R3, R1, R2       # R3 = 10 (RAW R1,R2)
FADD F1, F2, F3       # F1 = 3.0 (RAW F2,F3)
FMUL F4, F1, F2       # F4 = 3.0 (RAW F1)
ADD  R4, R3, R1       # R4 = 14 (RAW R3,R1)
FADD F5, F4, F3       # F5 = 5.0 (RAW F4,F3)
SUB  R5, R4, R2       # R5 = 8  (RAW R4,R2)
FMUL F6, F5, F2       # F6 = 5.0 (RAW F5)
ADD  R6, R5, R3       # R6 = 18 (RAW R5,R3)
SW   R6, 0(R0)        # MEM[0] = 18 (RAW R6)
HALT