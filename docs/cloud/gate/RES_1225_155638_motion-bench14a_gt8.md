# Result 1225_155638_motion-bench14a_gt8 (part, 1 to come, 16:20 UTC, by GT8)
- branch: claude/prod-motion-bench@1ca68b53; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_take_seat | **FAIL** | 1 | 177 | 0 | 0 |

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

**Taken by GT8, 16:00 UTC: test_take_seat, test_take_seat_e2e.** What is not named here is not mine.

