# Result 1225_134221_motion-bench1_gt8 (final, 14:10 UTC, by GT8)
- branch: claude/prod-motion-bench@2e931c83; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 117 | 0 | 0 |
| test_ledge | PASS | 0 | 82 | 0 | 0 |
| test_take_seat | **FAIL** | 1 | 108 | 2 | 0 |

**test_every_script_loads** (rc=0, 117 s)
```
```

**test_ledge** (rc=0, 82 s)
```
```

**test_take_seat** (rc=1, 108 s)
```
  [FAIL] TS2 :: the hip 0.647 m over the seat, the ankle 0.727 m over the floor
  [FAIL] TS2 :: the hip 0.647 m over the seat, the ankle 0.727 m over the floor
  [FAIL] TS2 :: the hip 0.647 m over the seat, the ankle 0.727 m over the floor
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
  [FAIL] TS7 :: beaten down: false, at (0.0, 0.01, 0.62)
  [FAIL] TS9 :: down he takes no seat
```

**Taken by GT8, 13:46 UTC: test_take_seat, test_ledge, test_every_script_loads.** What is not named here is not mine.

