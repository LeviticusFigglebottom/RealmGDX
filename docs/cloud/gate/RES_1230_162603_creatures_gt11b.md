# Result 1230_162603_creatures_gt11b (whole, 17:07 UTC, by GT11's second session)
- branch: claude/prod-creatures-measure @ 5585f6f852; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **2 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 16:26 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_measure_fight_a | 5585f6f852 | pass | 798 | 4.6 | 0 | 0 | 2 |
| test_measure_fight_c | 5585f6f852 | pass | 367 | 4.6 | 0 | 0 | 2 |
