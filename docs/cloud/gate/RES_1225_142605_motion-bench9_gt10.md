# Result 1225_142605_motion-bench9_gt10 (complete, by GT10)
- branch: claude/prod-motion-bench @ 3fdb4468; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 14:27 UTC, whole: test_take_seat, test_tight_camera.** An import comes first.

**test_take_seat: one red row, TS11, "over the bench and back: a foot 0.000 m under its top at most"; TS7 and TS9 below.** The lane has meanwhile replaced this head by 4c4a8c13 (1225_144202 and 144213, with GT8 and GT5).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_take_seat | 3fdb4468 | **FAIL** rc=1 | 148 | 3.2 | 0 |
| test_tight_camera | 3fdb4468 | pass | 98 | 3.2 | 0 |

**test_take_seat** @ 3fdb4468 (rc=1, 148 s)
```
  [FAIL] TS11 :: over the bench and back: a foot 0.000 m under its top at most
test_take_seat: 31 checks, 1 failed
```

test_take_seat @ 3fdb4468, lines asked for:
```
  [FAIL] TS11 :: over the bench and back: a foot 0.000 m under its top at most
  [PASS] TS11 :: called back 0.3 s after he began: stands at (0.0, -0.002722, -0.8), his thigh turned 0.03 in that tick, 0.004 m in a tick
  [PASS] TS11 :: called back 0.9 s after he began: stands at (0.0, -0.002722, -0.8), his thigh turned 0.00 in that tick, 0.026 m in a tick
  [PASS] TS11 :: called back 1.4 s after he began: stands at (0.0, -0.002722, -0.8), his thigh turned 0.00 in that tick, 0.026 m in a tick
  [PASS] TS7 :: set down elsewhere: at (4.0, 0.001465, 3.0)
  [PASS] TS7 :: beaten down: true, at (0.0, 0.01, 0.62)
  [PASS] TS9 :: down he takes no seat
  [PASS] TS9 :: in a blow he takes no seat (1)
```
