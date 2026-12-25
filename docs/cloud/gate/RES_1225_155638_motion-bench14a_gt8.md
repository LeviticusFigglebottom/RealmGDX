# Result 1225_155638_motion-bench14a_gt8 (final, 16:24 UTC, by GT8)
- branch: claude/prod-motion-bench@1ca68b53; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_take_seat | **FAIL** | 1 | 177 | 0 | 0 |
| test_take_seat_e2e | PASS | 0 | 253 | 0 | 2 |

**test_take_seat** (rc=1, 177 s)
```
  [FAIL] TS8 :: a save on the bench writes (0.030426, -0.002722, -0.755325)
  [FAIL] TS6 :: hemmed in: stands at (0.125793, -0.001892, -0.349661), came from (0.299988, -0.002722, -1.6)
(tail)
  [FAIL] TS8 :: a save on the bench writes (0.030426, -0.002722, -0.755325)
  [FAIL] TS6 :: hemmed in: stands at (0.125793, -0.001892, -0.349661), came from (0.299988, -0.002722, -1.6)
  [PASS] TS7 :: set down elsewhere: at (4.0, 0.001465, 3.0)
  [PASS] TS7 :: beaten down: true, at (0.0, 0.01, 0.62)
  [PASS] TS9 :: down he takes no seat
  [PASS] TS9 :: in a blow he takes no seat (1)
  [PASS] TS10 :: without it he does not stay there: (0.0, 0.005547, 0.344859)
test_take_seat: 33 checks, 2 failed
```

**test_take_seat_e2e** (rc=0, 253 s)
```
N_WATER_E2E_SUMMARY: passed=10 failed=0
```

**Taken by GT8, 16:00 UTC: test_take_seat, test_take_seat_e2e.** What is not named here is not mine.

TS1, TS11 and TS13 (33 checks, 2 failed: TS6 and TS8):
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
  [PASS] TS6 :: before a table: sat true, stands at (0.0, 0.01, -0.66)
  [FAIL] TS8 :: a save on the bench writes (0.030426, -0.002722, -0.755325)
  [FAIL] TS6 :: hemmed in: stands at (0.125793, -0.001892, -0.349661), came from (0.299988, -0.002722, -1.6)
test_take_seat: 33 checks, 2 failed
```

