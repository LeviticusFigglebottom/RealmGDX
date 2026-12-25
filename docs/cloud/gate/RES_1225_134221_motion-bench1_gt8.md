# Result 1225_134221_motion-bench1_gt8 (final, 14:11 UTC, by GT8)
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

**test_take_seat: 27 checks, 5 failed** (the hip and ankle of TS2 three times, TS7 and TS9 after the script error in receive_hit). Every row:
```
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
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
          at: RigActor.receive_hit (res://actors/player/rig_actor.gd:2843)
              [0] receive_hit (res://actors/player/rig_actor.gd:2843)
              [1] _run (res://actors/player/tests/test_take_seat.gd:135)
  [PASS] TS4 :: struck: sat true, stands at (0.0, 0.01, 0.62), hp 94 of 100
  [PASS] TS5 :: the key held: sat true; pressed again: at (0.0, 0.01, 1.287955)
  [PASS] TS6 :: before a table: sat true, stands at (0.0, 0.01, -0.66)
  [PASS] TS8 :: a save on the bench writes (0.05986, -0.002722, -1.199816)
  [PASS] TS6 :: hemmed in: stands at (0.300003, 0.007916, -1.640065), came from (0.300003, -0.002722, -1.6)
  [PASS] TS7 :: set down elsewhere: at (4.0, 0.001465, 3.0)
SCRIPT ERROR: Invalid cast: could not convert value to 'Vector3'.
          at: RigActor.receive_hit (res://actors/player/rig_actor.gd:2843)
              [0] receive_hit (res://actors/player/rig_actor.gd:2843)
              [1] _run (res://actors/player/tests/test_take_seat.gd:188)
  [FAIL] TS7 :: beaten down: false, at (0.0, 0.01, 0.62)
  [FAIL] TS9 :: down he takes no seat
  [PASS] TS9 :: in a blow he takes no seat (1)
  [PASS] TS10 :: without it he does not stay there: (0.0, 0.005547, 0.344859)
test_take_seat: 27 checks, 5 failed
```

