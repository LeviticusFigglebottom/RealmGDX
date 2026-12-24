# Result 1224_222450_motion-ride_gt3 (final, 22:49 UTC, by GT3)
- branch: claude/prod-motion-ride @ 67e29b015; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_horse_river_country is GT10's, which had begun it (RES_1224_222450_motion-ride_gt10.md). 1224_222820_motion-ride is this same list on the same sha.

**test_dismount_hillside: 9 of 9, the plant too. The lift in `_room_at` is what it took.**

**test_saddle_pass, 63 of 72 (run with --fixed-fps 60, as its head says).** Every cut lands. Red are 8 rows of one kind: **he stands 0.25 m lower and she passes with him on her left:** at 0.8 m all four, at 1.0 and 1.2 m those pressed 0.9 and 2.3 m before; as it is told the steel is 0.12 to 0.19 m off him, 0.10 allowed. On her right on low ground, and on either side level or 0.2 m higher, all are green, most with the blade in him. The ninth is the plant: by the old rule the blade is over his head at 0 of 24. **It asks only the right side (-0.8, -1.0, -1.2), where the new rule has no fault either;** with the left side in it, it would show whether the old rule was worse there, or whether the 8 rows are an older miss that `looks_on` does not reach. From the source, not tried.

**test_saddle_fight, 113 of 114: CUT, great sword at the gallop, right: the steel 0.146 m off him** (green on 59508262). No second run: 5d8cfc3b (1224_224715) changes the rider's cut and is asked with this suite.

3 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_dismount_hillside | PASS | 36 | 2.3 | 2 |
| test_horse_gaits | PASS | 8 | 0.3 | 3 |
| test_horse_ride | PASS | 55 | 2.3 | 2 |
| test_saddle_fight | **red** | 95 | 2.2 | 2 |
| test_saddle_pass | **red** | 167 | 2.2 | 2 |

test_saddle_fight:
```
  [FAIL] CUT :: great_sword at the gallop, right: the steel is in him — [0.14571593701839]
```

test_saddle_pass:
```
  [FAIL] PASS :: 0.8 m to his left, pressed 0.9 m before, he -0.25 m -- { "hit": true, "told": 0.18, "judged": 0.18, "at_clip": 0.296, "him": (0.8, -0.25, 0.35), "side": "left" }
  [FAIL] PASS :: 0.8 m to his left, pressed 1.4 m before, he -0.25 m -- { "hit": true, "told": 0.13, "judged": 0.13, "at_clip": 0.296, "him": (0.8, -0.25, 0.34), "side": "left" }
  [FAIL] PASS :: 0.8 m to his left, pressed 1.9 m before, he -0.25 m -- { "hit": true, "told": 0.12, "judged": 0.12, "at_clip": 0.296, "him": (0.8, -0.25, 0.36), "side": "left" }
  [FAIL] PASS :: 0.8 m to his left, pressed 2.3 m before, he -0.25 m -- { "hit": true, "told": 0.19, "judged": 0.19, "at_clip": 0.296, "him": (0.8, -0.25, 0.36), "side": "left" }
  [FAIL] PASS :: 1.0 m to his left, pressed 0.9 m before, he -0.25 m -- { "hit": true, "told": 0.13, "judged": 0.13, "at_clip": 0.292, "him": (1.0, -0.25, 0.35), "side": "left" }
  [FAIL] PASS :: 1.0 m to his left, pressed 2.3 m before, he -0.25 m -- { "hit": true, "told": 0.14, "judged": 0.14, "at_clip": 0.292, "him": (1.0, -0.25, 0.36), "side": "left" }
  [FAIL] PASS :: 1.2 m to his left, pressed 0.9 m before, he -0.25 m -- { "hit": true, "told": 0.13, "judged": 0.13, "at_clip": 0.292, "him": (1.2, -0.25, 0.35), "side": "left" }
  [FAIL] PASS :: 1.2 m to his left, pressed 2.3 m before, he -0.25 m -- { "hit": true, "told": 0.14, "judged": 0.14, "at_clip": 0.292, "him": (1.2, -0.25, 0.36), "side": "left" }
  [FAIL] PLANT :: by the old rule the blade strikes over his head -- 0 of 24
```
