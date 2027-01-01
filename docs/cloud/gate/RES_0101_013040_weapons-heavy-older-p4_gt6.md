# Result 0101_013040_weapons-heavy-older-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-older-heavy @ 1dead36c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 2; leak or orphan lines: 0

taken by GT6: suites probe_gear_heavy, test_gear_through_play, 01:32 UTC. **What is not named here is free.**

**probe_gear_heavy cannot end:** its second man wears "gambeson", a name that stand_sheet.gd's WORN does not have (it has mail, plate, cloak), so the script dies there inside an await and waits for ever. I stop it; the first man's 52 lines stand. The lane's probe_gear_armed (0101_014607, 0101_014558) has the right name and is done on both.

**The first man's 52 lines, old (1dead36c) against new (ff7e4f4b): none red on either, no number apart by more than 1 cm.** (The run is cut at 100 s on purpose: after him the probe hangs on "gambeson".)

test_gear_through_play: old 14 checks, 1 failed (GP2, laid anew while he sits), new (ff7e4f4b) 14 checks, 0 failed.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_gear_heavy [--fixed-fps 60] | 1dead36c | **CUT at 100 s** | 100 | 3.5 | 2 |
| test_gear_through_play [--fixed-fps 60] | 1dead36c | **FAIL** rc=1 | 44 | 3.5 | 0 |

**probe_gear_heavy [--fixed-fps 60]** @ 1dead36c (rc=-9, 100 s)
```
  [FAIL] HEAVY GB1 ok :: heavy, stand, stow_hip arming_sword: -0.0 cm off at the nearest (tick 5)
  [FAIL] HEAVY GB1 ok :: heavy, stand, shield_back heater_shield: -5.5 cm off at the nearest (tick 85)
  [FAIL] HEAVY GB2 ok :: heavy, stand, shield_back heater_shield: its middle 5.5 cm off (tick 15), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, stand, shield_back heater_shield: its middle 5.5 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, walk, stow_hip arming_sword: -0.0 cm off at the nearest (tick 25)
  [FAIL] HEAVY GB1 ok :: heavy, walk, shield_back heater_shield: -5.6 cm off at the nearest (tick 120)
  [FAIL] HEAVY GB2 ok :: heavy, walk, shield_back heater_shield: its middle 5.8 cm off (tick 120), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, walk, shield_back heater_shield: its middle 5.8 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, run, stow_hip arming_sword: -0.4 cm off at the nearest (tick 85)
  [FAIL] HEAVY GB1 ok :: heavy, run, shield_back heater_shield: -6.0 cm off at the nearest (tick 115)
  [FAIL] HEAVY GB2 ok :: heavy, run, shield_back heater_shield: its middle 5.2 cm off (tick 115), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, run, shield_back heater_shield: its middle 5.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, sprint, stow_hip arming_sword: 0.1 cm off at the nearest (tick 130)
  [FAIL] HEAVY GB1 ok :: heavy, sprint, shield_back heater_shield: -6.0 cm off at the nearest (tick 75)
  [FAIL] HEAVY GB2 ok :: heavy, sprint, shield_back heater_shield: its middle 5.2 cm off (tick 90), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, sprint, shield_back heater_shield: its middle 5.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, back, stow_hip arming_sword: 1.2 cm off at the nearest (tick 25)
  [FAIL] HEAVY GB1 ok :: heavy, back, shield_back heater_shield: -4.8 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB2 ok :: heavy, back, shield_back heater_shield: its middle 6.8 cm off (tick 125), socket (0.0, 0.0, -0.01)
  [FAIL] HEAVY GB4 ok :: heavy, back, shield_back heater_shield: its middle 6.8 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, crouch, stow_hip arming_sword: -0.6 cm off at the nearest (tick 45)
  [FAIL] HEAVY GB1 ok :: heavy, crouch, shield_back heater_shield: -6.0 cm off at the nearest (tick 25)
  [FAIL] HEAVY GB2 ok :: heavy, crouch, shield_back heater_shield: its middle 5.2 cm off (tick 25), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, crouch, shield_back heater_shield: its middle 5.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, sneak, stow_hip arming_sword: 2.5 cm off at the nearest (tick 95)
  [FAIL] HEAVY GB1 ok :: heavy, sneak, shield_back heater_shield: -6.0 cm off at the nearest (tick 30)
  [FAIL] HEAVY GB2 ok :: heavy, sneak, shield_back heater_shield: its middle 5.2 cm off (tick 95), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, sneak, shield_back heater_shield: its middle 5.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, sit, stow_hip arming_sword: -0.6 cm off at the nearest (tick 75)
  [FAIL] HEAVY GB1 ok :: heavy, sit, shield_back heater_shield: -3.2 cm off at the nearest (tick 125)
  [FAIL] HEAVY GB2 ok :: heavy, sit, shield_back heater_shield: its middle 9.7 cm off (tick 115), socket (0.38, -0.14, -0.02)
  [FAIL] HEAVY GB4 ok :: heavy, sit, shield_back heater_shield: its middle 9.7 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, fall, stow_hip arming_sword: 1.7 cm off at the nearest (tick 30)
  [FAIL] HEAVY GB1 ok :: heavy, fall, shield_back heater_shield: -6.0 cm off at the nearest (tick 40)
  [FAIL] HEAVY GB2 ok :: heavy, fall, shield_back heater_shield: its middle 5.2 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, fall, shield_back heater_shield: its middle 5.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, swim, stow_hip arming_sword: 0.4 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB1 ok :: heavy, swim, shield_back heater_shield: -5.3 cm off at the nearest (tick 125)
  [FAIL] HEAVY GB2 ok :: heavy, swim, shield_back heater_shield: its middle 5.8 cm off (tick 120), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, swim, shield_back heater_shield: its middle 5.8 cm from his back
... last lines:
  [FAIL] HEAVY GB1 ok :: heavy, gallop, shield_back heater_shield: -6.0 cm off at the nearest (tick 130)
  [FAIL] HEAVY GB2 ok :: heavy, gallop, shield_back heater_shield: its middle 5.2 cm off (tick 235), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, gallop, shield_back heater_shield: its middle 5.2 cm from his back
SCRIPT ERROR: Invalid access to property or key 'gambeson' on a base object of type 'Dictionary'.
          at: dressed (res://tools/motion/stand_sheet.gd:58)
          GDScript backtrace (most recent call first):
              [0] dressed (res://tools/motion/stand_sheet.gd:58)
              [1] _run (res://rig/tests/test_gear_on_back.gd:95)
SCRIPT ERROR: Invalid access to property or key 'rig' on a base object of type 'Nil'.
          at: _run (res://rig/tests/test_gear_on_back.gd:97)
          GDScript backtrace (most recent call first):
              [0] _run (res://rig/tests/test_gear_on_back.gd:97)
```

