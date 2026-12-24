# Result 1224_224715_motion-ride_gt3 (final, 22:55 UTC, by GT3)
- branch: claude/prod-motion-ride @ 5d8cfc3be; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_every_script_loads: not run: green on 67e29b01; three scripts changed since (melee_contact.gd, saddle_fight.gd, rig_animator.gd), and the three suites here load them all.

**test_saddle_fight whole again, 114 of 114 (the great sword at the gallop, right, red on 67e29b01, is mended); test_ride_pose green.**

**test_saddle_pass, 94 of 101: the eight rows of 67e29b01 (0.25 m lower, on her left) are mended, and the plant finds the old stroke out (6 of 6). Red are 7 of the new rows, all of one place: he stands 0.50 m lower and 1.2 m to the side,** on her left at all four pressings, on her right at 0.9, 1.4 and 1.9 m; the cut lands, the steel is 0.12 to 0.20 m off him as it is told (0.10 allowed). At 0.8 and 1.0 m to the side he is reached at that depth too, and no stroke goes through the mare. The likeliest reading: that far out and down is at the end of his reach; then either the cut should not land there, or he leans out more. One run: the figures are of one piece.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_ride_pose | PASS | 9 | 0.3 | 2 |
| test_saddle_fight | PASS | 92 | 2.3 | 2 |
| test_saddle_pass | **red** | 281 | 2.2 | 1 |

test_saddle_pass:
```
  [FAIL] PASS :: 1.2 m to his right, pressed 0.9 m before, he -0.50 m — { "hit": true, "told": 0.15, "judged": 0.15, "at_clip": 0.259, "him": (-1.2, -0.5, 0.38), "side": "right" }
  [FAIL] PASS :: 1.2 m to his right, pressed 1.4 m before, he -0.50 m — { "hit": true, "told": 0.18, "judged": 0.18, "at_clip": 0.26, "him": (-1.2, -0.5, 0.37), "side": "right" }
  [FAIL] PASS :: 1.2 m to his right, pressed 1.9 m before, he -0.50 m — { "hit": true, "told": 0.12, "judged": 0.12, "at_clip": 0.255, "him": (-1.2, -0.5, 0.42), "side": "right" }
  [FAIL] PASS :: 1.2 m to his left, pressed 0.9 m before, he -0.50 m — { "hit": true, "told": 0.2, "judged": 0.17, "at_clip": 0.267, "him": (1.2, -0.5, 0.38), "side": "left" }
  [FAIL] PASS :: 1.2 m to his left, pressed 1.4 m before, he -0.50 m — { "hit": true, "told": 0.18, "judged": 0.18, "at_clip": 0.263, "him": (1.2, -0.5, 0.4), "side": "left" }
  [FAIL] PASS :: 1.2 m to his left, pressed 1.9 m before, he -0.50 m — { "hit": true, "told": 0.16, "judged": 0.16, "at_clip": 0.263, "him": (1.2, -0.5, 0.42), "side": "left" }
  [FAIL] PASS :: 1.2 m to his left, pressed 2.3 m before, he -0.50 m — { "hit": true, "told": 0.17, "judged": 0.17, "at_clip": 0.263, "him": (1.2, -0.5, 0.42), "side": "left" }
```
