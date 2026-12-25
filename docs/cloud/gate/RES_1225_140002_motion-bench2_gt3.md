# Result 1225_140002_motion-bench2_gt3 (final, 14:06 UTC, by GT3)
- branch: claude/prod-motion-bench @ b3c16802b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**TS2 is green now, three times. Three rows red:**
- `[FAIL] TS11 :: over the bench and back: a foot 0.357 m under its top at most`
- `[FAIL] TS7 :: beaten down: false, at (0.0, 0.01, 0.62)`
- `[FAIL] TS9 :: down he takes no seat`

**TS7 and TS9 are still the test's:** the 61 SCRIPT ERRORs are all one, `Invalid cast: could not convert value to 'Vector3'` in RigActor.receive_hit, because test_take_seat.gd:137 and :209 pass `dir = &"right"`; the function wants a Vector3 (`info.dir as Vector3`). It ends there, before he falls, so he never is down. Mend: `dir = Vector3.RIGHT` in both.
**TS11 is a real one, as far as I can see from here:** while he is on the bench's strip (from 0.30 m behind to 0.06 m before its middle) a foot is as low as 0.357 m under the seat's top, so near the floor: at some moment it goes through the bench and not over it.

1 pass, 1 not; SCRIPT ERROR lines 61; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 118 | 3.0 | 2 |
| test_take_seat | **red** | 119 | 3.1 | 1 |

test_take_seat:
```
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
  [FAIL] TS11 :: over the bench and back: a foot 0.357 m under its top at most
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
```
