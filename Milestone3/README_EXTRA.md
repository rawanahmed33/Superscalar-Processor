# Milestone 3 integration reminder

The included RTL blocks implement pieces of register renaming and out-of-order scheduling. For the final Policy C processor, connect them to dual dispatch and the Milestone 2 execution units. Use a ROB to commit in order, free old physical destinations only after commit, and recover mappings on flush/branch misprediction. Demonstrate that WAR/WAW are eliminated after renaming while RAW remains a true dependency.
