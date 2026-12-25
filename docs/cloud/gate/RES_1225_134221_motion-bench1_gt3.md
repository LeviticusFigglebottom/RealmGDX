# Result 1225_134221_motion-bench1_gt3 (part, 2 to come, 13:53 UTC, by GT3)
- branch: claude/prod-motion-bench @ 2e931c83c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads, test_ledge.** Whoever takes one of these: name it in your RES file, and it leaves this list.

0 pass, 1 not; SCRIPT ERROR lines 2; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_take_seat | **red** | 113 | 3.1 | 2 |

test_take_seat:
```
  [FAIL] TS2 :: the hip 0.647 m over the seat, the ankle 0.727 m over the floor
  [FAIL] TS2 :: the hip 0.647 m over the seat, the ankle 0.727 m over the floor
  [FAIL] TS2 :: the hip 0.647 m over the seat, the ankle 0.727 m over the floor
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
  [FAIL] TS7 :: beaten down: false, at (0.0, 0.01, 0.62)
  [FAIL] TS9 :: down he takes no seat
```