probe_gear_heavy [--fixed-fps 60] @ 1dead36c, lines asked for:
```
  [FAIL] HEAVY GB1 ok :: heavy, stand, stow_hip arming_sword: -0.0 cm off at the nearest (tick 5)
  [FAIL] HEAVY GB1 ok :: heavy, stand, shield_back heater_shield: -5.5 cm off at the nearest (tick 85)
  [FAIL] HEAVY GB2 ok :: heavy, stand, shield_back heater_shield: its middle 5.5 cm off (tick 15), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, stand, shield_back heater_shield: its middle 5.5 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, walk, stow_hip arming_sword: -0.0 cm off at the nearest (tick 25)
  [FAIL] HEAVY GB1 ok :: heavy, walk, shield_back heater_shield: -5.6 cm off at the nearest (tick 120)
  [FAIL] HEAVY GB2 ok :: heavy, walk, shield_back heater_shield: its middle 5.8 cm off (tick 120), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, walk, shield_back heater_shield: its middle 5.8 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, run, stow_hip arming_sword: -0.4 cm off at the nearest (tick 85)
  [FAIL] HEAVY GB1 ok :: heavy, run, shield_back heater_shield: -6.0 cm off at the nearest (tick 115)
  [FAIL] HEAVY GB2 ok :: heavy, run, shield_back heater_shield: its middle 5.2 cm off (tick 115), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, run, shield_back heater_shield: its middle 5.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, sprint, stow_hip arming_sword: 0.1 cm off at the nearest (tick 130)
  [FAIL] HEAVY GB1 ok :: heavy, sprint, shield_back heater_shield: -6.0 cm off at the nearest (tick 75)
  [FAIL] HEAVY GB2 ok :: heavy, sprint, shield_back heater_shield: its middle 5.2 cm off (tick 90), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, sprint, shield_back heater_shield: its middle 5.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, back, stow_hip arming_sword: 1.2 cm off at the nearest (tick 25)
  [FAIL] HEAVY GB1 ok :: heavy, back, shield_back heater_shield: -4.8 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB2 ok :: heavy, back, shield_back heater_shield: its middle 6.8 cm off (tick 125), socket (0.0, 0.0, -0.01)
  [FAIL] HEAVY GB4 ok :: heavy, back, shield_back heater_shield: its middle 6.8 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, crouch, stow_hip arming_sword: -0.6 cm off at the nearest (tick 45)
  [FAIL] HEAVY GB1 ok :: heavy, crouch, shield_back heater_shield: -6.0 cm off at the nearest (tick 25)
  [FAIL] HEAVY GB2 ok :: heavy, crouch, shield_back heater_shield: its middle 5.2 cm off (tick 25), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, crouch, shield_back heater_shield: its middle 5.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, sneak, stow_hip arming_sword: 2.5 cm off at the nearest (tick 95)
  [FAIL] HEAVY GB1 ok :: heavy, sneak, shield_back heater_shield: -6.0 cm off at the nearest (tick 30)
  [FAIL] HEAVY GB2 ok :: heavy, sneak, shield_back heater_shield: its middle 5.2 cm off (tick 95), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, sneak, shield_back heater_shield: its middle 5.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, sit, stow_hip arming_sword: -0.6 cm off at the nearest (tick 75)
  [FAIL] HEAVY GB1 ok :: heavy, sit, shield_back heater_shield: -3.2 cm off at the nearest (tick 125)
  [FAIL] HEAVY GB2 ok :: heavy, sit, shield_back heater_shield: its middle 9.7 cm off (tick 115), socket (0.38, -0.14, -0.02)
  [FAIL] HEAVY GB4 ok :: heavy, sit, shield_back heater_shield: its middle 9.7 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, fall, stow_hip arming_sword: 1.7 cm off at the nearest (tick 30)
  [FAIL] HEAVY GB1 ok :: heavy, fall, shield_back heater_shield: -6.0 cm off at the nearest (tick 40)
  [FAIL] HEAVY GB2 ok :: heavy, fall, shield_back heater_shield: its middle 5.2 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, fall, shield_back heater_shield: its middle 5.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, swim, stow_hip arming_sword: 0.4 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB1 ok :: heavy, swim, shield_back heater_shield: -5.3 cm off at the nearest (tick 125)
  [FAIL] HEAVY GB2 ok :: heavy, swim, shield_back heater_shield: its middle 5.8 cm off (tick 120), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, swim, shield_back heater_shield: its middle 5.8 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, halt, stow_hip arming_sword: 2.3 cm off at the nearest (tick 25)
  [FAIL] HEAVY GB1 ok :: heavy, halt, shield_back heater_shield: -5.5 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB2 ok :: heavy, halt, shield_back heater_shield: its middle 5.4 cm off (tick 5), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, halt, shield_back heater_shield: its middle 5.4 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, trot, stow_hip arming_sword: 3.2 cm off at the nearest (tick 55)
  [FAIL] HEAVY GB1 ok :: heavy, trot, shield_back heater_shield: -6.0 cm off at the nearest (tick 140)
  [FAIL] HEAVY GB2 ok :: heavy, trot, shield_back heater_shield: its middle 5.2 cm off (tick 70), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, trot, shield_back heater_shield: its middle 5.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy, gallop, stow_hip arming_sword: 2.4 cm off at the nearest (tick 80)
  [FAIL] HEAVY GB1 ok :: heavy, gallop, shield_back heater_shield: -6.0 cm off at the nearest (tick 130)
  [FAIL] HEAVY GB2 ok :: heavy, gallop, shield_back heater_shield: its middle 5.2 cm off (tick 235), socket (0.0, 0.0, 0.0)
  [FAIL] HEAVY GB4 ok :: heavy, gallop, shield_back heater_shield: its middle 5.2 cm from his back
```

**test_gear_through_play [--fixed-fps 60]** @ 1dead36c (rc=1, 44 s)
```
  [FAIL] GP2 :: laid anew at "sit": up to 3.9 cm from where it belongs, its middle 0.5 cm further behind him
GEAR THROUGH PLAY: 14 checks, 1 failed
```
