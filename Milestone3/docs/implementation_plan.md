# Recommended integration order
1. Verify free-list allocate/free behavior and RAT lookup/update independently.
2. Verify PRF ready bits and values.
3. Verify reservation-station insertion, wakeup, and issue selection.
4. Verify ROB out-of-order completion and in-order commit.
5. Add ROB IDs and physical destination tags to each issued instruction.
6. On rename: read source mappings, allocate a new physical destination, save the previous mapping in the ROB, then update the RAT.
7. On commit: update architectural state and return the previous physical destination to the free list.
8. Add branch misprediction recovery: flush younger ROB/RS entries, restore a committed/speculative rename map (checkpoint or undo log), and reclaim squashed physical registers.
9. Integrate the Milestone 2 ALUs/LSU and run the course's 8-instruction renaming test plus golden-model checks.

Do not free a physical register at execution completion. Free the overwritten old physical register only when the writing instruction commits, and handle the special case where the destination is architectural register zero.
