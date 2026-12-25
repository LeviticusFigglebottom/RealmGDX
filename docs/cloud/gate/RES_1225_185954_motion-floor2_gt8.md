# Result 1225_185954_motion-floor2_gt8 (final, 19:25 UTC, by GT8)
- branch: claude/prod-motion-bench-floor@d4102a4a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_take_seat | PASS | 0 | 228 | 0 | 0 |
| test_take_seat_e2e | PASS | 0 | 253 | 0 | 2 |

**test_take_seat** (rc=0, 228 s)
```
```

**test_take_seat_e2e** (rc=0, 253 s)
```
N_WATER_E2E_SUMMARY: passed=10 failed=0
```

**Taken by GT8, 19:09 UTC: test_take_seat, test_take_seat_e2e.** What is not named here is not mine.

**test_take_seat and test_take_seat_e2e green, no FAIL line.** TS2, TS11, TS13 and TS14:
```
  [PASS] TS2 :: the hip 0.038 m over the seat, the ankle 0.081 m over the floor
  [PASS] TS2 :: the hip 0.038 m over the seat, the ankle 0.081 m over the floor
  [PASS] TS2 :: the hip 0.038 m over the seat, the ankle 0.081 m over the floor
  [PASS] TS11 :: over the bench and back: the lowest ankle over it was 0.095 m above its top
  [PASS] TS13 :: one foot is on the floor all the way over and back, or he is on the seat: 0.017 m over it at worst (getting up at 0.45), 0.022 m in it
  [PASS] TS14 :: a seat of 0.38 m: on the way 0.017 m over the floor at worst and 0.022 m in it; as he sits his soles are 0.000 m from it, his hip 0.038 m over the seat
  [PASS] TS14 :: a seat of 0.44 m: on the way 0.017 m over the floor at worst and 0.022 m in it; as he sits his soles are 0.000 m from it, his hip 0.038 m over the seat
  [PASS] TS14 :: a seat of 0.56 m: on the way 0.017 m over the floor at worst and 0.022 m in it; as he sits his soles are 0.000 m from it, his hip 0.038 m over the seat
  [PASS] TS14 :: planted, legs that do not bend are seen on a seat of 0.44 m: 0.039 m
  [PASS] TS14 :: planted, legs that do not bend are seen on a seat of 0.56 m: 0.159 m
  [PASS] TS13 :: planted, he floats, and the row sees it: 0.220 m
  [PASS] TS11 :: called back 0.3 s after he began: stands at (0.0, -0.002722, -0.776667), his thigh turned 0.02 in that tick, 0.008 m in a tick
  [PASS] TS11 :: called back 0.9 s after he began: stands at (0.0, -0.002722, -0.776667), his thigh turned 0.08 in that tick, 0.034 m in a tick
  [PASS] TS11 :: called back 1.4 s after he began: stands at (0.0, -0.002722, -0.776667), his thigh turned 0.01 in that tick, 0.034 m in a tick
test_take_seat: 38 checks, 0 failed
```

