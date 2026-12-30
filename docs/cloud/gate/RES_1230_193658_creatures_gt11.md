# Result 1230_193658_creatures_gt11 (part, 1 to come, 19:46 UTC, by GT11)
- branch: claude/prod-creatures-oneturn @ 765494a0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **4 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 19:39 UTC: test_creature_model_turns, test_creature_voices, test_wild_monsters, test_every_script_loads, test_creatures.** What is not named here is free.

Still to come: test_creatures

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_creature_model_turns | 765494a0 | pass | 47 | 3.4 | 0 | 0 | 2 |
| test_creature_voices | 765494a0 | pass | 106 | 4.4 | 0 | 1 | 2 |
| test_wild_monsters | 765494a0 | pass | 73 | 3.3 | 0 | 0 | 2 |
| test_every_script_loads | 765494a0 | pass | 107 | 3.1 | 0 | 0 | 2 |
