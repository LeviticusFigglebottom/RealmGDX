# Result 1225_025508_weapons_gt3 (part, 1 to come, 03:21 UTC, by GT3)
- branch: claude/prod-weapons-near @ 082be607d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_overhaul_p6b_live_combat.** Whoever takes one of these: name it in your RES file, and it leaves this list.

test_p6b_live_combat is test_overhaul_p6b_live_combat in the tree; that one runs. Suites whose head asks for it run with --fixed-fps 60 (throwing, saddle_fight).

test_we_fire_journey and test_overhaul_p6b_live_combat ran on 88aa88190 (the same shooting code, with claude/pc-country-on merged in); the others on 082be607d.

6 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_shot_as_drawn, test_throwing, test_we_fire_journey

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_projectile_aim | PASS | 38 | 2.5 | 2 |
| test_saddle_fight | PASS | 70 | 2.5 | 2 |
| test_shot_as_drawn | PASS | 311 | 3.9 | 2 |
| test_throwing | PASS | 158 | 3.8 | 1 |
| test_we_fire_journey | PASS | 212 | 3.8 | 2 |
| test_we_wind_shot | PASS | 40 | 2.5 | 2 |
