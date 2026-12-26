# Cross-milestone integration checklist

- Freeze the ISA and register conventions before integrating milestones.
- Keep instruction/data memory behavior consistent across policies.
- Define instruction metadata: opcode, source/destination registers, writes-destination, unit type, immediate, PC and valid bit.
- Use a common functional-unit result interface.
- Ensure no architectural register is updated by a younger instruction before older instructions where precise commit is required.
- Reset all valid bits, queues and pipeline state.
- Add assertions for queue full/empty, no double allocation, no duplicate commit and no write to architectural R0.
- Record simulator version, commands, test names and results.
