# Result 1225_144213_motion-bench11b_gt5 (partial, 14:50 UTC, by GT5; 1 of 2)
- taken by GT5, 2026-12-25 14:43 UTC
- branch: claude/prod-motion-bench @ 4c4a8c13; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_take_seat | **red** (exit 1) | 196 | 3.1 | 0 | 0 |

Still to come: test_take_seat_e2e

### test_take_seat: 8 lines
```
  [FAIL] TS11 :: over the bench and back: a foot 0.000 m under its top at most
  [PASS] TS11 :: called back 0.3 s after he began: stands at (0.0, -0.002722, -0.8), his thigh turned 0.01 in that tick, 0.004 m in a tick
  [PASS] TS11 :: called back 0.9 s after he began: stands at (0.0, -0.002722, -0.8), his thigh turned 0.00 in that tick, 0.028 m in a tick
  [PASS] TS11 :: called back 1.4 s after he began: stands at (0.0, -0.002722, -0.8), his thigh turned 0.00 in that tick, 0.028 m in a tick
  [PASS] TS7 :: set down elsewhere: at (4.0, 0.001465, 3.0)
  [PASS] TS7 :: beaten down: true, at (0.0, 0.01, 0.62)
  [PASS] TS9 :: down he takes no seat
  [PASS] TS9 :: in a blow he takes no seat (1)
```

### test_take_seat: failing lines
```
  [FAIL] TS11 :: over the bench and back: a foot 0.000 m under its top at most
```

## Notes
- test_take_seat: the one red row of TS11 (over the bench and back: 0.000 m) is the row 0e8a6ed3 changes (motion-bench12b), which runs here next.
