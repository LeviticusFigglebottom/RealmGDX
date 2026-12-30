# Result 1230_135706_creatures_gt11 (part, 1 to come, 14:03 UTC, by GT11)
- branch: claude/prod-creatures-b13 @ a7e889b9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **3 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 13:59 UTC: all four suites.**

Still to come: test_creatures

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_beast_warns | a7e889b9 | pass | 37 | 3.2 | 0 | 0 | 2 |
| test_wild_monsters | a7e889b9 | pass | 75 | 3.2 | 0 | 0 | 2 |
| test_every_script_loads | a7e889b9 | pass | 142 | 3.2 | 0 | 0 | 2 |
