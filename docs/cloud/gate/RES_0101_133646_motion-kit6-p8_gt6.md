# Result 0101_133646_motion-kit6-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-motion-kitseat-p8 @ 92d96d53; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites table_gear_on_back, test_kit_rider, test_board_air, 13:38 UTC. **What is not named here is free.**

**table_gear_on_back on 92d96d53: 27 red, 6 NEW, all in the saddle; 20 on 96d9333e before it.** Every shield without a bow beneath is right again, and so is the short man's bow.

| NEW, GB2, allowed 12 cm | halt | trot | gallop |
|---|---|---|---|
| bow and kite, the kite's middle | 16.8 (26.8 on 96d9333e, 12.8 on 285e6430) | 15.9 (23.6, 12.0) | 16.0 (14.9, 12.1) |
| crossbow, kite and cloak: the thing beneath, `arms_back recurve_bow` | 12.4 | 14.8 | 13.9 |

The second line is new altogether: the thing under the board now stands off him in the saddle. On foot nothing has changed.

**test_kit_rider on 92d96d53: 209 green, 28 red (96d9333e at GT7: 211 and 26); every line stands below.** Against that run:
- **gone, 6:** KR1 heater_bow_small (halt, walk), KR1 kite (trot, canter), KR3 bow (walk, canter);
- **new, 8:** KR2, the board in the horse at the canter, 4.1 to 4.6 cm: heater, heater_small, kite_small, and heater_bow at the trot 4.3; KR1 heater (halt, walk) 18.3 cm off his back, 14.5 on foot; KR1 kite_large_bow (trot 26.0, canter 31.9), 27.5 on foot.
So with less lift the boards touch her at the canter, each only a few millimetres over what is allowed; the tower's four rows and the cloak's (KR3, 4.4 to 5.3 cm) are as they were.

**test_board_air on 92d96d53: 12 red (8 different rows), all NEW but one, and WORSE than on 96d9333e, where it was the heater over a cloak at a halt alone (6.9 cm). On the standing horse the cloak now comes through the board:**

| BA2, in what is beneath | halt | gallop |
|---|---|---|
| kite with cloak | 17.1 cm | |
| kite, bow, cloak | 18.2 | |
| heater with cloak | 16.4 (was 6.9) | |
| heater, bow, cloak | 18.8 | |
| kite alone | 4.7 | 4.7 |
| heater alone | 5.0 | 5.1 |

So what the table gains by less lift the cloak pays for: this is the picture of the cloak through the shield, in the saddle.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| table_gear_on_back [--fixed-fps 60] | 92d96d53 | **FAIL** rc=1 | 215 | 3.9 | 0 |
| test_kit_rider [--fixed-fps 60] | 92d96d53 | **FAIL** rc=1 | 116 | 3.9 | 0 |
| test_board_air [--fixed-fps 60] | 92d96d53 | **FAIL** rc=12 | 78 | 3.9 | 0 |

**table_gear_on_back [--fixed-fps 60]** @ 92d96d53 (rc=1, 215 s)
```
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, halt, arms_back recurve_bow: its middle 12.4 cm off (tick 5), socket (0.0, 0.01, 0.0)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, trot, arms_back recurve_bow: its middle 14.8 cm off (tick 135), socket (0.0, 0.0, 0.0)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, gallop, arms_back recurve_bow: its middle 13.9 cm off (tick 50), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] GB1 :: heater_cloak, walk, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125) (known: 6.8, before 0.0)
  [FAIL] GB1 :: heater_cloak, back, stow_hip arming_sword: 6.4 cm off at the nearest (tick 75) (known: 6.4, before 0.0)
  [FAIL] GB2 :: heater_cloak, sit, shield_back heater_shield: its middle 12.5 cm off (tick 20), socket (0.35, -0.06, 0.01) (known: 12.5, before 0.0)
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
  [FAIL] NEW GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 16.8 cm off (tick 10), socket (0.4, -0.04, -0.02)
  [FAIL] NEW GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 15.9 cm off (tick 60), socket (0.4, -0.15, -0.01)
  [FAIL] NEW GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 16.0 cm off (tick 65), socket (0.4, -0.16, -0.01)
  [FAIL] GB2 :: dane_and_heater, sit, shield_back heater_shield: its middle 13.6 cm off (tick 35), socket (0.37, 0.01, 0.01) (known: 13.6, before 0.0)
GEAR ON BACK: 1295 checks, 27 failed
```

table_gear_on_back [--fixed-fps 60] @ 92d96d53, lines asked for:
```
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, halt, arms_back recurve_bow: its middle 12.4 cm off (tick 5), socket (0.0, 0.01, 0.0)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, trot, arms_back recurve_bow: its middle 14.8 cm off (tick 135), socket (0.0, 0.0, 0.0)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, gallop, arms_back recurve_bow: its middle 13.9 cm off (tick 50), socket (0.0, 0.0, 0.0)
  [FAIL] NEW GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 16.8 cm off (tick 10), socket (0.4, -0.04, -0.02)
  [FAIL] NEW GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 15.9 cm off (tick 60), socket (0.4, -0.15, -0.01)
  [FAIL] NEW GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 16.0 cm off (tick 65), socket (0.4, -0.16, -0.01)
GEAR ON BACK: 1295 checks, 27 failed
```

