ECE447 Milestone 2 - Member 3 testbenches

Copy the five .v files into Milestone2/tb/ (do not overwrite teammates' tests
without coordinating). Compile the matching RTL and each testbench in ModelSim.
Simulate each testbench as the top, add waves and run -all.

dependency_checker_tb: 13 hazard cases.
resource_checker_tb: 15 resource allocation cases (updated checker).
fp_alu_tb: 16 binary32 cases (updated simplified FP ALU).
register_file_dual_tb: 8 register file scenarios.
superscalar_cpu_tb: shared integration test for Policies A and B.

The CPU integration test is the same previously supplied mixed program.
It depends on the updated M2 pair-based processor and completion controller,
and is not a replacement for the full benchmark suite. Member 2 can run it too.

The tests are self-checking and produce VCD files. They are not claimed
to have passed until actually run with the team's latest RTL.
