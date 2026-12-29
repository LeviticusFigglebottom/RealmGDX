# Result 1229_165336_weapons_gt3 (part, 1 to come, 17:08 UTC, by GT3)
- branch: claude/prod-weapons-r29 @ 84ea5c1b7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads.** Whoever takes one of these: name it in your RES file, and it leaves this list.

First runs void (my own mistake: the tree was not imported again after it was moved, so the new class TradeWeapons was unknown); all rows below are from a fresh import.

test_blood, both reds look like the test's own, not the game's:
- BL2: it reads the squares back from `_stain_mm.get_instance_transform`. Headless, a MultiMesh keeps nothing: in an empty project a transform written at (1, 2, 3) reads back as (0, 0, 0). So "27 of 27 off the grid, the first at (0, 0, 0)" is this box's renderer. Ask what `_lay` puts down (its cells) instead, or run this row on the PC.
- BL7: the blade is clean (0 blades); the 1 body still marked is, from the code (not run), the dummy of BL3 and BL4: `Blood.clear()` empties drops, pools and stains but not `marked`, and the row wants `marked` empty. Whether the hero's own wounds went off in the water the row cannot tell as it stands.

4 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_blood | **red** | 50 | 3.2 | 2 |
| test_blood.again | **red** | 51 | 3.2 | 2 |
| test_camera_lock_mouse | PASS | 46 | 3.2 | 2 |
| test_combat_rules | PASS | 47 | 3.2 | 2 |
| test_swing_contact | PASS | 69 | 3.2 | 2 |
| test_wind_mercy_lock | PASS | 103 | 3.2 | 2 |

test_blood:
```
  FAIL BL2: 27 squares lie on the ground, 27 of them off it or off the grid (the first at (0.0, 0.0, 0.0), the ground 0.000)
  FAIL BL7: his blade had 0.22 of it; in the water it is gone, from him too (0 blades, 1 bodies)
```

test_blood.again:
```
  FAIL BL2: 27 squares lie on the ground, 27 of them off it or off the grid (the first at (0.0, 0.0, 0.0), the ground 0.000)
  FAIL BL7: his blade had 0.22 of it; in the water it is gone, from him too (0 blades, 1 bodies)
```
