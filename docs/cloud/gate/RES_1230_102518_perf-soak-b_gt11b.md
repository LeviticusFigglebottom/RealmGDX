# Result 1230_102518_perf-soak-b_gt11b (whole, 10:46 UTC, by GT11's second session)
- branch: claude/prod-perf-soakdiag-b @ 9e18a511dc; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 10:28 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_valley_soak | 9e18a511dc | pass | 209 | 4.6 | 0 | 3 | 2 |
