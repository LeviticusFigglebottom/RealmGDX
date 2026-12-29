# Result 1229_165336_weapons_gt3 (part, 4 to come, 17:07 UTC, by GT3)
- branch: claude/prod-weapons-r29 @ 84ea5c1b7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_blood.again, test_camera_lock_mouse, test_every_script_loads, test_swing_contact.** Whoever takes one of these: name it in your RES file, and it leaves this list.

First runs void (my own mistake: the tree was not imported again after it was moved, so the new class TradeWeapons was unknown); all rows below are from a fresh import.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_blood | **red** | 50 | 3.2 | 2 |
| test_combat_rules | PASS | 47 | 3.2 | 2 |
| test_wind_mercy_lock | PASS | 103 | 3.2 | 2 |

test_blood:
```
  FAIL BL2: 27 squares lie on the ground, 27 of them off it or off the grid (the first at (0.0, 0.0, 0.0), the ground 0.000)
  FAIL BL7: his blade had 0.22 of it; in the water it is gone, from him too (0 blades, 1 bodies)
```
