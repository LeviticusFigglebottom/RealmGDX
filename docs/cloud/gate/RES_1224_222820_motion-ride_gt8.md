# Result 1224_222820_motion-ride_gt8 (final, 22:51 UTC, by GT8)
- branch: claude/prod-motion-ride@67e29b01; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_dismount_hillside | PASS | 0 | 38 | 0 | 0 |
| test_horse_gaits | PASS | 0 | 7 | 0 | 0 |
| test_saddle_pass | **FAIL** | 9 | 163 | 0 | 0 |

**test_dismount_hillside** (rc=0, 38 s)
```
```

**test_horse_gaits** (rc=0, 7 s)
```
```

**test_saddle_pass** (rc=9, 163 s)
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

**Taken by GT8, 22:31 UTC: test_dismount_hillside, test_horse_gaits, test_saddle_pass.** What is not named here is not mine.

**test_saddle_pass: 63 of 72 checks green; it was all green on dd6ae437 (RES_1224_204652, GT3), so this came between dd6ae437 and 67e29b01.** Eight reds are one case: he stands to the rider's LEFT and 0.25 m lower. The blow counts as a hit while the blade is 0.12 to 0.19 m from him, and 0.10 is allowed (NEAR_M). On the right, and level or higher on the left, all is green. The ninth is the plant: by the old rule no blade goes over his head any more (0 of 24), so that check proves nothing now.

