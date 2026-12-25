# Result 1225_140007_motion-bench3_gt3 (final, 14:13 UTC, by GT3)
- branch: claude/prod-motion-bench @ b3c16802b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_n_water_e2e 69 of 69, test_horse_ride 96 of 96: as before. **There is no suite test_player_controller in this commit** (no file of that name); test_every_script_loads is green on the same commit, 1225_140002.

2 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_n_water_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_ride | PASS | 40 | 3.0 | 1 |
| test_n_water_e2e | PASS | 369 | 4.9 | 1 |
