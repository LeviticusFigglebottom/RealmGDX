# Result 1230_120007_creatures_gt11b (part, 1 to come, 12:09 UTC, by GT11's second session)
- branch: claude/prod-creatures-fight @ e1e0c9f05e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **2 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 12:00 UTC: the suites named here; what nobody has named is free.

Still to come: test_wide_bodies

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | e1e0c9f05e | pass | 141 | 3.2 | 0 | 0 | 2 |
| test_roost_beast | e1e0c9f05e | pass | 86 | 3.9 | 0 | 0 | 2 |
