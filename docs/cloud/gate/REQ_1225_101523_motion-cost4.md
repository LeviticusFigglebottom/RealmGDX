# Request 1225_101523_motion-cost4
- lane: motion-cost4
- branch: claude/prod-motion-ride
- commit: 43c5316612acf84e5ad1393f3e26bd44f1487e89
- suites: test_horse_ride
- note: urgent for batch 9, a cost and not a verdict. test_horse_ride ALONE on its machine, twelve runs one after the other, by turns on e6a20152c and 43c5316612acf84e5ad1393f3e26bd44f1487e89 (6 each, about 45 s a run): only the PERF line of each ('a ridden tick costs ... us') with its commit. Four runs of test_valley_mounts were too noisy to tell (231/289 against 239/350).
