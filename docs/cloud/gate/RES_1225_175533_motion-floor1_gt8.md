# Result 1225_175533_motion-floor1_gt8 (final, 18:55 UTC, by GT8)
- branch: claude/prod-motion-bench-floor@8a51a84c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_take_seat | **FAIL** | 1 | 211 | 0 | 0 |
| test_take_seat_e2e | PASS | 0 | 263 | 0 | 2 |

**test_take_seat** (rc=1, 211 s)
```
  [FAIL] TS14 :: a seat of 0.38 m: on the way 0.017 m over the floor at worst and 0.022 m in it; as he sits his soles are 0.036 m from it, his hip 0.038 m over the seat
  [FAIL] TS14 :: a seat of 0.44 m: on the way 0.017 m over the floor at worst and 0.022 m in it; as he sits his soles are 0.039 m from it, his hip 0.038 m over the seat
  [FAIL] TS14 :: a seat of 0.56 m: on the way 0.017 m over the floor at worst and 0.022 m in it; as he sits his soles are 0.036 m from it, his hip 0.038 m over the seat
  [FAIL] TS14 :: planted, legs that do not bend are seen on a seat of 0.38 m: 0.021 m
```

**test_take_seat_e2e** (rc=0, 263 s)
```
N_WATER_E2E_SUMMARY: passed=10 failed=0
```

**Taken by GT8, 17:58 UTC: test_take_seat, test_take_seat_e2e.** What is not named here is not mine.

TS13 and TS14 of test_take_seat (test_take_seat: 38 checks, 4 failed):
```
  [PASS] TS13 :: one foot is on the floor all the way over and back, or he is on the seat: 0.017 m over it at worst (getting up at 0.45), 0.022 m in it
  [FAIL] TS14 :: a seat of 0.38 m: on the way 0.017 m over the floor at worst and 0.022 m in it; as he sits his soles are 0.036 m from it, his hip 0.038 m over the seat
  [FAIL] TS14 :: a seat of 0.44 m: on the way 0.017 m over the floor at worst and 0.022 m in it; as he sits his soles are 0.039 m from it, his hip 0.038 m over the seat
  [FAIL] TS14 :: a seat of 0.56 m: on the way 0.017 m over the floor at worst and 0.022 m in it; as he sits his soles are 0.036 m from it, his hip 0.038 m over the seat
  [FAIL] TS14 :: planted, legs that do not bend are seen on a seat of 0.38 m: 0.021 m
  [PASS] TS14 :: planted, legs that do not bend are seen on a seat of 0.56 m: 0.159 m
  [PASS] TS13 :: planted, he floats, and the row sees it: 0.220 m
```