**test_kit_rider [--fixed-fps 60]** @ 92d96d53 (rc=1, 116 s)
```
  [FAIL] KR3 round_small, halt: the cloak 4.8 cm in her
  [FAIL] KR3 round_small, walk: the cloak 5.3 cm in her
  [FAIL] KR3 round_small, trot: the cloak 4.4 cm in her
  [FAIL] KR3 round_small, canter: the cloak 5.0 cm in her
  [FAIL] KR1 tower, halt: the board 26.6 cm off his back and 5 degrees out at its foot, 19.5 and 19 on foot
  [FAIL] KR1 tower, walk: the board 27.0 cm off his back and 5 degrees out at its foot, 19.5 and 19 on foot
  [FAIL] KR1 tower, trot: the board 24.0 cm off his back and 7 degrees out at its foot, 19.5 and 19 on foot
  [FAIL] KR1 tower, canter: the board 25.6 cm off his back and 7 degrees out at its foot, 19.5 and 19 on foot
  [FAIL] KR1 heater, halt: the board 18.3 cm off his back and 20 degrees out at its foot, 14.5 and 32 on foot
  [FAIL] KR1 heater, walk: the board 18.2 cm off his back and 22 degrees out at its foot, 14.5 and 32 on foot
  [FAIL] KR2 heater, canter: the board 4.2 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, halt: the cloak 4.8 cm in her
  [FAIL] KR3 heater_small, walk: the cloak 5.2 cm in her
  [FAIL] KR3 heater_small, trot: the cloak 4.4 cm in her
  [FAIL] KR2 heater_small, canter: the board 4.6 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, canter: the cloak 4.9 cm in her
  [FAIL] KR2 heater_bow, trot: the board 4.3 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, halt: the cloak 4.8 cm in her
  [FAIL] KR3 heater_bow_small, walk: the cloak 5.3 cm in her
  [FAIL] KR3 heater_bow_small, trot: the cloak 4.4 cm in her
  [FAIL] KR3 heater_bow_small, canter: the cloak 5.0 cm in her
  [FAIL] KR3 kite_small, halt: the cloak 4.9 cm in her
  [FAIL] KR3 kite_small, walk: the cloak 5.2 cm in her
  [FAIL] KR3 kite_small, trot: the cloak 4.4 cm in her
  [FAIL] KR2 kite_small, canter: the board 4.1 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, canter: the cloak 4.9 cm in her
  [FAIL] KR1 kite_large_bow, trot: the board 26.0 cm off his back and 27 degrees out at its foot, 27.5 and 18 on foot
  [FAIL] KR1 kite_large_bow, canter: the board 31.9 cm off his back and 30 degrees out at its foot, 27.5 and 18 on foot
```

