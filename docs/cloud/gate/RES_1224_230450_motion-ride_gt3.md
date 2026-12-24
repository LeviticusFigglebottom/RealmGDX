# Result 1224_230450_motion-ride_gt3 (part, 1 to come, 23:24 UTC, by GT3)
- branch: claude/prod-motion-ride @ 7c1619355; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Both suites run on a206c197, the branch's next commit (one line of horse_body.gd: she checks harder for a sharp turn); the rows name it.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_saddle_pass.on_a206c197 | **red** | 234 | 2.2 | 2 |

test_saddle_pass.on_a206c197:
```
  [FAIL] PASS :: 1.2 m to his right, pressed 0.9 m before, he -0.50 m — { "hit": true, "told": 0.18, "judged": 0.18, "at_clip": 0.259, "him": (-1.2, -0.5, 0.41), "side": "right" }
  [FAIL] PASS :: 1.2 m to his right, pressed 1.4 m before, he -0.50 m — { "hit": true, "told": 0.19, "judged": 0.19, "at_clip": 0.259, "him": (-1.2, -0.5, 0.4), "side": "right" }
  [FAIL] PASS :: 1.2 m to his right, pressed 1.9 m before, he -0.50 m — { "hit": true, "told": 0.22, "judged": 0.22, "at_clip": 0.259, "him": (-1.2, -0.5, 0.42), "side": "right" }
  [FAIL] PASS :: 1.2 m to his right, pressed 2.3 m before, he -0.50 m — { "hit": true, "told": 0.21, "judged": 0.21, "at_clip": 0.259, "him": (-1.2, -0.5, 0.42), "side": "right" }
  [FAIL] PASS :: 1.2 m to his left, pressed 0.9 m before, he -0.50 m — { "hit": true, "told": 0.15, "judged": 0.15, "at_clip": 0.267, "him": (1.2, -0.5, 0.38), "side": "left" }
  [FAIL] PASS :: 1.2 m to his left, pressed 1.4 m before, he -0.50 m — { "hit": true, "told": 0.18, "judged": 0.16, "at_clip": 0.267, "him": (1.2, -0.5, 0.37), "side": "left" }
  [FAIL] PASS :: 1.2 m to his left, pressed 1.9 m before, he -0.50 m — { "hit": true, "told": 0.12, "judged": 0.12, "at_clip": 0.263, "him": (1.2, -0.5, 0.42), "side": "left" }
  [FAIL] PASS :: 1.2 m to his left, pressed 2.3 m before, he -0.50 m — { "hit": true, "told": 0.16, "judged": 0.16, "at_clip": 0.267, "him": (1.2, -0.5, 0.39), "side": "left" }
```
