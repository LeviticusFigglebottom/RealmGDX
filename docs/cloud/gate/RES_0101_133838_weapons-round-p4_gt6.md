# Result 0101_133838_weapons-round-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-waster-p4 @ 8f9e2e32; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites table_gear_on_back, test_gear_on_back, test_board_air, test_at_ease, 13:41 UTC. **What is not named here is free.**

**table_gear_on_back on 8f9e2e32: 27 red, 1 NEW: GB6, the round shield's man at a swim, his arming sword 6.0 cm under his skin** (4 allowed). It is the same thing that stands as open for the buckler, the hatchet and the short heater's man (6.0 each), so it came to light because the round shield is now the game's own. The other 26 are the known ones of 67e29cfa, to a millimetre.

**test_board_air on 8f9e2e32: 8 red, every one the game's own round shield (told as "buckler"). On 67e29cfa the suite was green because its round row measured the heater a second time; this is the first time the round one is looked at, so nothing says that it was ever better. The kite and the heater have nothing new.**
- BA3, the sword at his hip stands in the buckler on his back: 1.8 to 2.2 cm standing, halted and at a gallop, over a bow too; **5.8 cm when he walks**;
- BA1, over a bow and under a cloak, standing: 7.5 cm of air at its top where it has 0.6 without the bow.
**test_gear_on_back green.** test_at_ease follows.

**test_at_ease on 8f9e2e32: 1211 of 1216, five red, OLDER: since 277c4c8e (the scabbard closer to his leg beside a tall board; GT10, 0101_072044), to a tenth of a centimetre:** the hip sword 2.1 cm in the ground when he sits (small, robe); riding, the tall one's sword 5.8 cm off him with the heater; the robe running and sprinting, the battle axe 6.0 and 5.9 cm in the skirt with the kite. The one thing that is the round shield's: the robe's mace is 3.8 cm off him at the most, where the worst was 3.2.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| table_gear_on_back [--fixed-fps 60] | 8f9e2e32 | **FAIL** rc=1 | 207 | 3.7 | 0 |
| test_gear_on_back [--fixed-fps 60] | 8f9e2e32 | pass | 60 | 3.7 | 0 |
| test_board_air [--fixed-fps 60] | 8f9e2e32 | **FAIL** rc=8 | 68 | 3.7 | 0 |
| test_at_ease [--fixed-fps 60] | 8f9e2e32 | **FAIL** rc=1 | 185 | 3.8 | 0 |

