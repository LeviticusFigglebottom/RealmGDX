# Result 0101_132013_interface-stall2-p4_gt8 (FINAL, 13:35 UTC, by GT8)
- branch: claude/prod-interface-stall-p4@53176197; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_awareness_eye | PASS | 0 | 152 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 161 | 0 | 0 |
| test_life_stealth | **FAIL** | 1 | 279 | 0 | 2 |
| test_stall_window | PASS | 0 | 183 | 0 | 0 |

**test_awareness_eye** (rc=0, 152 s)
```
AWARENESS EYE: 17 passed, 0 failed
```

**test_every_script_loads** (rc=0, 161 s)
```
```

**test_life_stealth** (rc=1, 279 s)
```
FAIL SL1 by day he is seen eight metres off, upright and crouched  [upright { "worst": 0, "witnessed": 84, "steps": 90, "crouched": false, "shown": -1, "m": 7.4 } crouched { "worst": 2, "witnessed": 140, "steps": 157, "crouched": true, "shown": 2, "m": 14.2 }]
FIX CRIME: 11/12 passed
(tail)
PASS SL8 PLANTED FAULT: the dark ignored, or the crouch, he does not come past  [dark ignored: seen at 144 of 166; crouch ignored: 144 of 166]
PASS SL6 beside a fire the dark hides him no more  [0.62 in the dark, 1.00 by a fire (2 fires)]
PASS SL7 creeping he is heard from less far than walking, at a run from farther, and he really goes; PLANTED: a soft run is caught  [heard 0.4 1.0 2.0, gone 1.1 2.3 4.2 m, planted 1.0]
PASS SL9 the crag's men let him nearer crouched than upright  [upright 13.1 m, crouched 6.4 m]
PASS CR12 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
FIX CRIME: 11/12 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_stall_window** (rc=0, 183 s)
```
test_stall_window: passed=67 failed=0 cut=0
```

**Taken by GT8, 13:21 UTC: test_every_script_loads, test_awareness_eye, test_stall_window, test_life_stealth.** What is not named here is free.

