# Result 1224_214316_weapons_gt3 (final, 22:06 UTC, by GT3)
- branch: claude/prod-weapons-sight @ c8cd54c0e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**All four suites are green on c8cd54c0, and the cure is proved by its own test: test_lock_sight is 13 of 14 on the parent 030323e5 (a foe behind a wall is taken as the locked one falls; 1224_214431) and whole here.**

4 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_camera_lock_mouse | PASS | 49 | 2.4 | 2 |
| test_every_script_loads | PASS | 177 | 2.4 | 2 |
| test_lock_sight | PASS | 590 | 3.0 | 2 |
| test_ws8c_lurk_lock | PASS | 74 | 2.8 | 3 |
