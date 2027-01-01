# Result 0101_101701_perf-ends_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-perf-ends-p4 @ 072f5179; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 9

**Taken by GT9, 10:17 UTC: test_every_script_loads, test_first_page, test_launcher, test_release_readiness.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 072f5179 | pass | 100 | 3.7 | 0 |
| test_first_page | 072f5179 | **FAIL** rc=1 | 102 | 3.9 | 0 |
| test_launcher [--fixed-fps 60] | 072f5179 | pass | 247 | 7.4 | 0 |

**test_first_page** @ 072f5179 (rc=1, 102 s)
```
FAIL F7: told to end while it reads: exit code 134 after 50262 ms
```
