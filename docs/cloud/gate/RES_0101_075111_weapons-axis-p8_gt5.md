# Result 0101_075111_weapons-axis-p8_gt5 (partial, 08:03 UTC, by GT5; 1 of 4)
- taken by GT5, 2027-01-01 07:56 UTC
- branch: claude/prod-weapons-p8 @ de4df4e1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_fight_axis | **red** (exit 1) | 235 | 4.5 | 0 | 1 |

Still to come: test_open_shoulder, test_big_foe_camera, test_tall_foe_in_hall

### test_fight_axis: failing lines
```
  [FAIL] FA4 bow: step and shot one way, to the picture's middle -- step 0.0, foe -0.0, lens -17.2 degrees off the shot; the foe -2.4 from the picture's middle
```
