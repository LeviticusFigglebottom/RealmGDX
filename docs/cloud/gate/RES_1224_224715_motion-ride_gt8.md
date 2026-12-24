# Result 1224_224715_motion-ride_gt8 (final, 22:59 UTC, by GT8)
- branch: claude/prod-motion-ride@5d8cfc3b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_saddle_fight | PASS | 0 | 56 | 0 | 0 |
| test_saddle_pass | **FAIL** | 7 | 193 | 0 | 0 |

**test_saddle_fight** (rc=0, 56 s)
```
```

**test_saddle_pass** (rc=7, 193 s)
```
  [FAIL] PASS :: 1.2 m to his right, pressed 0.9 m before, he -0.50 m — { "hit": true, "told": 0.15, "judged": 0.15, "at_clip": 0.259, "him": (-1.2, -0.5, 0.38), "side": "right" }
  [FAIL] PASS :: 1.2 m to his right, pressed 1.4 m before, he -0.50 m — { "hit": true, "told": 0.18, "judged": 0.18, "at_clip": 0.26, "him": (-1.2, -0.5, 0.37), "side": "right" }
  [FAIL] PASS :: 1.2 m to his right, pressed 1.9 m before, he -0.50 m — { "hit": true, "told": 0.12, "judged": 0.12, "at_clip": 0.255, "him": (-1.2, -0.5, 0.42), "side": "right" }
  [FAIL] PASS :: 1.2 m to his left, pressed 0.9 m before, he -0.50 m — { "hit": true, "told": 0.2, "judged": 0.17, "at_clip": 0.267, "him": (1.2, -0.5, 0.38), "side": "left" }
  [FAIL] PASS :: 1.2 m to his left, pressed 1.4 m before, he -0.50 m — { "hit": true, "told": 0.18, "judged": 0.18, "at_clip": 0.263, "him": (1.2, -0.5, 0.4), "side": "left" }
  [FAIL] PASS :: 1.2 m to his left, pressed 1.9 m before, he -0.50 m — { "hit": true, "told": 0.16, "judged": 0.16, "at_clip": 0.263, "him": (1.2, -0.5, 0.42), "side": "left" }
  [FAIL] PASS :: 1.2 m to his left, pressed 2.3 m before, he -0.50 m — { "hit": true, "told": 0.17, "judged": 0.17, "at_clip": 0.263, "him": (1.2, -0.5, 0.42), "side": "left" }
```

**Taken by GT8, 22:51 UTC: test_saddle_pass, test_saddle_fight.** What is not named here is not mine.

**test_saddle_pass on 5d8cfc3b: the old case is mended** (0.25 m lower, on his left), and all seven reds are a new one: he stands 0.50 m lower and 1.2 m to the side, right (3) or left (4). The blow counts while the blade is 0.12 to 0.18 m from him, 0.10 is allowed.

