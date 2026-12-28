# Instruction set architecture

32-bit fixed-length, MIPS-like. Byte addresses, word-aligned loads and stores. Separate instruction and data memories (256 words each).

## Register conventions
- R0-R31: 32-bit integer registers. R0 always reads 0 and ignores writes.
- R1-R31: general purpose.
- Floating-point operands use R0-R31 (unified register file).
- PC: byte address, starts at 0.

## Formats
- R: opcode[31:26] rs[25:21] rt[20:16] rd[15:11] shamt[10:6] funct[5:0]
- I: opcode[31:26] rs[25:21] rt[20:16] imm[15:0]
- J: opcode[31:26] target[25:0]

## Implemented in the scalar core
| Instruction | Opcode | Funct | Operation |
|---|---|---|---|
| ADD rd,rs,rt | 0x00 | 0x20 | rd = rs + rt |
| SUB rd,rs,rt | 0x00 | 0x22 | rd = rs - rt |
| AND rd,rs,rt | 0x00 | 0x24 | rd = rs AND rt |
| OR rd,rs,rt | 0x00 | 0x25 | rd = rs OR rt |
| XOR rd,rs,rt | 0x00 | 0x26 | rd = rs XOR rt |
| ADDI rt,rs,imm | 0x08 | - | rt = rs + sign-extended imm |
| LW rt,imm(rs) | 0x23 | - | rt = mem[rs + imm] |
| SW rt,imm(rs) | 0x2B | - | mem[rs + imm] = rt |
| BEQ rs,rt,off | 0x04 | - | if rs = rt, PC = PC + 4 + off*4 |
| NOP | 0x00 | 0x00 | all-zero word |
| HALT | 0x3F | - | stop the processor |

## Defined, not yet implemented
| Instruction | Opcode | Funct |
|---|---|---|
| SLL rd,rt,shamt | 0x00 | 0x00 (nonzero word) |
| SRL rd,rt,shamt | 0x00 | 0x02 |
| MUL rd,rs,rt | 0x00 | 0x18 |
| J target | 0x02 | - |
| FADD fd,fs,ft | 0x11 | 0x00 |
| FMUL fd,fs,ft | 0x11 | 0x02 |
This table is the agreed starter subset. Add any required branch/jump or FP encodings consistently to the decoder and documentation.
