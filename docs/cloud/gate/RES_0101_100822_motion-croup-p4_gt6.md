# Result 0101_100822_motion-croup-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-motion-croupjoin @ 285e6430; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites table_gear_on_back, test_gear_on_back, test_cloak_rider, test_cloak_under_board, test_roll_cloak, test_arms_worn, test_cloak_statures, 10:09 UTC. **What is not named here is free.**

**test_cloak_rider on 285e6430: CR4 red at the trot, NEW: the hem goes 10.2 cm into her croup.** At the canter 3.1 cm (allowed), halt and gallop 0. Before this hem it was 0.0 at every gait (SK's join 64174805, run here this morning); 91a5118e and 83268718 were green too. So where the hem now lies on the croup, it does not follow her back's rise and fall at the trot. The other 14 rows green.

**table_gear_on_back on 285e6430: 0 new, 26 red, the same 26 known ones as on WEAPONS' 67e29cfa beneath it** (one of them 12.4 in place of 12.5). One open row is gone with your change: the recurve bow under the cloak at a gallop (was 6.0 cm under his skin). The rc 1 is the known rows.

**test_cloak_under_board on 285e6430: 53 green, 11 red, nothing new.** The same eleven rows as on your 83268718 (GT9), every one a roll, with the same numbers to one cell and a tenth of a centimetre: CB1 for heater, kite with mail and the round shield on the short woman, ahead, back and left; CB2 for the short woman rolling ahead (11.2 cm) and left (27.5 cm). The new hem has not touched them.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| table_gear_on_back [--fixed-fps 60] | 285e6430 | **FAIL** rc=1 | 193 | 3.7 | 0 |
| test_gear_on_back [--fixed-fps 60] | 285e6430 | pass | 62 | 3.7 | 0 |
| test_cloak_rider [--fixed-fps 60] | 285e6430 | **FAIL** rc=1 | 40 | 3.7 | 0 |
| test_cloak_under_board [--fixed-fps 60] | 285e6430 | **FAIL** rc=1 | 313 | 3.7 | 0 |
| test_roll_cloak | 285e6430 | pass | 54 | 3.7 | 0 |
| test_arms_worn [--fixed-fps 60] | 285e6430 | pass | 40 | 3.7 | 0 |
| test_cloak_statures [--fixed-fps 60] | 285e6430 | pass | 78 | 3.8 | 0 |

**table_gear_on_back [--fixed-fps 60]** @ 285e6430 (rc=1, 193 s)
```
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] GB2 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: its middle 12.8 cm off (tick 95), socket (0.0, 0.01, 0.01) (known: 12.8, before 0.0)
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
GEAR ON BACK: 1295 checks, 26 failed
```

table_gear_on_back [--fixed-fps 60] @ 285e6430, lines asked for:
```
GEAR ON BACK: 1295 checks, 26 failed
```

**test_cloak_rider [--fixed-fps 60]** @ 285e6430 (rc=1, 40 s)
```
  [FAIL] CR4 trot: the hem 0.102 m into her croup at most
```

**test_cloak_under_board [--fixed-fps 60]** @ 285e6430 (rc=1, 313 s)
```
  [FAIL] CB1 heater, roll_ahead: at most 201 cells of cloth before the shield, 16.3 cm (tick 16); a calf -13.1 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm; of the gown 6 cells at most, 0.3 on the mean (were 10, 0.6)
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 12.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm; of the gown 17 cells at most, 0.6 on the mean (were 19, 0.7)
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf -4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm; of the gown 20 cells at most, 0.6 on the mean (were 17, 1.0)
  [FAIL] CB1 kite, mail, roll_ahead: at most 143 cells of cloth before the shield, 14.8 cm (tick 17); a calf -14.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm; of the gown 7 cells at most, 0.2 on the mean (were 13, 0.5)
  [FAIL] CB1 kite, mail, roll_back: at most 126 cells of cloth before the shield, 17.9 cm (tick 14); a calf 8.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm; of the gown 20 cells at most, 0.6 on the mean (were 19, 0.5)
  [FAIL] CB1 kite, mail, roll_left: at most 152 cells of cloth before the shield, 14.6 cm (tick 18); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm; of the gown 18 cells at most, 0.6 on the mean (were 16, 0.6)
  [FAIL] CB1 round, short woman, roll_ahead: at most 234 cells of cloth before the shield, 21.4 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm; of the gown 11 cells at most, 0.7 on the mean (were 7, 0.1)
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 258 cells of cloth before the shield, 28.2 cm (tick 15); a calf 4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 217 cells, 22.1 cm, calf 8.8 cm; of the gown 21 cells at most, 0.6 on the mean (were 13, 0.3)
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm; of the gown 17 cells at most, 1.0 on the mean (were 8, 0.3)
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```
