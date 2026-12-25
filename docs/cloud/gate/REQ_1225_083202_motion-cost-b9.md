# Request 1225_083202_motion-cost-b9
- lane: motion-cost-b9
- branch: claude/prod-motion-ride
- commit: df0b77614527c7c6c54a61bb3600340d18538fb1
- suites: test_valley_mounts
- note: TICK COST, not a pass or fail. OLD = 66a1a6341ba3c4a7ad0bfc036782889b4a5f5c20 (batch 9 alone), NEW = df0b77614527c7c6c54a61bb3600340d18538fb1 (batch 9 with the ride). On ONE machine with nothing else running beside it, one after the other in the order OLD NEW NEW OLD, run test_valley_mounts and put into the answer the eight PERF lines whole (ridden, idle and live average), each with its commit. Its other rows do not matter here.
