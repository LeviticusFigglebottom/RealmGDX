# Result 1224_214316_weapons_gt3 (part, 1 to come, 22:01 UTC, by GT3)
- branch: claude/prod-weapons-sight @ c8cd54c0e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

All four suites run on c8cd54c0, as asked. (The claim said 030323e5 for some minutes: that is its parent, asked for test_lock_sight alone in 1224_214431, where it is meant to be red.)

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_camera_lock_mouse | PASS | 49 | 2.4 | 2 |
| test_every_script_loads | PASS | 177 | 2.4 | 2 |
| test_ws8c_lurk_lock | PASS | 74 | 2.8 | 3 |
