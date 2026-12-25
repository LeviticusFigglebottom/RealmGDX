# Result 1225_091335_weapons_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-weapons-watch @ 1a44d5f3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_shot_as_drawn, test_camera_lock_mouse, test_open_shoulder, test_every_script_loads, 09:15 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_shot_as_drawn | 1a44d5f3 | **FAIL** rc=1 | 297 | 4.6 | 0 |
| test_camera_lock_mouse | 1a44d5f3 | pass | 54 | 3.1 | 0 |

**test_shot_as_drawn** @ 1a44d5f3 (rc=1, 297 s)
```
  [FAIL] AS2 walking to his right: the arrow is at most 0.1 degrees off its way in 57 ticks of the draw (7 after a leap of the mark let off), 8.3 at the loose
```
