# Result 1225_141140_motion-bench6_gt3 (final, 14:40 UTC, by GT3)
- branch: claude/prod-motion-bench @ e2b2e0072; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**TS7 and TS9 are still the test's: the blow lacks more fields.** Now `Invalid access to property or key 'knock'` (all 61 errors are this one). RigActor.receive_hit asks without a net for: damage, dir, heavy, kind, knock, push, swing, zone (and in a guard: passed, pressed, turned). A blow used elsewhere in the game's tests that has them all: `{"push": Vector3.FORWARD, "dir": Vector3.FORWARD, "damage": ..., "kind": &"fall", "dtype": "blunt", "zone": &"torso", "knock": 0.0, "heavy": false, "attacker": null, "swing": &"left"}`. **PROVED: a copy with knock, attacker and swing added (row `with_a_whole_blow`) has no SCRIPT ERROR, and TS7 "beaten down: true, at (0.0, 0.01, 0.62)" and TS9 pass.** Only TS11 stays red.

**TS11 is red as before:** a foot 0.350 m under the bench's top on the way over (0.357 on b3c16802b). The three new "called back" rows pass.

Every row:
    [PASS] TS1 :: from (0.3, 0.0, 2.0): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.036 m, his eyes 0.039 m
    [PASS] TS2 :: the hip 0.038 m over the seat, the ankle 0.118 m over the floor
    [PASS] TS3 :: pushed for a second and a half: (0.0, 0.0, 0.0)
    [PASS] TS4 :: told to: stands at (0.0, 0.01, 0.62), in a tick 0.021 m, his eyes 0.028 m
    [PASS] TS1 :: from (1.9, 0.0, 0.0): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.044 m, his eyes 0.045 m
    [PASS] TS2 :: the hip 0.038 m over the seat, the ankle 0.118 m over the floor
    [PASS] TS3 :: pushed for a second and a half: (0.0, 0.0, 0.0)
    [PASS] TS4 :: told to: stands at (0.0, 0.01, 0.62), in a tick 0.021 m, his eyes 0.028 m
    [PASS] TS1 :: from (0.2, 0.0, -1.8): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.036 m, his eyes 0.037 m
    [PASS] TS2 :: the hip 0.038 m over the seat, the ankle 0.118 m over the floor
    [PASS] TS3 :: pushed for a second and a half: (0.0, 0.0, 0.0)
    [PASS] TS4 :: told to: stands at (0.0, 0.01, 0.62), in a tick 0.021 m, his eyes 0.028 m
    [PASS] TS4 :: step: sat true, stands at (0.5, 0.01, 0.62), hp 100 of 100
    [PASS] TS4 :: jump: sat true, stands at (0.0, 0.01, 0.62), hp 100 of 100
    [PASS] TS4 :: attack_press: sat true, stands at (0.0, 0.01, 0.62), hp 100 of 100
    [PASS] TS4 :: dodge: sat true, stands at (0.0, 0.01, 0.62), hp 100 of 100
    [PASS] TS4 :: sit: sat true, stands at (0.0, 0.01, 0.62), hp 100 of 100
    [PASS] TS4 :: struck: sat true, stands at (0.0, 0.01, 0.62), hp 94 of 100
    [FAIL] TS11 :: over the bench and back: a foot 0.350 m under its top at most
    [PASS] TS11 :: called back 0.3 s after he began: stands at (0.0, -0.002722, -0.8), his thigh turned 0.02 in that tick, 0.004 m in a tick
    [PASS] TS11 :: called back 0.9 s after he began: stands at (0.0, -0.002722, -0.8), his thigh turned 0.00 in that tick, 0.026 m in a tick
    [PASS] TS11 :: called back 1.4 s after he began: stands at (0.0, -0.002722, -0.8), his thigh turned 0.00 in that tick, 0.026 m in a tick
    [PASS] TS5 :: the key held: sat true; pressed again: at (0.0, -0.000596, 1.287955)
    [PASS] TS6 :: before a table: sat true, stands at (0.0, 0.01, -0.66)
    [PASS] TS8 :: a save on the bench writes (0.059937, -0.002722, -1.199868)
    [PASS] TS6 :: hemmed in: stands at (0.299988, 0.007916, -1.640065), came from (0.299988, -0.002722, -1.6)
    [PASS] TS7 :: set down elsewhere: at (4.0, 0.001465, 3.0)
    [FAIL] TS7 :: beaten down: false, at (0.0, 0.01, 0.62)
    [FAIL] TS9 :: down he takes no seat
    [PASS] TS9 :: in a blow he takes no seat (1)
    [PASS] TS10 :: without it he does not stay there: (0.0, 0.005547, 0.344859)

1 pass, 2 not; SCRIPT ERROR lines 61; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 135 | 3.0 | 2 |
| test_take_seat | **red** | 149 | 3.1 | 2 |
| test_take_seat.with_a_whole_blow | **red** | 150 | 3.1 | 2 |

test_take_seat:
```
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
  [FAIL] TS11 :: over the bench and back: a foot 0.350 m under its top at most
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'knock' on a base object of type 'Dictionary'.
```

test_take_seat.with_a_whole_blow:
```
  [FAIL] TS11 :: over the bench and back: a foot 0.350 m under its top at most
```
