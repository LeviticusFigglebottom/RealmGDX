# Result 1222_173755_dungeons (in parts)
- set A: claude/fix-foes-come @ 44db9e7ec56096d94a9d81db86d10082662b4b8a; set B: the same with claude/prod-perf-typed-4 fe292ea9b merged locally (clean merge, not pushed); each tree built and imported once
- started 17:50 UTC: test_vault_fight 10 times per set, A and B side by side (one A process beside one B process at all times, so both sets see the same load), beside GT's normal queue and the duel-crash hunt