test_kit_rider [--fixed-fps 60] @ 92d96d53, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
       round, halt: { "board_in_him": 0.0, "board_in_her": 0.02137657403946, &"leans": 18.7499161435512, &"head": 0.37583062052727, &"foot_up": 0.00074517726898, &"off": 0.14474612474442, &"off_at": 0.12, &"hem_over": 0.03000140190125, &"hem_in": 0.02310481071472 }
  [PASS] KR1 round, halt: the board 14.5 cm off his back and 19 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, halt: the board 2.1 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, halt: the cloak 2.3 cm in her
  [PASS] KR3 round, halt: its hem 3.0 cm over her
       round, walk: { "board_in_him": 0.0, "board_in_her": 0.02571486142965, &"leans": 19.4656289604892, &"head": 0.37171417474747, &"foot_up": 0.00188553333282, &"off": 0.11852154135704, &"off_at": 0.08, &"hem_over": 0.03013634681702, &"hem_in": 0.03314454372113 }
  [PASS] KR1 round, walk: the board 11.9 cm off his back and 19 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, walk: the board 2.6 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, walk: the cloak 3.3 cm in her
  [PASS] KR3 round, walk: its hem 3.0 cm over her
       round, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 19.4656289604892, &"head": 0.35192108154297, &"foot_up": 0.23830950260162, &"off": 0.11894601583481, &"off_at": 0.08, &"hem_over": 0.04109609127045, &"hem_in": 0.03301517413213 }
  [PASS] KR1 round, trot: the board 11.9 cm off his back and 19 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, trot: the cloak 3.3 cm in her
  [PASS] KR3 round, trot: its hem 4.1 cm over her
       round, canter: { "board_in_him": 0.0, "board_in_her": 0.01484935956124, &"leans": 19.4656289604892, &"head": 0.35192108154297, &"foot_up": 0.11145639419556, &"off": 0.11894601583481, &"off_at": 0.08, &"hem_over": 0.03000104427338, &"hem_in": 0.03358525129465 }
  [PASS] KR1 round, canter: the board 11.9 cm off his back and 19 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, canter: the board 1.5 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, canter: the cloak 3.4 cm in her
       round, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 19.4656289604892, &"head": 0.35192108154297, &"foot_up": 0.5429767370224, &"off": 0.11894606053829, &"off_at": 0.08, &"hem_over": 0.03000020980835, &"hem_in": 0.0 }
  [PASS] KR1 round, gallop: the board 11.9 cm off his back and 19 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, gallop: the cloak 0.0 cm in her
       round_small, halt: { "board_in_him": 0.0, "board_in_her": 0.022276196113, &"leans": 25.2269850607181, &"head": 0.36633089184761, &"foot_up": -0.00560343265533, &"off": 0.13547342270613, &"off_at": 0.1, &"hem_over": 0.00071144104004, &"hem_in": 0.04817770469573 }
  [PASS] KR1 round_small, halt: the board 13.5 cm off his back and 25 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, halt: the board 2.2 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 round_small, halt: the cloak 4.8 cm in her
  [PASS] KR3 round_small, halt: its hem 0.1 cm over her
       round_small, walk: { "board_in_him": 0.0, "board_in_her": 0.02232547539931, &"leans": 25.2269850607181, &"head": 0.36633250117302, &"foot_up": -0.00564241409302, &"off": 0.13544268906116, &"off_at": 0.1, &"hem_over": 0.00258803367615, &"hem_in": 0.05300569534302 }
  [PASS] KR1 round_small, walk: the board 13.5 cm off his back and 25 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, walk: the board 2.2 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 round_small, walk: the cloak 5.3 cm in her
  [PASS] KR3 round_small, walk: its hem 0.3 cm over her
       round_small, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 21.0842561007556, &"head": 0.36632466316223, &"foot_up": 0.19115281105042, &"off": 0.12261173129082, &"off_at": 0.1, &"hem_over": 0.03000044822693, &"hem_in": 0.04391066477849 }
  [PASS] KR1 round_small, trot: the board 12.3 cm off his back and 21 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 round_small, trot: the cloak 4.4 cm in her
  [PASS] KR3 round_small, trot: its hem 3.0 cm over her
       round_small, canter: { "board_in_him": 0.0, "board_in_her": 0.00146908271007, &"leans": 21.0842561007556, &"head": 0.36632466316223, &"foot_up": 0.09512639045715, &"off": 0.12261173129082, &"off_at": 0.1, &"hem_over": 0.03000104427338, &"hem_in": 0.04951887497535 }
  [PASS] KR1 round_small, canter: the board 12.3 cm off his back and 21 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, canter: the board 0.1 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 round_small, canter: the cloak 5.0 cm in her
       round_small, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 21.0842561007556, &"head": 0.36632466316223, &"foot_up": 0.47075700759888, &"off": 0.12261182069778, &"off_at": 0.1, &"hem_over": 0.03000020980835, &"hem_in": 0.00845255851746 }
  [PASS] KR1 round_small, gallop: the board 12.3 cm off his back and 21 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round_small, gallop: the cloak 0.8 cm in her
       tower, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 5.49474808581952, &"head": 0.61493480205536, &"foot_up": -0.00049877166748, &"off": 0.26575706899166, &"off_at": 0.12, &"hem_over": 0.03000116348267, &"hem_in": 0.02324575735972 }
  [FAIL] KR1 tower, halt: the board 26.6 cm off his back and 5 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, halt: the cloak 2.3 cm in her
  [PASS] KR3 tower, halt: its hem 3.0 cm over her
       tower, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 5.49474808581952, &"head": 0.6234946846962, &"foot_up": -0.00029945373535, &"off": 0.26977972686291, &"off_at": 0.12, &"hem_over": 0.03014659881592, &"hem_in": 0.03338266886198 }
  [FAIL] KR1 tower, walk: the board 27.0 cm off his back and 5 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, walk: the cloak 3.3 cm in her
  [PASS] KR3 tower, walk: its hem 3.0 cm over her
       tower, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 7.44308128289408, &"head": 0.55918222665787, &"foot_up": 0.00568330287933, &"off": 0.24043801426888, &"off_at": 0.14, &"hem_over": 0.04109692573547, &"hem_in": 0.03260311346788 }
  [FAIL] KR1 tower, trot: the board 24.0 cm off his back and 7 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, trot: the cloak 3.3 cm in her
  [PASS] KR3 tower, trot: its hem 4.1 cm over her
       tower, canter: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 7.44308150559725, &"head": 0.58650255203247, &"foot_up": 0.01811301708221, &"off": 0.25621783733368, &"off_at": 0.14, &"hem_over": 0.03000056743622, &"hem_in": 0.03327897511996 }
  [FAIL] KR1 tower, canter: the board 25.6 cm off his back and 7 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, canter: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, canter: the cloak 3.3 cm in her
       tower, gallop: { "board_in_him": 0.0, "board_in_her": 0.01428328660818, &"leans": 7.3626388433933, &"head": 0.37081265449524, &"foot_up": 0.14478695392609, &"off": 0.15985098481178, &"off_at": 0.14, &"hem_over": 0.03000020980835, &"hem_in": 0.0 }
  [PASS] KR1 tower, gallop: the board 16.0 cm off his back and 7 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, gallop: the board 1.4 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, gallop: the cloak 0.0 cm in her
       heater, halt: { "board_in_him": 0.0, "board_in_her": 0.01347498649206, &"leans": 19.5640371414921, &"head": 0.4207424223423, &"foot_up": 0.01567029953003, &"off": 0.18251052498817, &"off_at": 0.12, &"hem_over": 0.03000128269196, &"hem_in": 0.02340402144652 }
  [FAIL] KR1 heater, halt: the board 18.3 cm off his back and 20 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, halt: the board 1.3 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, halt: the cloak 2.3 cm in her
  [PASS] KR3 heater, halt: its hem 3.0 cm over her
       heater, walk: { "board_in_him": 0.0, "board_in_her": 0.02564664467754, &"leans": 22.0699082367773, &"head": 0.42070806026459, &"foot_up": 0.01555061340332, &"off": 0.18247613310814, &"off_at": 0.12, &"hem_over": 0.030118227005, &"hem_in": 0.03283092242021 }
  [FAIL] KR1 heater, walk: the board 18.2 cm off his back and 22 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, walk: the board 2.6 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, walk: the cloak 3.3 cm in her
  [PASS] KR3 heater, walk: its hem 3.0 cm over her
       heater, trot: { "board_in_him": 0.0, "board_in_her": 0.02042296849764, &"leans": 23.4029902989418, &"head": 0.37170538306236, &"foot_up": 0.18007206916809, &"off": 0.12677705287933, &"off_at": 0.08, &"hem_over": 0.03000116348267, &"hem_in": 0.03329993761503 }
  [PASS] KR1 heater, trot: the board 12.7 cm off his back and 23 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, trot: the board 2.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, trot: the cloak 3.3 cm in her
  [PASS] KR3 heater, trot: its hem 3.0 cm over her
       heater, canter: { "board_in_him": 0.0, "board_in_her": 0.04226349806174, &"leans": 23.4029902989418, &"head": 0.42759793996811, &"foot_up": 0.04363405704498, &"off": 0.14161443710327, &"off_at": 0.12, &"hem_over": 0.03000044822693, &"hem_in": 0.03331578328059 }
  [PASS] KR1 heater, canter: the board 14.2 cm off his back and 23 degrees out at its foot, 14.5 and 32 on foot
  [FAIL] KR2 heater, canter: the board 4.2 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, canter: the cloak 3.3 cm in her
       heater, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 23.4029902989418, &"head": 0.33864751458168, &"foot_up": 0.52703464031219, &"off": 0.12677708268166, &"off_at": 0.08, &"hem_over": 0.03000020980835, &"hem_in": 0.0 }
  [PASS] KR1 heater, gallop: the board 12.7 cm off his back and 23 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, gallop: the cloak 0.0 cm in her
       heater_bare, halt: { "board_in_him": 0.02, "board_in_her": 0.0, &"leans": 5.59444921819323, &"head": 0.36070942878723, &"foot_up": 0.01065957546234, &"off": 0.08324407041073, &"off_at": 0.08 }
  [PASS] KR1 heater_bare, halt: the board 8.3 cm off his back and 6 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, halt: the board 0.0 cm in her, 2.0 in him (2.0 on foot)
       heater_bare, walk: { "board_in_him": 0.02, "board_in_her": 0.0, &"leans": 7.22821472212542, &"head": 0.37020790576935, &"foot_up": 0.01600456237793, &"off": 0.08330342173576, &"off_at": 0.08 }
  [PASS] KR1 heater_bare, walk: the board 8.3 cm off his back and 7 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, walk: the board 0.0 cm in her, 2.0 in him (2.0 on foot)
       heater_bare, trot: { "board_in_him": 0.02, "board_in_her": 0.0284997004729, &"leans": 12.9529435282842, &"head": 0.41012927889824, &"foot_up": 0.07269775867462, &"off": 0.09243297576904, &"off_at": 0.1 }
  [PASS] KR1 heater_bare, trot: the board 9.2 cm off his back and 13 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, trot: the board 2.8 cm in her, 2.0 in him (2.0 on foot)
       heater_bare, canter: { "board_in_him": 0.0, "board_in_her": 0.02111390553988, &"leans": 12.6114037908123, &"head": 0.41197919845581, &"foot_up": 0.02009034156799, &"off": 0.0847160667181, &"off_at": 0.08 }
  [PASS] KR1 heater_bare, canter: the board 8.5 cm off his back and 13 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, canter: the board 2.1 cm in her, 0.0 in him (2.0 on foot)
       heater_bare, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 12.9529435282842, &"head": 0.32972440123558, &"foot_up": 0.36615180969238, &"off": 0.07315662503242, &"off_at": 0.06 }
  [PASS] KR1 heater_bare, gallop: the board 7.3 cm off his back and 13 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, gallop: the board 0.0 cm in her, 0.0 in him (2.0 on foot)
       heater_small, halt: { "board_in_him": 0.0, "board_in_her": 0.01354864102144, &"leans": 23.298441033427, &"head": 0.43756100535393, &"foot_up": 0.00187814235687, &"off": 0.12044934183359, &"off_at": 0.14, &"hem_over": 0.00071156024933, &"hem_in": 0.04800224688745 }
  [PASS] KR1 heater_small, halt: the board 12.0 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, halt: the board 1.4 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, halt: the cloak 4.8 cm in her
  [PASS] KR3 heater_small, halt: its hem 0.1 cm over her
       heater_small, walk: { "board_in_him": 0.0, "board_in_her": 0.02992943250216, &"leans": 23.2944084510393, &"head": 0.43730342388153, &"foot_up": 0.00082099437714, &"off": 0.12047259509563, &"off_at": 0.14, &"hem_over": 0.00255298614502, &"hem_in": 0.05161289101647 }
  [PASS] KR1 heater_small, walk: the board 12.0 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, walk: the board 3.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, walk: the cloak 5.2 cm in her
  [PASS] KR3 heater_small, walk: its hem 0.3 cm over her
       heater_small, trot: { "board_in_him": 0.0, "board_in_her": 0.02761332744207, &"leans": 22.6434514371038, &"head": 0.37850192189217, &"foot_up": 0.1223611831665, &"off": 0.13752195239067, &"off_at": 0.1, &"hem_over": 0.03000116348267, &"hem_in": 0.04397280032818 }
  [PASS] KR1 heater_small, trot: the board 13.8 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, trot: the board 2.8 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, trot: the cloak 4.4 cm in her
  [PASS] KR3 heater_small, trot: its hem 3.0 cm over her
       heater_small, canter: { "board_in_him": 0.0, "board_in_her": 0.04588176287138, &"leans": 22.8280714848913, &"head": 0.41194123029709, &"foot_up": 0.0190304517746, &"off": 0.13752193748951, &"off_at": 0.1, &"hem_over": 0.03000068664551, &"hem_in": 0.04927447759188 }
  [PASS] KR1 heater_small, canter: the board 13.8 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [FAIL] KR2 heater_small, canter: the board 4.6 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, canter: the cloak 4.9 cm in her
       heater_small, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 22.6434514371038, &"head": 0.35964146256447, &"foot_up": 0.43915128707886, &"off": 0.13752204179764, &"off_at": 0.1, &"hem_over": 0.03000020980835, &"hem_in": 0.00872996311921 }
  [PASS] KR1 heater_small, gallop: the board 13.8 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_small, gallop: the cloak 0.9 cm in her
       heater_large, halt: { "board_in_him": 0.0, "board_in_her": 0.03178192652189, &"leans": 24.8557353633443, &"head": 0.44856294989586, &"foot_up": -0.00124990940094, &"off": 0.18343038111925, &"off_at": 0.08, &"hem_over": 0.03000128269196, &"hem_in": 0.02358964406527 }
  [PASS] KR1 heater_large, halt: the board 18.3 cm off his back and 25 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, halt: the board 3.2 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, halt: the cloak 2.4 cm in her
  [PASS] KR3 heater_large, halt: its hem 3.0 cm over her
       heater_large, walk: { "board_in_him": 0.0, "board_in_her": 0.03500209038074, &"leans": 24.857370186623, &"head": 0.44993394613266, &"foot_up": -0.00107073783875, &"off": 0.17919106781483, &"off_at": 0.1, &"hem_over": 0.0301468372345, &"hem_in": 0.03051740481303 }
  [PASS] KR1 heater_large, walk: the board 17.9 cm off his back and 25 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, walk: the board 3.5 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, walk: the cloak 3.1 cm in her
  [PASS] KR3 heater_large, walk: its hem 3.0 cm over her
       heater_large, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 24.6620014686906, &"head": 0.36986911296844, &"foot_up": 0.24606227874756, &"off": 0.12632820010185, &"off_at": 0.1, &"hem_over": 0.03000104427338, &"hem_in": 0.02296223640442 }
  [PASS] KR1 heater_large, trot: the board 12.6 cm off his back and 25 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, trot: the cloak 2.3 cm in her
  [PASS] KR3 heater_large, trot: its hem 3.0 cm over her
       heater_large, canter: { "board_in_him": 0.0, "board_in_her": 0.02771741549174, &"leans": 24.6620014686906, &"head": 0.37364932894707, &"foot_up": 0.09304583072662, &"off": 0.12632817029953, &"off_at": 0.1, &"hem_over": 0.03000092506409, &"hem_in": 0.0246055823106 }
  [PASS] KR1 heater_large, canter: the board 12.6 cm off his back and 25 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, canter: the board 2.8 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, canter: the cloak 2.5 cm in her
       heater_large, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 24.6620014686906, &"head": 0.36986911296844, &"foot_up": 0.59149920940399, &"off": 0.12632822990417, &"off_at": 0.1, &"hem_over": 0.13874852657318, &"hem_in": 0.0 }
  [PASS] KR1 heater_large, gallop: the board 12.6 cm off his back and 25 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, gallop: the cloak 0.0 cm in her
       heater_bow, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 13.4957278189183, &"head": 0.37628683447838, &"foot_up": 0.03192412853241, &"off": 0.22322252392769, &"off_at": 0.12, "bow_in_him": 0.0, "bow_in_her": 0.00169039781277, &"hem_over": 0.03000128269196, &"hem_in": 0.02337886828643 }
  [PASS] KR1 heater_bow, halt: the board 22.3 cm off his back and 13 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, halt: the cloak 2.3 cm in her
  [PASS] KR3 heater_bow, halt: its hem 3.0 cm over her
  [PASS] KR4 heater_bow, halt: the bow 0.2 cm in her, 0.0 in him (0.0 on foot)
       heater_bow, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 17.2904736945863, &"head": 0.38761878013611, &"foot_up": 0.03711843490601, &"off": 0.22321554273367, &"off_at": 0.12, "bow_in_him": 0.0, "bow_in_her": 0.00497832298279, &"hem_over": 0.03012371063232, &"hem_in": 0.03286960124969 }
  [PASS] KR1 heater_bow, walk: the board 22.3 cm off his back and 17 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, walk: the cloak 3.3 cm in her
  [PASS] KR3 heater_bow, walk: its hem 3.0 cm over her
  [PASS] KR4 heater_bow, walk: the bow 0.5 cm in her, 0.0 in him (0.0 on foot)
       heater_bow, trot: { "board_in_him": 0.0, "board_in_her": 0.04292196127085, &"leans": 16.3875553689596, &"head": 0.39895230531693, &"foot_up": 0.11604011058807, &"off": 0.20348489284515, &"off_at": 0.14, "bow_in_him": 0.0, "bow_in_her": 0.01317343895252, &"hem_over": 0.03000116348267, &"hem_in": 0.0331982429211 }
  [PASS] KR1 heater_bow, trot: the board 20.3 cm off his back and 16 degrees out at its foot, 20.2 and 23 on foot
  [FAIL] KR2 heater_bow, trot: the board 4.3 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, trot: the cloak 3.3 cm in her
  [PASS] KR3 heater_bow, trot: its hem 3.0 cm over her
  [PASS] KR4 heater_bow, trot: the bow 1.3 cm in her, 0.0 in him (0.0 on foot)
       heater_bow, canter: { "board_in_him": 0.0, "board_in_her": 0.03829266107999, &"leans": 16.3529156334109, &"head": 0.4082338809967, &"foot_up": 0.02433049678802, &"off": 0.21199604868889, &"off_at": 0.12, "bow_in_him": 0.0, "bow_in_her": 0.02346814228938, &"hem_over": 0.0300008058548, &"hem_in": 0.03340531862699 }
  [PASS] KR1 heater_bow, canter: the board 21.2 cm off his back and 16 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, canter: the board 3.8 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, canter: the cloak 3.3 cm in her
  [PASS] KR4 heater_bow, canter: the bow 2.3 cm in her, 0.0 in him (0.0 on foot)
       heater_bow, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 13.8280357050582, &"head": 0.33087310194969, &"foot_up": 0.4621285200119, &"off": 0.20241820812225, &"off_at": 0.14, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.03000020980835, &"hem_in": 0.0 }
  [PASS] KR1 heater_bow, gallop: the board 20.2 cm off his back and 14 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, gallop: the cloak 0.0 cm in her
  [PASS] KR4 heater_bow, gallop: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 15.3063899143776, &"head": 0.36391514539719, &"foot_up": 0.02431678771973, &"off": 0.17116872221231, &"off_at": 0.1, "bow_in_him": 0.0, "bow_in_her": 0.01566064907954, &"hem_over": 0.00071156024933, &"hem_in": 0.04813075017545 }
  [PASS] KR1 heater_bow_small, halt: the board 17.1 cm off his back and 15 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, halt: the cloak 4.8 cm in her
  [PASS] KR3 heater_bow_small, halt: its hem 0.1 cm over her
  [PASS] KR4 heater_bow_small, halt: the bow 1.6 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 15.2949248669644, &"head": 0.37537598609924, &"foot_up": 0.02815914154053, &"off": 0.17725598812103, &"off_at": 0.1, "bow_in_him": 0.0, "bow_in_her": 0.02158424120683, &"hem_over": 0.00258803367615, &"hem_in": 0.05300604527996 }
  [PASS] KR1 heater_bow_small, walk: the board 17.7 cm off his back and 15 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, walk: the cloak 5.3 cm in her
  [PASS] KR3 heater_bow_small, walk: its hem 0.3 cm over her
  [PASS] KR4 heater_bow_small, walk: the bow 2.2 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, trot: { "board_in_him": 0.0, "board_in_her": 0.03616269368392, &"leans": 15.1512097830795, &"head": 0.42449370026588, &"foot_up": 0.05485212802887, &"off": 0.21996527910233, &"off_at": 0.08, "bow_in_him": 0.0, "bow_in_her": 0.01549395781297, &"hem_over": 0.03000056743622, &"hem_in": 0.04394329144404 }
  [PASS] KR1 heater_bow_small, trot: the board 22.0 cm off his back and 15 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, trot: the board 3.6 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, trot: the cloak 4.4 cm in her
  [PASS] KR3 heater_bow_small, trot: its hem 3.0 cm over her
  [PASS] KR4 heater_bow_small, trot: the bow 1.5 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, canter: { "board_in_him": 0.0, "board_in_her": 0.01864624573634, &"leans": 15.1941876538425, &"head": 0.4244909286499, &"foot_up": 0.02084231376648, &"off": 0.18777664005756, &"off_at": 0.1, "bow_in_him": 0.0, "bow_in_her": 0.01886666371272, &"hem_over": 0.03000104427338, &"hem_in": 0.04952070896442 }
  [PASS] KR1 heater_bow_small, canter: the board 18.8 cm off his back and 15 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, canter: the board 1.9 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, canter: the cloak 5.0 cm in her
  [PASS] KR4 heater_bow_small, canter: the bow 1.9 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 11.6491008392087, &"head": 0.34969744086266, &"foot_up": 0.37380123138428, &"off": 0.21996536850929, &"off_at": 0.08, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.03000020980835, &"hem_in": 0.00852860028927 }
  [PASS] KR1 heater_bow_small, gallop: the board 22.0 cm off his back and 12 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow_small, gallop: the cloak 0.9 cm in her
  [PASS] KR4 heater_bow_small, gallop: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       kite, halt: { "board_in_him": 0.0, "board_in_her": 0.01415891922437, &"leans": 7.66395209036163, &"head": 0.37008720636368, &"foot_up": -0.01401948928833, &"off": 0.13451637327671, &"off_at": 0.12, &"hem_over": 0.03000104427338, &"hem_in": 0.02319466242423 }
  [PASS] KR1 kite, halt: the board 13.5 cm off his back and 8 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, halt: the board 1.4 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, halt: the cloak 2.3 cm in her
  [PASS] KR3 kite, halt: its hem 3.0 cm over her
       kite, walk: { "board_in_him": 0.0, "board_in_her": 0.01587271323571, &"leans": 7.66395209036163, &"head": 0.36944004893303, &"foot_up": -0.01287877559662, &"off": 0.13445556163788, &"off_at": 0.12, &"hem_over": 0.03014922142029, &"hem_in": 0.0333984870177 }
  [PASS] KR1 kite, walk: the board 13.4 cm off his back and 8 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, walk: the board 1.6 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, walk: the cloak 3.3 cm in her
  [PASS] KR3 kite, walk: its hem 3.0 cm over her
       kite, trot: { "board_in_him": 0.0, "board_in_her": 0.02206213290875, &"leans": 14.9418528723145, &"head": 0.37632021307945, &"foot_up": 0.05261886119843, &"off": 0.17480248212814, &"off_at": 0.14, &"hem_over": 0.03000104427338, &"hem_in": 0.03261274191049 }
  [PASS] KR1 kite, trot: the board 17.5 cm off his back and 15 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, trot: the board 2.2 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, trot: the cloak 3.3 cm in her
  [PASS] KR3 kite, trot: its hem 3.0 cm over her
       kite, canter: { "board_in_him": 0.0, "board_in_her": 0.03922896751991, &"leans": 12.115172810904, &"head": 0.34366124868393, &"foot_up": 0.02535974979401, &"off": 0.1950289607048, &"off_at": 0.0, &"hem_over": 0.03000092506409, &"hem_in": 0.03342582262479 }
  [PASS] KR1 kite, canter: the board 19.5 cm off his back and 12 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, canter: the board 3.9 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, canter: the cloak 3.3 cm in her
       kite, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 10.2398786561599, &"head": 0.37632021307945, &"foot_up": 0.38142883777618, &"off": 0.14112281799316, &"off_at": 0.06, &"hem_over": 0.03000020980835, &"hem_in": 0.0 }
  [PASS] KR1 kite, gallop: the board 14.1 cm off his back and 10 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, gallop: the cloak 0.0 cm in her
       kite_small, halt: { "board_in_him": 0.0, "board_in_her": 0.01452179688674, &"leans": 7.05285969938921, &"head": 0.38101691007614, &"foot_up": -0.03814053535461, &"off": 0.14298962801695, &"off_at": 0.14, &"hem_over": 0.00071167945862, &"hem_in": 0.0488917832413 }
  [PASS] KR1 kite_small, halt: the board 14.3 cm off his back and 7 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, halt: the board 1.5 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, halt: the cloak 4.9 cm in her
  [PASS] KR3 kite_small, halt: its hem 0.1 cm over her
       kite_small, walk: { "board_in_him": 0.0, "board_in_her": 0.01696177262526, &"leans": 7.05285969938921, &"head": 0.38157814741135, &"foot_up": -0.03695011138916, &"off": 0.14300069212914, &"off_at": 0.14, &"hem_over": 0.00258350372314, &"hem_in": 0.05203857441102 }
  [PASS] KR1 kite_small, walk: the board 14.3 cm off his back and 7 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, walk: the board 1.7 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, walk: the cloak 5.2 cm in her
  [PASS] KR3 kite_small, walk: its hem 0.3 cm over her
       kite_small, trot: { "board_in_him": 0.0, "board_in_her": 0.01747540877416, &"leans": 18.2299455775641, &"head": 0.39753177762032, &"foot_up": 0.03902995586395, &"off": 0.18402341008186, &"off_at": 0.04, &"hem_over": 0.03000116348267, &"hem_in": 0.0440116075369 }
  [PASS] KR1 kite_small, trot: the board 18.4 cm off his back and 18 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, trot: the board 1.7 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, trot: the cloak 4.4 cm in her
  [PASS] KR3 kite_small, trot: its hem 3.0 cm over her
       kite_small, canter: { "board_in_him": 0.0, "board_in_her": 0.04134456561162, &"leans": 11.7760738015909, &"head": 0.35187986493111, &"foot_up": 0.0299791097641, &"off": 0.18497522175312, &"off_at": 0.06, &"hem_over": 0.03000104427338, &"hem_in": 0.04930873650771 }
  [PASS] KR1 kite_small, canter: the board 18.5 cm off his back and 12 degrees out at its foot, 17.0 and 24 on foot
  [FAIL] KR2 kite_small, canter: the board 4.1 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, canter: the cloak 4.9 cm in her
       kite_small, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 14.7369751799346, &"head": 0.39753168821335, &"foot_up": 0.35232186317444, &"off": 0.16058000922203, &"off_at": 0.08, &"hem_over": 0.03000020980835, &"hem_in": 0.00847834784251 }
  [PASS] KR1 kite_small, gallop: the board 16.1 cm off his back and 15 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_small, gallop: the cloak 0.8 cm in her
       kite_large_bow, halt: { "board_in_him": 0.0, "board_in_her": 0.02204149136176, &"leans": 1.32445093495665, &"head": 0.36379885673523, &"foot_up": -0.02037823200226, &"off": 0.23062258958817, &"off_at": 0.08, "bow_in_him": 0.0, "bow_in_her": 0.00015642642975, &"hem_over": 0.03000056743622, &"hem_in": 0.02288006108541 }
  [PASS] KR1 kite_large_bow, halt: the board 23.1 cm off his back and 1 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, halt: the board 2.2 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, halt: the cloak 2.3 cm in her
  [PASS] KR3 kite_large_bow, halt: its hem 3.0 cm over her
  [PASS] KR4 kite_large_bow, halt: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, walk: { "board_in_him": 0.0, "board_in_her": 0.02377348171264, &"leans": 1.32445093495665, &"head": 0.36388301849365, &"foot_up": -0.01833963394165, &"off": 0.23059616982937, &"off_at": 0.08, "bow_in_him": 0.0, "bow_in_her": 0.00449776255869, &"hem_over": 0.03014624118805, &"hem_in": 0.03043342759976 }
  [PASS] KR1 kite_large_bow, walk: the board 23.1 cm off his back and 1 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, walk: the board 2.4 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, walk: the cloak 3.0 cm in her
  [PASS] KR3 kite_large_bow, walk: its hem 3.0 cm over her
  [PASS] KR4 kite_large_bow, walk: the bow 0.4 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, trot: { "board_in_him": 0.0, "board_in_her": 0.00202970871559, &"leans": 26.6117057525869, &"head": 0.41849127411842, &"foot_up": 0.19458198547363, &"off": 0.2600579559803, &"off_at": 0.08, "bow_in_him": 0.0, "bow_in_her": 0.01371074273036, &"hem_over": 0.03000128269196, &"hem_in": 0.02351371691777 }
  [FAIL] KR1 kite_large_bow, trot: the board 26.0 cm off his back and 27 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, trot: the board 0.2 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, trot: the cloak 2.4 cm in her
  [PASS] KR3 kite_large_bow, trot: its hem 3.0 cm over her
  [PASS] KR4 kite_large_bow, trot: the bow 1.4 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, canter: { "board_in_him": 0.0, "board_in_her": 0.03816120074346, &"leans": 29.5818672496402, &"head": 0.37649101018906, &"foot_up": 0.23269879817963, &"off": 0.31876574456692, &"off_at": 0.1, "bow_in_him": 0.0, "bow_in_her": 0.02851386803847, &"hem_over": 0.03000068664551, &"hem_in": 0.02433070402879 }
  [FAIL] KR1 kite_large_bow, canter: the board 31.9 cm off his back and 30 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, canter: the board 3.8 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, canter: the cloak 2.4 cm in her
  [PASS] KR4 kite_large_bow, canter: the bow 2.9 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 8.96757436509841, &"head": 0.40800756216049, &"foot_up": 0.46225798130035, &"off": 0.23168984055519, &"off_at": 0.04, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.1387482881546, &"hem_in": 0.0 }
  [PASS] KR1 kite_large_bow, gallop: the board 23.2 cm off his back and 9 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, gallop: the cloak 0.0 cm in her
  [PASS] KR4 kite_large_bow, gallop: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       bow, halt: { "bow_in_him": 0.0, "bow_in_her": 0.00169039781277, &"hem_over": 0.03000128269196, &"hem_in": 0.03084323131121 }
  [PASS] KR3 bow, halt: the cloak 3.1 cm in her
  [PASS] KR3 bow, halt: its hem 3.0 cm over her
  [PASS] KR4 bow, halt: the bow 0.2 cm in her, 0.0 in him (0.0 on foot)
       bow, walk: { "bow_in_him": 0.0, "bow_in_her": 0.00497832298279, &"hem_over": 0.03022289276123, &"hem_in": 0.03899593854433 }
  [PASS] KR3 bow, walk: the cloak 3.9 cm in her
  [PASS] KR3 bow, walk: its hem 3.0 cm over her
  [PASS] KR4 bow, walk: the bow 0.5 cm in her, 0.0 in him (0.0 on foot)
       bow, trot: { "bow_in_him": 0.0, "bow_in_her": 0.01317343895252, &"hem_over": 0.03000116348267, &"hem_in": 0.03015937377245 }
  [PASS] KR3 bow, trot: the cloak 3.0 cm in her
  [PASS] KR3 bow, trot: its hem 3.0 cm over her
  [PASS] KR4 bow, trot: the bow 1.3 cm in her, 0.0 in him (0.0 on foot)
       bow, canter: { "bow_in_him": 0.0, "bow_in_her": 0.02346814228938, &"hem_over": 0.03000128269196, &"hem_in": 0.03522403056805 }
  [PASS] KR3 bow, canter: the cloak 3.5 cm in her
  [PASS] KR4 bow, canter: the bow 2.3 cm in her, 0.0 in him (0.0 on foot)
       bow, gallop: { "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.24754977226257, &"hem_in": 0.0 }
  [PASS] KR3 bow, gallop: the cloak 0.0 cm in her
  [PASS] KR4 bow, gallop: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater, halt as it was: { "board_in_him": 0.0, "board_in_her": 0.03387237145351, &"leans": 31.8487126383619, &"head": 0.34233304858208, &"foot_up": -0.00311672687531, &"off": 0.14490050822496, &"off_at": 0.12, &"hem_over": -0.30411887168884, &"hem_in": 0.23108763698411 }
       heater, walk as it was: { "board_in_him": 0.0, "board_in_her": 0.03251182166741, &"leans": 31.8487126383619, &"head": 0.34233304858208, &"foot_up": 0.00576281547546, &"off": 0.14490053802729, &"off_at": 0.12, &"hem_over": -0.30987417697906, &"hem_in": 0.23169197806945 }
       heater, trot as it was: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 31.8487126383619, &"head": 0.34233304858208, &"foot_up": 0.25796520709991, &"off": 0.14490050077438, &"off_at": 0.12, &"hem_over": -0.13750469684601, &"hem_in": 0.23256867298713 }
       heater, canter as it was: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 31.8487126383619, &"head": 0.34233304858208, &"foot_up": 0.12483012676239, &"off": 0.14490051567554, &"off_at": 0.12, &"hem_over": -0.1761212348938, &"hem_in": 0.23300080947184 }
       heater, gallop as it was: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 23.4029902989418, &"head": 0.33864751458168, &"foot_up": 0.52703464031219, &"off": 0.12677708268166, &"off_at": 0.08, &"hem_over": 0.0249148607254, &"hem_in": 0.06339685366704 }
  [PASS] PLANT as it was: red in ["KR1", "KR3"]
KIT_RIDER_SUMMARY: passed=209 failed=28
```

**test_board_air [--fixed-fps 60]** @ 92d96d53 (rc=12, 78 s)
```
  [FAIL] BA2 :: kite_shield, halt: 4.7 cm of it in what is beneath
  [FAIL] BA2 :: kite_shield, gallop: 4.7 cm of it in what is beneath
  [FAIL] BA2 :: kite_shield +cloak, halt: 17.1 cm of it in what is beneath
  [FAIL] BA2 :: kite_shield +bow +cloak, halt: 18.2 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield, halt: 5.0 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield, gallop: 5.1 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, halt: 16.4 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +bow +cloak, halt: 18.8 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield, halt: 5.0 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield, gallop: 5.1 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, halt: 16.4 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +bow +cloak, halt: 18.8 cm of it in what is beneath
BOARD AIR: 91 checks, 12 failed, 13 open and known
```
