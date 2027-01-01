# Result 0101_115840_sk-after-d_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_n_week_e2e, test_valley_memory_journey, test_n_month_e2e, test_n_hunt_e2e, 12:01 UTC. **What is not named here is free.**

**What had not begun on c3bf45a3 runs on 070e4a28, as 0101_135755 asks.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_week_e2e | 070e4a28 | pass | 614 | 6.0 | 0 |
| test_valley_memory_journey [--fixed-fps 60] | 070e4a28 | pass | 486 | 5.6 | 0 |
| test_n_month_e2e [--fixed-fps 60] | 070e4a28 | **FAIL** rc=1 | 564 | 6.2 | 0 |
| test_n_hunt_e2e [--fixed-fps 60] | c3bf45a3 | pass | 185 | 5.5 | 0 |

**test_n_month_e2e [--fixed-fps 60]** @ 070e4a28 (rc=1, 564 s)
```
  [FAIL] MO04 :: the work neither dries up nor runs away -- first ten days 701, last ten 1501 (wages of 169 taken off)
```
