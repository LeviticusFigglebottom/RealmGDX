# Result 1225_154516_motion-bench13_gt10 (complete, by GT10)
- branch: claude/prod-motion-bench @ 317b1c31; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 15:50 UTC, whole.** No import is needed.

**One red row, TS1:** from (0.2, 0.0, -1.8) his eyes go 0.059 m in a tick, his body 0.057 m. TS4, TS11 and TS13 are green, every row below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_take_seat | 317b1c31 | **FAIL** rc=1 | 154 | 3.2 | 0 |

**test_take_seat** @ 317b1c31 (rc=1, 154 s)
```
  [FAIL] TS1 :: from (0.2, 0.0, -1.8): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.057 m, his eyes 0.059 m
test_take_seat: 33 checks, 1 failed
```

test_take_seat @ 317b1c31, lines asked for:
```
  [PASS] TS4 :: told to: stands at (0.0, 0.01, 0.62), in a tick 0.021 m, his eyes 0.028 m
  [PASS] TS4 :: told to: stands at (0.0, 0.01, 0.62), in a tick 0.021 m, his eyes 0.028 m
  [FAIL] TS1 :: from (0.2, 0.0, -1.8): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.057 m, his eyes 0.059 m
  [PASS] TS4 :: told to: stands at (0.0, 0.01, 0.62), in a tick 0.021 m, his eyes 0.028 m
  [PASS] TS4 :: step: sat true, stands at (0.5, 0.01, 0.62), hp 100 of 100
  [PASS] TS4 :: jump: sat true, stands at (0.0, 0.01, 0.62), hp 100 of 100
  [PASS] TS4 :: attack_press: sat true, stands at (0.0, 0.01, 0.62), hp 100 of 100
  [PASS] TS4 :: dodge: sat true, stands at (0.0, 0.01, 0.62), hp 100 of 100
  [PASS] TS4 :: sit: sat true, stands at (0.0, 0.01, 0.62), hp 100 of 100
  [PASS] TS4 :: struck: sat true, stands at (0.0, 0.01, 0.62), hp 94 of 100
  [PASS] TS11 :: over the bench and back: the lowest ankle over it was 0.095 m above its top
  [PASS] TS13 :: one foot is on the floor all the way over and back, or he is on the seat: 0.040 m over it at worst (getting up at 0.44), 0.022 m in it
  [PASS] TS13 :: planted, he floats, and the row sees it: 0.244 m
  [PASS] TS11 :: called back 0.3 s after he began: stands at (0.0, -0.002722, -0.776667), his thigh turned 0.03 in that tick, 0.008 m in a tick
  [PASS] TS11 :: called back 0.9 s after he began: stands at (0.0, -0.002722, -0.776667), his thigh turned 0.13 in that tick, 0.035 m in a tick
  [PASS] TS11 :: called back 1.4 s after he began: stands at (0.0, -0.002722, -0.776667), his thigh turned 0.00 in that tick, 0.035 m in a tick
```
