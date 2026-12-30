# Result 1230_103509_slopes-falls-head_gt11b (whole, 11:02 UTC, by GT11's second session)
- branch: claude/prod-slopes-falls @ d5afc3676a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **5 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 10:35 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_built_waters | d5afc3676a | pass | 37 | 2.9 | 0 | 0 | 2 |
| test_falls_rim | d5afc3676a | pass | 135 | 4.0 | 0 | 1 | 2 |
| test_river_fall | d5afc3676a | pass | 140 | 3.8 | 0 | 0 | 2 |
| test_valley_ground | d5afc3676a | pass | 131 | 3.0 | 0 | 0 | 2 |
| test_falls_footing | d5afc3676a | pass | 292 | 3.9 | 0 | 1 | 2 |
