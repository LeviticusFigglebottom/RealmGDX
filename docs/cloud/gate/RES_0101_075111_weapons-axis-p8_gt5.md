# Result 0101_075111_weapons-axis-p8_gt5 (FINAL, 08:06 UTC, by GT5; 4 of 4)
- taken by GT5, 2027-01-01 07:56 UTC
- branch: claude/prod-weapons-p8 @ de4df4e1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_fight_axis | **red** (exit 1) | 235 | 4.5 | 0 | 1 |
| test_open_shoulder | PASS | 244 | 4.5 | 0 | 0 |
| test_big_foe_camera | PASS | 104 | 3.4 | 0 | 0 |
| test_tall_foe_in_hall | **red** (exit 2) | 63 | 3.4 | 0 | 0 |



### test_fight_axis: failing lines
```
  [FAIL] FA4 bow: step and shot one way, to the picture's middle -- step 0.0, foe -0.0, lens -17.2 degrees off the shot; the foe -2.4 from the picture's middle
```

### test_tall_foe_in_hall: failing lines
```
  [FAIL] TF2 :: a host without one: 30 of 1238 ticks, at most 0.17 s on end ({ "soles": (0.12, -1.07), "he is not in it": (0.0, 0.55) })
  [FAIL] TF2 :: a host with its own view: 43 of 1238 ticks, at most 0.22 s on end ({ "he is not in it": (0.0, 0.55) })
```

## Notes
- test_fight_axis, 5 of 6: FA0 to FA3 (sword) and the plant FA5 pass: step, blow and foe lie on one line (0.0 degrees). **FA4 (bow) is red on the lens alone: it stands -17.2 degrees off the shot, and that is the same 17.2 the view was turned by for the sword.** Step and foe are 0.0 off the shot and the foe is 2.4 from the picture's middle, so the arrow goes where he is. So the fight turn of the view was still in full while ranged_aiming was true. Either it should let go while he aims, or FA4's third condition asks too much; that is WEAPONS' to say.
- test_tall_foe_in_hall, 5 of 7: **old reds, not this commit's.** Both TF2 rows (30 of 1238 ticks, 0.17 s; 43 of 1238 ticks, 0.22 s) are to the last number those of d64432c0, aa85623f (GT8) and 31025fda (GT6). test_open_shoulder and test_big_foe_camera are green.
