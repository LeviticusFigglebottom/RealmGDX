# Result 1225_155643_motion-bench14b_gt10 (complete, by GT10)
- branch: claude/prod-motion-bench @ 1ca68b53; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 16:03 UTC, whole.**

**Two red rows in test_take_seat, neither among those asked for:** TS8, a save on the bench writes (0.030426, -0.002722, -0.755325); TS6, hemmed in: stands at (0.126, -0.002, -0.350), came from (0.3, -0.003, -1.6). TS1, TS11 and TS13 are green, every row below. **test_take_seat_e2e: green.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_take_seat | 1ca68b53 | **FAIL** rc=1 | 150 | 3.2 | 0 |
| test_take_seat_e2e | 1ca68b53 | pass | 249 | 4.6 | 0 |

**test_take_seat** @ 1ca68b53 (rc=1, 150 s)
```
  [FAIL] TS8 :: a save on the bench writes (0.030426, -0.002722, -0.755325)
  [FAIL] TS6 :: hemmed in: stands at (0.125793, -0.001892, -0.349661), came from (0.299988, -0.002722, -1.6)
test_take_seat: 33 checks, 2 failed
```

test_take_seat @ 1ca68b53, lines asked for:
```
  [PASS] TS1 :: from (0.3, 0.0, 2.0): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.036 m, his eyes 0.039 m
  [PASS] TS1 :: from (1.9, 0.0, 0.0): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.030 m, his eyes 0.030 m
  [PASS] TS1 :: from (0.2, 0.0, -1.8): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.031 m, his eyes 0.031 m
  [PASS] TS11 :: over the bench and back: the lowest ankle over it was 0.095 m above its top
  [PASS] TS13 :: one foot is on the floor all the way over and back, or he is on the seat: 0.014 m over it at worst (getting up at 0.45), 0.022 m in it
  [PASS] TS13 :: planted, he floats, and the row sees it: 0.216 m
  [PASS] TS11 :: called back 0.3 s after he began: stands at (0.0, -0.002722, -0.776667), his thigh turned 0.02 in that tick, 0.008 m in a tick
  [PASS] TS11 :: called back 0.9 s after he began: stands at (0.0, -0.002722, -0.776667), his thigh turned 0.08 in that tick, 0.034 m in a tick
  [PASS] TS11 :: called back 1.4 s after he began: stands at (0.0, -0.002722, -0.776667), his thigh turned 0.01 in that tick, 0.034 m in a tick
  [FAIL] TS8 :: a save on the bench writes (0.030426, -0.002722, -0.755325)
  [FAIL] TS6 :: hemmed in: stands at (0.125793, -0.001892, -0.349661), came from (0.299988, -0.002722, -1.6)
```
