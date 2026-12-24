# Result 1224_224715_motion-ride_gt3 (final, 22:54 UTC, by GT3)
- branch: claude/prod-motion-ride @ 5d8cfc3be; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_every_script_loads: not run: green on 67e29b01; three scripts changed since (melee_contact.gd, saddle_fight.gd, rig_animator.gd), and the three suites here load them all.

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
