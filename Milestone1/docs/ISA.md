# ISA subset

32-bit fixed-width instructions; separate instruction and data memories; integer register file R0–R31 with R0 hardwired to zero.

| Instruction | Encoding / operation |
|---|---|
| ADD rd,rs,rt | opcode 0, funct 0x20; rd = rs + rt |
| SUB rd,rs,rt | opcode 0, funct 0x22; rd = rs - rt |
| AND/OR/XOR | opcode 0, funct 0x24/0x25/0x26 |
| ADDI rt,rs,imm | opcode 0x08; rt = rs + sign-extended imm |
| LW rt,imm(rs) | opcode 0x23 |
| SW rt,imm(rs) | opcode 0x2B |
| BEQ rs,rt,off | opcode 0x04; branch if equal |
| HALT | opcode 0x3F |

This table is the agreed starter subset. Add any required branch/jump or FP encodings consistently to the decoder and documentation.
