# Result 1230_200417_creatures_gt11 (part, 2 to come, 20:18 UTC, by GT11)
- branch: claude/prod-creatures-queen @ 5b45e3f8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **2 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 20:06 UTC: test_every_script_loads, test_person_acts, test_person_foe, test_db_lord_sluice.** What is not named here is free.

Still to come: test_db_lord_sluice, test_person_foe

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | 5b45e3f8 | pass | 144 | 3.1 | 0 | 0 | 2 |
| test_person_acts [--fixed-fps 60] | 5b45e3f8 | pass | 37 | 3.1 | 0 | 0 | 2 |
