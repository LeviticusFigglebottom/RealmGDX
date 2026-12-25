# Result 1225_144202_motion-bench11a_gt8 (final, 14:54 UTC, by GT8)
- branch: claude/prod-motion-bench@4c4a8c13; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_take_seat | **FAIL** | 1 | 150 | 0 | 0 |
| test_take_seat_e2e | PASS | 0 | 248 | 0 | 2 |

**test_take_seat** (rc=1, 150 s)
```
  [FAIL] TS11 :: over the bench and back: a foot 0.000 m under its top at most
(tail)
  [PASS] TS8 :: a save on the bench writes (0.059937, -0.002722, -1.199868)
  [PASS] TS6 :: hemmed in: stands at (0.299988, 0.007916, -1.640065), came from (0.299988, -0.002722, -1.6)
  [PASS] TS7 :: set down elsewhere: at (4.0, 0.001465, 3.0)
  [PASS] TS7 :: beaten down: true, at (0.0, 0.01, 0.62)
  [PASS] TS9 :: down he takes no seat
  [PASS] TS9 :: in a blow he takes no seat (1)
  [PASS] TS10 :: without it he does not stay there: (0.0, 0.005547, 0.344859)
test_take_seat: 31 checks, 1 failed
```

**test_take_seat_e2e** (rc=0, 248 s)
```
N_WATER_E2E_SUMMARY: passed=10 failed=0
```

**Taken by GT8, 14:42 UTC: test_take_seat, test_take_seat_e2e.** What is not named here is not mine.

TS7, TS9 and TS11 of test_take_seat (31 checks, 1 failed):
```
  [FAIL] TS11 :: over the bench and back: a foot 0.000 m under its top at most
  [PASS] TS11 :: called back 0.3 s after he began: stands at (0.0, -0.002722, -0.8), his thigh turned 0.01 in that tick, 0.004 m in a tick
  [PASS] TS11 :: called back 0.9 s after he began: stands at (0.0, -0.002722, -0.8), his thigh turned 0.00 in that tick, 0.028 m in a tick
  [PASS] TS11 :: called back 1.4 s after he began: stands at (0.0, -0.002722, -0.8), his thigh turned 0.00 in that tick, 0.028 m in a tick
  [PASS] TS7 :: set down elsewhere: at (4.0, 0.001465, 3.0)
  [PASS] TS7 :: beaten down: true, at (0.0, 0.01, 0.62)
  [PASS] TS9 :: down he takes no seat
  [PASS] TS9 :: in a blow he takes no seat (1)
test_take_seat: 31 checks, 1 failed
```

