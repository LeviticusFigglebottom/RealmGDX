# Result 1230_173803_perf-cardplant_gt12 (complete, by GT12, 18:15 UTC)
- branch: claude/prod-perf-cardplant @ 9bf26fa229; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **0 pass, 1 not, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**The planted fault is caught, as asked:** TM04 red (18:20 where 18:00 is wanted, the card stood 20 minutes), every other row green. Without the plant the suite is green (1230_173801_perf-wake14, c82f138771).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_n_time_e2e | 9bf26fa2 | **FAIL** rc=1 | 281 | 4.5 | 0 | 1 |

**test_n_time_e2e** @ 9bf26fa2 (rc=1, 281 s)
```
  [FAIL] TM04 :: 'until dusk' brings the clock to 18:00, however long the card stood -- d1996 18:20, the card stood 20 minutes
```
