# Result 1225_175533_motion-floor1_gt8 (part, 1 to come, 18:50 UTC, by GT8)
- branch: claude/prod-motion-bench-floor@8a51a84c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_take_seat | **FAIL** | 1 | 211 | 0 | 0 |

**test_take_seat** (rc=1, 211 s)
```
  [FAIL] TS14 :: a seat of 0.38 m: on the way 0.017 m over the floor at worst and 0.022 m in it; as he sits his soles are 0.036 m from it, his hip 0.038 m over the seat
  [FAIL] TS14 :: a seat of 0.44 m: on the way 0.017 m over the floor at worst and 0.022 m in it; as he sits his soles are 0.039 m from it, his hip 0.038 m over the seat
  [FAIL] TS14 :: a seat of 0.56 m: on the way 0.017 m over the floor at worst and 0.022 m in it; as he sits his soles are 0.036 m from it, his hip 0.038 m over the seat
  [FAIL] TS14 :: planted, legs that do not bend are seen on a seat of 0.38 m: 0.021 m
```

**Taken by GT8, 17:58 UTC: test_take_seat, test_take_seat_e2e.** What is not named here is not mine.

