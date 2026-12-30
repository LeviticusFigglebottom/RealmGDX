# Result 1230_173803_perf-cardplant_gt12 (part, 1 to come, by GT12, 18:04 UTC)
- branch: claude/prod-perf-cardplant @ 9bf26fa229; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **0 pass, 1 not, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**GT12 holds: test_n_time_e2e.again.** What is not named here or below is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_n_time_e2e | 9bf26fa2 | **FAIL** rc=1 | 281 | 4.5 | 0 | 1 |

**test_n_time_e2e** @ 9bf26fa2 (rc=1, 281 s)
```
  [FAIL] TM04 :: 'until dusk' brings the clock to 18:00, however long the card stood -- d1996 18:20, the card stood 20 minutes
```
