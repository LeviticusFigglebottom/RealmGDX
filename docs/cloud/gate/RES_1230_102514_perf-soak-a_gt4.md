# Result 1230_102514_perf-soak-a_gt4 (final)
- branch: claude/prod-perf-soakdiag-a; run on 0c933291; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

Step a is GT4's and starts within minutes; it was kept back by batch 11's join. **The other steps already bracket it:** b (9e18a511dc) green at GT11b, c (1b7c3688) red twice, once alone, and d (825c4af5) red, both at GT11. So what broke the soak lies between b and c.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_valley_soak | - | PASS | 413 | 4.5 | 0 | 1427 | 0c933291 |
