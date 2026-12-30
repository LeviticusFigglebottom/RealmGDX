# Result 1230_143041_creatures_gt11b (whole, 14:35 UTC, by GT11's second session)
- branch: claude/prod-creatures-lenstrial @ f7fb87fcfd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 14:31 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_big_foe_camera | f7fb87fcfd | RED | 58 | 3.1 | 0 | 0 | 0 |
| test_big_foe_camera (run 2, alone) | f7fb87fcfd | RED | 54 | 3.1 | 0 | 0 | 0 |

### test_big_foe_camera, run 1: RED (exit 2)
```
[FAIL] BC9 :: 21 lords, open, locked: outside or out of the middle ["boss_rat_king (1.4 m): [\"1.7 m the middle: breast (0.01, 0.35) crest (0.01, 0.5) belt (-0.32, 0.16)\", \"3.0 m the middle: breast (0.11, 0.37) crest (0.11, 0.5) belt (-0.32, 0.11)\"]"]
[FAIL] BC9 :: 21 lords, hall, locked: outside or out of the middle ["boss_naga_oracle (3.1 m): [\"1.7 m the middle: breast (-0.07, -0.03) crest (-0.07, 0.38) belt (-0.37, -0.46)\"]"]
--- last lines
  [PASS] BC3 :: before a man: boom, shoulder, turn [4.0, 0.7, 0.3], as before [4.0, 0.7, 0.3]
  [PASS] BC4 :: a wall 2.1 m behind him: the lens 0.24 m before it, arm 4.22 (free 6.00)
  [PASS] BC5 :: he is gone: 1.00, then 0.00, turn 0.00
BIG FOE CAMERA: 52 checks, 2 failed
```

### test_big_foe_camera, run 2: RED (exit 2)
```
[FAIL] BC9 :: 21 lords, open, locked: outside or out of the middle ["boss_rat_king (1.4 m): [\"1.7 m the middle: breast (0.01, 0.35) crest (0.01, 0.5) belt (-0.32, 0.16)\", \"3.0 m the middle: breast (0.11, 0.37) crest (0.11, 0.5) belt (-0.32, 0.11)\"]"]
[FAIL] BC9 :: 21 lords, hall, locked: outside or out of the middle ["boss_naga_oracle (3.1 m): [\"1.7 m the middle: breast (-0.07, -0.03) crest (-0.07, 0.38) belt (-0.37, -0.46)\"]"]
--- last lines
  [PASS] BC3 :: before a man: boom, shoulder, turn [4.0, 0.7, 0.3], as before [4.0, 0.7, 0.3]
  [PASS] BC4 :: a wall 2.1 m behind him: the lens 0.24 m before it, arm 4.22 (free 6.00)
  [PASS] BC5 :: he is gone: 1.00, then 0.00, turn 0.00
BIG FOE CAMERA: 52 checks, 2 failed
```