**table_gear_on_back [--fixed-fps 60]** @ 8f9e2e32 (rc=1, 207 s)
```
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] GB2 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: its middle 12.8 cm off (tick 95), socket (0.0, 0.01, 0.01) (known: 12.8, before 0.0)
  [FAIL] NEW GB6 :: round, swim, stow_hip arming_sword: 6.0 cm under his skin (tick 45)
  [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] GB2 :: kite_cloak, gallop, shield_back kite_shield: its middle 12.8 cm off (tick 95), socket (0.0, 0.01, 0.01) (known: 12.8, before 0.0)
  [FAIL] GB1 :: heater_cloak, walk, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125) (known: 6.8, before 0.0)
  [FAIL] GB1 :: heater_cloak, back, stow_hip arming_sword: 6.4 cm off at the nearest (tick 75) (known: 6.4, before 0.0)
  [FAIL] GB2 :: heater_cloak, sit, shield_back heater_shield: its middle 12.4 cm off (tick 20), socket (0.35, -0.06, 0.01) (known: 12.5, before 0.0)
  [FAIL] GB2 :: heater_short, sit, shield_back heater_shield: its middle 14.8 cm off (tick 30), socket (0.4, -0.02, -0.01) (known: 14.8, before 14.8)
  [FAIL] GB2 :: heater_short, gallop, shield_back heater_shield: its middle 12.5 cm off (tick 235), socket (0.0, 0.0, 0.03) (known: 12.5, before 12.5)
  [FAIL] GB2 :: spear_heater, sit, shield_back heater_shield: its middle 12.6 cm off (tick 5), socket (0.0, 0.08, 0.01) (known: 12.6, before 0.0)
  [FAIL] GB2 :: spear_heater, swim, shield_back heater_shield: its middle 17.3 cm off (tick 35), socket (0.0, 0.0, -0.03) (known: 17.3, before 14.4)
  [FAIL] GB2 :: bow_and_kite, stand, shield_back kite_shield: its middle 13.1 cm off (tick 145), socket (0.0, 0.0, -0.01) (known: 13.1, before 15.9)
  [FAIL] GB2 :: bow_and_kite, walk, shield_back kite_shield: its middle 14.8 cm off (tick 110), socket (0.0, 0.0, 0.0) (known: 14.8, before 16.3)
  [FAIL] GB2 :: bow_and_kite, run, shield_back kite_shield: its middle 18.9 cm off (tick 0), socket (0.0, 0.0, -0.01) (known: 18.9, before 21.0)
  [FAIL] GB4 :: bow_and_kite, run, shield_back kite_shield: its middle 22.1 cm from his back (known: 22.1, before 24.4)
  [FAIL] GB2 :: bow_and_kite, sprint, shield_back kite_shield: its middle 12.2 cm off (tick 55), socket (0.0, 0.0, 0.0) (known: 12.2, before 15.2)
  [FAIL] GB2 :: bow_and_kite, back, shield_back kite_shield: its middle 15.1 cm off (tick 0), socket (0.0, 0.0, -0.01) (known: 15.1, before 16.7)
  [FAIL] GB2 :: bow_and_kite, crouch, shield_back kite_shield: its middle 12.8 cm off (tick 90), socket (0.0, 0.04, 0.0) (known: 12.8, before 14.7)
  [FAIL] GB2 :: bow_and_kite, sneak, shield_back kite_shield: its middle 12.9 cm off (tick 130), socket (0.0, 0.06, 0.0) (known: 12.9, before 14.6)
  [FAIL] GB2 :: bow_and_kite, sit, shield_back kite_shield: its middle 15.0 cm off (tick 35), socket (0.4, 0.15, 0.04) (known: 15.0, before 25.2)
  [FAIL] GB2 :: bow_and_kite, fall, shield_back kite_shield: its middle 12.0 cm off (tick 5), socket (0.0, 0.0, 0.0) (known: 12.0, before 14.6)
  [FAIL] GB2 :: bow_and_kite, swim, shield_back kite_shield: its middle 15.0 cm off (tick 30), socket (0.0, 0.0, 0.0) (known: 15.0, before 16.2)
  [FAIL] GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 12.8 cm off (tick 0), socket (0.0, 0.0, 0.0) (known: 12.8, before 15.4)
  [FAIL] GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 12.0 cm off (tick 75), socket (0.0, 0.0, 0.0) (known: 12.0, before 14.7)
  [FAIL] GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 12.1 cm off (tick 290), socket (0.0, 0.0, 0.0) (known: 12.1, before 15.1)
  [FAIL] GB2 :: dane_and_heater, sit, shield_back heater_shield: its middle 13.6 cm off (tick 35), socket (0.37, 0.01, 0.01) (known: 13.6, before 0.0)
GEAR ON BACK: 1294 checks, 27 failed
```

table_gear_on_back [--fixed-fps 60] @ 8f9e2e32, lines asked for:
```
  [FAIL] NEW GB6 :: round, swim, stow_hip arming_sword: 6.0 cm under his skin (tick 45)
GEAR ON BACK: 1294 checks, 27 failed
```

**test_board_air [--fixed-fps 60]** @ 8f9e2e32 (rc=8, 68 s)
```
  [FAIL] BA3 :: buckler, stand: the sword at his hip is 1.9 cm in the board
  [FAIL] BA3 :: buckler, walk: the sword at his hip is 5.8 cm in the board
  [FAIL] BA3 :: buckler, halt: the sword at his hip is 1.8 cm in the board
  [FAIL] BA3 :: buckler, gallop: the sword at his hip is 2.0 cm in the board
  [FAIL] BA3 :: buckler +bow, stand: the sword at his hip is 2.1 cm in the board
  [FAIL] BA3 :: buckler +bow, walk: the sword at his hip is 2.0 cm in the board
  [FAIL] BA3 :: buckler +bow, halt: the sword at his hip is 2.2 cm in the board
  [FAIL] BA1 :: buckler +bow +cloak, stand: air under it 7.5 cm at the top, 2.1 in the middle, 15.3 at the foot; with no bow 0.6, 3.4, 18.8
BOARD AIR: 97 checks, 8 failed, 7 open and known
```

**test_at_ease [--fixed-fps 60]** @ 8f9e2e32 (rc=1, 185 s)
```
  [FAIL] small: sit stow_hip is off the ground -- -2.1 cm
  [FAIL] tall: ride arms_hip touches him -- off him 5.8 cm (arming_sword heater_shield), into him 0.0 cm (war_hammer ; torso, -25 cm under the seat's middle)
  [FAIL] robe: run stow_hip touches him -- off him 3.8 cm (flanged_mace round_shield), into him 6.0 cm (battle_axe kite_shield; skirt, 36 cm under the seat's middle)
  [FAIL] robe: sprint stow_hip touches him -- off him 3.9 cm (flanged_mace round_shield), into him 5.9 cm (battle_axe kite_shield; skirt, 36 cm under the seat's middle)
  [FAIL] robe: sit stow_hip is off the ground -- -2.1 cm
```
