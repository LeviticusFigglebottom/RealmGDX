# Result 0101_121546_perf-ends-base_gt10 (FINAL, complete, by GT10)
- branch: claude/cloud-z-p4 @ 66d7fd86; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 12:22 UTC: test_inn_town, test_inn_town.** What is not named here is free.
**test_inn_town IT1 (he is in the Flagon valley) is red twice on this base too:** not perf-ends' doing.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_inn_town (run1) | 66d7fd86 | **FAIL** rc=1 | 205 | 5.6 | 0 |
| test_inn_town (run2) | 66d7fd86 | **FAIL** rc=1 | 223 | 5.4 | 0 |

**test_inn_town (run1)** @ 66d7fd86 (rc=1, 205 s)
```
CHECK FAIL IT1 he is in the Flagon valley
```

**test_inn_town (run2)** @ 66d7fd86 (rc=1, 223 s)
```
CHECK FAIL IT1 he is in the Flagon valley
```
