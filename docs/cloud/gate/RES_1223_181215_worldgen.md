# Result 1223_181215_worldgen (part, 2 to come, 18:42 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 200a955b7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

4 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_home_land, test_kept_ground, test_z_belorgard_fit

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 142 | 2.2 | 3 |
| test_home_land | PASS | 1216 | 3.9 | 2 |
| test_kept_ground | PASS | 371 | 3.7 | 2 |
| test_z_belorgard_fit | PASS | 1038 | 3.3 | 3 |
