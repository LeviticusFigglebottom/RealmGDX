# Result 1225_134221_motion-bench1_gt3 (part, 1 to come, 13:54 UTC, by GT3)
- branch: claude/prod-motion-bench @ 2e931c83c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**The new suite, first run: 22 rows green, 5 red, and two of the five are the test's own.**
- **TS7 "beaten down" and TS9 "down he takes no seat": the blow breaks off half way.** `SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'` in RigActor.receive_hit (rig_actor.gd:2843), called at test_take_seat.gd:188 with `dir = &"right"`; the function wants a Vector3 there. His health is taken before that line (the lighter blow leaves 94 of 100), but the function ends there, so he does not fall, is not down, and takes the seat. The same error comes at line 135.
- **TS2, three times the same:** the hip 0.647 m over the seat, the ankle 0.727 m over the floor, in every one of the three ways in; the rows round it (he sits at the people's origin, his eyes, his getting up) are right. Not traced: either the pose does not bend him or the bones are asked before it does.

Every row of test_take_seat:
    [PASS] TS1 :: from (0.3, 0.0, 2.0): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.036 m, his eyes 0.037 m
    [FAIL] TS2 :: the hip 0.647 m over the seat, the ankle 0.727 m over the floor
    [PASS] TS3 :: pushed for a second and a half: (0.0, 0.0, 0.0)
    [PASS] TS4 :: told to: stands at (0.0, 0.01, 0.62), in a tick 0.021 m, his eyes 0.026 m
    [PASS] TS1 :: from (1.9, 0.0, 0.0): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.044 m, his eyes 0.049 m
    [FAIL] TS2 :: the hip 0.647 m over the seat, the ankle 0.727 m over the floor
    [PASS] TS3 :: pushed for a second and a half: (0.0, 0.0, 0.0)
    [PASS] TS4 :: told to: stands at (0.0, 0.01, 0.62), in a tick 0.021 m, his eyes 0.026 m
    [PASS] TS1 :: from (0.2, 0.0, -1.8): at (0.0, 0.0, 0.0), turned 0.00, in a tick 0.036 m, his eyes 0.041 m
    [FAIL] TS2 :: the hip 0.647 m over the seat, the ankle 0.727 m over the floor
    [PASS] TS3 :: pushed for a second and a half: (0.0, 0.0, 0.0)
    [PASS] TS4 :: told to: stands at (0.0, 0.01, 0.62), in a tick 0.021 m, his eyes 0.026 m
    [PASS] TS4 :: step: sat true, stands at (0.5, 0.01, 0.62), hp 100 of 100
    [PASS] TS4 :: jump: sat true, stands at (0.0, 0.01, 0.62), hp 100 of 100
    [PASS] TS4 :: attack_press: sat true, stands at (0.0, 0.01, 0.62), hp 100 of 100
    [PASS] TS4 :: dodge: sat true, stands at (0.0, 0.01, 0.62), hp 100 of 100
    [PASS] TS4 :: sit: sat true, stands at (0.0, 0.01, 0.62), hp 100 of 100
    [PASS] TS4 :: struck: sat true, stands at (0.0, 0.01, 0.62), hp 94 of 100
    [PASS] TS5 :: the key held: sat true; pressed again: at (0.0, 0.01, 1.287955)
    [PASS] TS6 :: before a table: sat true, stands at (0.0, 0.01, -0.66)
    [PASS] TS8 :: a save on the bench writes (0.05986, -0.002722, -1.199816)
    [PASS] TS6 :: hemmed in: stands at (0.300003, 0.007916, -1.640065), came from (0.300003, -0.002722, -1.6)
    [PASS] TS7 :: set down elsewhere: at (4.0, 0.001465, 3.0)
    [FAIL] TS7 :: beaten down: false, at (0.0, 0.01, 0.62)
    [FAIL] TS9 :: down he takes no seat
    [PASS] TS9 :: in a blow he takes no seat (1)
    [PASS] TS10 :: without it he does not stay there: (0.0, 0.005547, 0.344859)

1 pass, 1 not; SCRIPT ERROR lines 2; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_ledge | PASS | 79 | 3.1 | 2 |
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
