# Result 0101_014558_weapons-armed-older-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-older-armed @ 6cd69060; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites probe_gear_armed, test_gear_through_play, 01:47 UTC. **What is not named here is free.**

**Old against new (6cd69060 against b621e511), the probe's 104 lines: the same three red, and no number differs by more than 1 cm.** Red in both: GB1, the short sword at the hip under the cloak (heavy_mail_cloak) at halt, trot and gallop, 6.3 to 6.8 cm off. What the new code mends for this man is in test_gear_through_play: old 13 of 14 (GP2, laid anew while he sits: 4.3 cm off), new 14 of 14.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_gear_armed [--fixed-fps 60] | 6cd69060 | pass | 50 | 3.5 | 0 |
| test_gear_through_play [--fixed-fps 60] | 6cd69060 | **FAIL** rc=1 | 38 | 3.5 | 0 |

probe_gear_armed [--fixed-fps 60] @ 6cd69060, lines asked for:
```
  [FAIL] HEAVY GB1 ok :: heavy_armed, stand, stow_hip arming_sword: -0.0 cm off at the nearest (tick 5)
  [FAIL] HEAVY GB1 ok :: heavy_armed, stand, shield_back heater_shield: -5.6 cm off at the nearest (tick 85)
  [FAIL] HEAVY GB2 ok :: heavy_armed, stand, shield_back heater_shield: its middle 5.2 cm off (tick 90), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, stand, shield_back heater_shield: its middle 5.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_armed, walk, stow_hip arming_sword: -0.0 cm off at the nearest (tick 25)
  [FAIL] HEAVY GB1 ok :: heavy_armed, walk, shield_back heater_shield: -5.8 cm off at the nearest (tick 95)
  [FAIL] HEAVY GB2 ok :: heavy_armed, walk, shield_back heater_shield: its middle 5.1 cm off (tick 95), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, walk, shield_back heater_shield: its middle 5.1 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_armed, run, stow_hip arming_sword: -0.4 cm off at the nearest (tick 85)
  [FAIL] HEAVY GB1 ok :: heavy_armed, run, shield_back heater_shield: -6.0 cm off at the nearest (tick 20)
  [FAIL] HEAVY GB2 ok :: heavy_armed, run, shield_back heater_shield: its middle 4.9 cm off (tick 20), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, run, shield_back heater_shield: its middle 4.9 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_armed, sprint, stow_hip arming_sword: 0.1 cm off at the nearest (tick 130)
  [FAIL] HEAVY GB1 ok :: heavy_armed, sprint, shield_back heater_shield: -6.0 cm off at the nearest (tick 85)
  [FAIL] HEAVY GB2 ok :: heavy_armed, sprint, shield_back heater_shield: its middle 4.9 cm off (tick 15), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, sprint, shield_back heater_shield: its middle 4.9 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_armed, back, stow_hip arming_sword: 1.2 cm off at the nearest (tick 25)
  [FAIL] HEAVY GB1 ok :: heavy_armed, back, shield_back heater_shield: -4.8 cm off at the nearest (tick 65)
  [FAIL] HEAVY GB2 ok :: heavy_armed, back, shield_back heater_shield: its middle 5.9 cm off (tick 20), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, back, shield_back heater_shield: its middle 5.9 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_armed, crouch, stow_hip arming_sword: -0.6 cm off at the nearest (tick 45)
  [FAIL] HEAVY GB1 ok :: heavy_armed, crouch, shield_back heater_shield: -6.0 cm off at the nearest (tick 10)
  [FAIL] HEAVY GB2 ok :: heavy_armed, crouch, shield_back heater_shield: its middle 4.9 cm off (tick 10), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, crouch, shield_back heater_shield: its middle 4.9 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_armed, sneak, stow_hip arming_sword: 2.5 cm off at the nearest (tick 95)
  [FAIL] HEAVY GB1 ok :: heavy_armed, sneak, shield_back heater_shield: -6.0 cm off at the nearest (tick 145)
  [FAIL] HEAVY GB2 ok :: heavy_armed, sneak, shield_back heater_shield: its middle 4.9 cm off (tick 35), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, sneak, shield_back heater_shield: its middle 4.9 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_armed, sit, stow_hip arming_sword: -0.6 cm off at the nearest (tick 75)
  [FAIL] HEAVY GB1 ok :: heavy_armed, sit, shield_back heater_shield: -3.5 cm off at the nearest (tick 125)
  [FAIL] HEAVY GB2 ok :: heavy_armed, sit, shield_back heater_shield: its middle 9.5 cm off (tick 85), socket (0.37, -0.14, -0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, sit, shield_back heater_shield: its middle 9.5 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_armed, fall, stow_hip arming_sword: 1.7 cm off at the nearest (tick 30)
  [FAIL] HEAVY GB1 ok :: heavy_armed, fall, shield_back heater_shield: -6.0 cm off at the nearest (tick 40)
  [FAIL] HEAVY GB2 ok :: heavy_armed, fall, shield_back heater_shield: its middle 4.9 cm off (tick 5), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, fall, shield_back heater_shield: its middle 4.9 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_armed, swim, stow_hip arming_sword: 0.4 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB1 ok :: heavy_armed, swim, shield_back heater_shield: -5.6 cm off at the nearest (tick 70)
  [FAIL] HEAVY GB2 ok :: heavy_armed, swim, shield_back heater_shield: its middle 5.1 cm off (tick 120), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, swim, shield_back heater_shield: its middle 5.1 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_armed, halt, stow_hip arming_sword: 2.3 cm off at the nearest (tick 25)
  [FAIL] HEAVY GB1 ok :: heavy_armed, halt, shield_back heater_shield: -5.6 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB2 ok :: heavy_armed, halt, shield_back heater_shield: its middle 5.0 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, halt, shield_back heater_shield: its middle 5.0 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_armed, trot, stow_hip arming_sword: 3.2 cm off at the nearest (tick 55)
  [FAIL] HEAVY GB1 ok :: heavy_armed, trot, shield_back heater_shield: -6.0 cm off at the nearest (tick 140)
  [FAIL] HEAVY GB2 ok :: heavy_armed, trot, shield_back heater_shield: its middle 4.9 cm off (tick 110), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, trot, shield_back heater_shield: its middle 4.9 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_armed, gallop, stow_hip arming_sword: 2.4 cm off at the nearest (tick 80)
  [FAIL] HEAVY GB1 ok :: heavy_armed, gallop, shield_back heater_shield: -0.2 cm off at the nearest (tick 130)
  [FAIL] HEAVY GB2 ok :: heavy_armed, gallop, shield_back heater_shield: its middle 8.2 cm off (tick 250), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_armed, gallop, shield_back heater_shield: its middle 8.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, stand, stow_hip arming_sword: 1.3 cm off at the nearest (tick 30)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, stand, shield_back heater_shield: -5.2 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, stand, shield_back heater_shield: its middle 5.6 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, stand, shield_back heater_shield: its middle 5.6 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, walk, stow_hip arming_sword: 2.9 cm off at the nearest (tick 140)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, walk, shield_back heater_shield: -5.5 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, walk, shield_back heater_shield: its middle 5.5 cm off (tick 45), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, walk, shield_back heater_shield: its middle 5.5 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, run, stow_hip arming_sword: 2.5 cm off at the nearest (tick 85)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, run, shield_back heater_shield: -6.4 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, run, shield_back heater_shield: its middle 5.5 cm off (tick 105), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, run, shield_back heater_shield: its middle 5.5 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, sprint, stow_hip arming_sword: 2.9 cm off at the nearest (tick 105)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, sprint, shield_back heater_shield: -13.8 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, sprint, shield_back heater_shield: its middle 5.3 cm off (tick 0), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, sprint, shield_back heater_shield: its middle 5.3 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, back, stow_hip arming_sword: 3.8 cm off at the nearest (tick 25)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, back, shield_back heater_shield: -5.2 cm off at the nearest (tick 75)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, back, shield_back heater_shield: its middle 5.6 cm off (tick 75), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, back, shield_back heater_shield: its middle 5.6 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, crouch, stow_hip arming_sword: 1.7 cm off at the nearest (tick 95)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, crouch, shield_back heater_shield: -5.2 cm off at the nearest (tick 10)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, crouch, shield_back heater_shield: its middle 5.5 cm off (tick 10), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, crouch, shield_back heater_shield: its middle 5.5 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, sneak, stow_hip arming_sword: 5.6 cm off at the nearest (tick 125)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, sneak, shield_back heater_shield: -5.4 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, sneak, shield_back heater_shield: its middle 5.6 cm off (tick 140), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, sneak, shield_back heater_shield: its middle 5.6 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, sit, stow_hip arming_sword: 2.1 cm off at the nearest (tick 75)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, sit, shield_back heater_shield: -4.9 cm off at the nearest (tick 105)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, sit, shield_back heater_shield: its middle 8.2 cm off (tick 115), socket (0.34, -0.11, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, sit, shield_back heater_shield: its middle 8.2 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, fall, stow_hip arming_sword: 4.6 cm off at the nearest (tick 30)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, fall, shield_back heater_shield: -5.2 cm off at the nearest (tick 5)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, fall, shield_back heater_shield: its middle 5.5 cm off (tick 5), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, fall, shield_back heater_shield: its middle 5.5 cm from his back
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, swim, stow_hip arming_sword: 2.2 cm off at the nearest (tick 15)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, swim, shield_back heater_shield: -5.9 cm off at the nearest (tick 10)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, swim, shield_back heater_shield: its middle 5.6 cm off (tick 5), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, swim, shield_back heater_shield: its middle 5.6 cm from his back
  [FAIL] HEAVY GB1 RED :: heavy_mail_cloak, halt, stow_hip arming_sword: 6.3 cm off at the nearest (tick 145)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, halt, shield_back heater_shield: -8.5 cm off at the nearest (tick 0)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, halt, shield_back heater_shield: its middle 5.5 cm off (tick 5), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, halt, shield_back heater_shield: its middle 5.5 cm from his back
  [FAIL] HEAVY GB1 RED :: heavy_mail_cloak, trot, stow_hip arming_sword: 6.8 cm off at the nearest (tick 35)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, trot, shield_back heater_shield: -6.9 cm off at the nearest (tick 135)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, trot, shield_back heater_shield: its middle 5.7 cm off (tick 100), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, trot, shield_back heater_shield: its middle 5.7 cm from his back
  [FAIL] HEAVY GB1 RED :: heavy_mail_cloak, gallop, stow_hip arming_sword: 6.7 cm off at the nearest (tick 95)
  [FAIL] HEAVY GB1 ok :: heavy_mail_cloak, gallop, shield_back heater_shield: -5.8 cm off at the nearest (tick 260)
  [FAIL] HEAVY GB2 ok :: heavy_mail_cloak, gallop, shield_back heater_shield: its middle 5.7 cm off (tick 130), socket (0.0, 0.0, 0.01)
  [FAIL] HEAVY GB4 ok :: heavy_mail_cloak, gallop, shield_back heater_shield: its middle 5.7 cm from his back
GEAR ON BACK: 104 checks, 0 failed
```

**test_gear_through_play [--fixed-fps 60]** @ 6cd69060 (rc=1, 38 s)
```
  [FAIL] GP2 :: laid anew at "sit": up to 4.3 cm from where it belongs, its middle 0.4 cm further behind him
GEAR THROUGH PLAY: 14 checks, 1 failed
```
