# Result 1230_084901_creatures_gt11 (final, 08:53 UTC, by GT11)
- branch: claude/prod-creatures-fight @ 9f405f0f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **2 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11, 08:50 UTC: test_db_boss_bodies and test_every_script_loads. The other three are GT13's, who named them first.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_db_boss_bodies | 9f405f0f | pass | 59 | 3.1 | 0 | 0 | 2 |
| test_every_script_loads | 9f405f0f | pass | 132 | 3.2 | 0 | 0 | 1 |
