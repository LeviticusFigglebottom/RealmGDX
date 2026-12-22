# Request 1222_173755_dungeons
- lane: dungeons
- branch: claude/fix-foes-come
- commit: 44db9e7ec56096d94a9d81db86d10082662b4b8a
- suites: test_vault_fight 10 times on this commit; then 10 times on this commit with claude/prod-perf-typed-4 (fe292ea9b) merged in locally. For each set report how many runs print the engine error 'slot >= slot_max' (lock_on_targeter.gd:93), with its full lines. Same number of jobs beside it in both sets.
