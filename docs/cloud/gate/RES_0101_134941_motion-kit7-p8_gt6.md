# Result 0101_134941_motion-kit7-p8_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-motion-kitseat-p8 @ 4cbfedc6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites table_gear_on_back, test_kit_rider, test_board_air, 13:50 UTC. **What is not named here is free.**

**table_gear_on_back on 4cbfedc6: 28 red, 4 NEW, all in the saddle (92d96d53: 27 and 6; 96d9333e: 41 and 20).**
- crossbow, kite and cloak: the thing beneath the board, `arms_back recurve_bow`, 12.8 (halt), 14.3 (trot), 14.8 cm off (gallop); 12 allowed, as before within half a centimetre;
- spear and heater at the trot: 12.0, just over the line.

**test_kit_rider on 4cbfedc6: 212 green, 25 red (92d96d53: 209 and 28); three gone, none new.** Gone: the boards in her at the canter (KR2 heater, heater_small, kite_small). Worse by a little: the small one's cloak in her at halt and walk, 5.7 cm (4.8 to 5.3 before; 4 allowed), and kite_large_bow at the trot, 33.1 cm off his back (26.0). Better: the tower, 23 cm off (24 to 27). Every line stands below.

**test_board_air on 4cbfedc6, every FAIL:**
```
  [FAIL] BA2 :: heater_shield +bow +cloak, halt: 13.9 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, halt: 13.5 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, halt: 13.8 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield, gallop: 5.1 cm of it in what is beneath
  [FAIL] BA2 :: kite_shield +cloak, halt: 16.8 cm of it in what is beneath
```
**7 red (4 different rows) against 12 (8) on 92d96d53, but the cloak still comes through the board on the standing horse:** kite 16.8 cm (17.1 before), heater 13.5 to 13.8 (16.4), heater over a bow 13.9 (18.8); gone are kite over a bow (was 18.2) and the bare boards at a halt. On 96d9333e the heater had 6.9 and the kite none. What this commit says it does, the cloak giving way under the board, holds for the kite over a bow alone.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| table_gear_on_back [--fixed-fps 60] | 4cbfedc6 | **FAIL** rc=1 | 217 | 3.9 | 0 |
| test_kit_rider [--fixed-fps 60] | 4cbfedc6 | **FAIL** rc=1 | 117 | 3.9 | 0 |
| test_board_air [--fixed-fps 60] | 4cbfedc6 | **FAIL** rc=7 | 74 | 3.9 | 0 |

**table_gear_on_back [--fixed-fps 60]** @ 4cbfedc6 (rc=1, 217 s)
```
  [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, halt, arms_back recurve_bow: its middle 12.8 cm off (tick 5), socket (0.0, 0.01, -0.01)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, trot, arms_back recurve_bow: its middle 14.3 cm off (tick 90), socket (0.0, 0.0, 0.0)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, gallop, arms_back recurve_bow: its middle 14.8 cm off (tick 80), socket (0.0, 0.0, 0.0)
  [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
  [FAIL] GB1 :: heater_cloak, walk, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125) (known: 6.8, before 0.0)
  [FAIL] GB1 :: heater_cloak, back, stow_hip arming_sword: 6.4 cm off at the nearest (tick 75) (known: 6.4, before 0.0)
  [FAIL] GB2 :: heater_cloak, sit, shield_back heater_shield: its middle 12.4 cm off (tick 20), socket (0.35, -0.06, 0.01) (known: 12.5, before 0.0)
  [FAIL] GB2 :: heater_short, sit, shield_back heater_shield: its middle 14.8 cm off (tick 30), socket (0.4, -0.02, -0.01) (known: 14.8, before 14.8)
  [FAIL] GB2 :: heater_short, gallop, shield_back heater_shield: its middle 12.5 cm off (tick 235), socket (0.0, 0.0, 0.03) (known: 12.5, before 12.5)
  [FAIL] GB2 :: spear_heater, sit, shield_back heater_shield: its middle 12.6 cm off (tick 5), socket (0.0, 0.08, 0.01) (known: 12.6, before 0.0)
  [FAIL] GB2 :: spear_heater, swim, shield_back heater_shield: its middle 17.3 cm off (tick 35), socket (0.0, 0.0, -0.03) (known: 17.3, before 14.4)
  [FAIL] NEW GB2 :: spear_heater, trot, shield_back heater_shield: its middle 12.0 cm off (tick 115), socket (0.0, 0.0, 0.0)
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
  [FAIL] GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 12.8 cm off (tick 85), socket (0.09, -0.01, 0.04) (known: 12.0, before 14.7)
  [FAIL] GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 12.9 cm off (tick 25), socket (0.09, -0.01, 0.04) (known: 12.1, before 15.1)
  [FAIL] GB2 :: dane_and_heater, sit, shield_back heater_shield: its middle 13.6 cm off (tick 35), socket (0.37, 0.01, 0.01) (known: 13.6, before 0.0)
GEAR ON BACK: 1295 checks, 28 failed
```

table_gear_on_back [--fixed-fps 60] @ 4cbfedc6, lines asked for:
```
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, halt, arms_back recurve_bow: its middle 12.8 cm off (tick 5), socket (0.0, 0.01, -0.01)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, trot, arms_back recurve_bow: its middle 14.3 cm off (tick 90), socket (0.0, 0.0, 0.0)
  [FAIL] NEW GB2 :: crossbow_and_kite_cloak, gallop, arms_back recurve_bow: its middle 14.8 cm off (tick 80), socket (0.0, 0.0, 0.0)
  [FAIL] NEW GB2 :: spear_heater, trot, shield_back heater_shield: its middle 12.0 cm off (tick 115), socket (0.0, 0.0, 0.0)
GEAR ON BACK: 1295 checks, 28 failed
```

**test_kit_rider [--fixed-fps 60]** @ 4cbfedc6 (rc=1, 117 s)
```
  [FAIL] KR3 round_small, halt: the cloak 5.7 cm in her
  [FAIL] KR3 round_small, walk: the cloak 5.7 cm in her
  [FAIL] KR3 round_small, trot: the cloak 4.5 cm in her
  [FAIL] KR3 round_small, canter: the cloak 4.9 cm in her
  [FAIL] KR1 tower, halt: the board 23.3 cm off his back and 21 degrees out at its foot, 19.5 and 19 on foot
  [FAIL] KR1 tower, walk: the board 23.3 cm off his back and 21 degrees out at its foot, 19.5 and 19 on foot
  [FAIL] KR1 tower, trot: the board 22.8 cm off his back and 19 degrees out at its foot, 19.5 and 19 on foot
  [FAIL] KR1 tower, canter: the board 23.2 cm off his back and 19 degrees out at its foot, 19.5 and 19 on foot
  [FAIL] KR1 heater, halt: the board 18.3 cm off his back and 22 degrees out at its foot, 14.5 and 32 on foot
  [FAIL] KR1 heater, walk: the board 18.3 cm off his back and 23 degrees out at its foot, 14.5 and 32 on foot
  [FAIL] KR3 heater_small, halt: the cloak 5.7 cm in her
  [FAIL] KR3 heater_small, walk: the cloak 5.7 cm in her
  [FAIL] KR3 heater_small, trot: the cloak 4.5 cm in her
  [FAIL] KR3 heater_small, canter: the cloak 4.9 cm in her
  [FAIL] KR2 heater_bow, trot: the board 4.3 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, halt: the cloak 5.7 cm in her
  [FAIL] KR3 heater_bow_small, walk: the cloak 5.7 cm in her
  [FAIL] KR3 heater_bow_small, trot: the cloak 4.5 cm in her
  [FAIL] KR3 heater_bow_small, canter: the cloak 4.9 cm in her
  [FAIL] KR3 kite_small, halt: the cloak 5.7 cm in her
  [FAIL] KR3 kite_small, walk: the cloak 5.7 cm in her
  [FAIL] KR3 kite_small, trot: the cloak 4.5 cm in her
  [FAIL] KR3 kite_small, canter: the cloak 4.9 cm in her
  [FAIL] KR1 kite_large_bow, trot: the board 33.1 cm off his back and 29 degrees out at its foot, 27.5 and 18 on foot
  [FAIL] KR1 kite_large_bow, canter: the board 33.0 cm off his back and 31 degrees out at its foot, 27.5 and 18 on foot
```

test_kit_rider [--fixed-fps 60] @ 4cbfedc6, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
       round, halt: { "board_in_him": 0.0, "board_in_her": 0.0157286304694, &"leans": 20.6226715533292, &"head": 0.37601855397224, &"foot_up": 0.01058793067932, &"off": 0.14752028882504, &"off_at": 0.0, &"hem_over": 0.03000116348267, &"hem_in": 0.02276165301983 }
  [PASS] KR1 round, halt: the board 14.8 cm off his back and 21 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, halt: the board 1.6 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, halt: the cloak 2.3 cm in her
  [PASS] KR3 round, halt: its hem 3.0 cm over her
       round, walk: { "board_in_him": 0.0, "board_in_her": 0.01595084117009, &"leans": 20.6226715533292, &"head": 0.37665903568268, &"foot_up": 0.01070356369019, &"off": 0.1475226432085, &"off_at": 0.0, &"hem_over": 0.03013777732849, &"hem_in": 0.03266373402968 }
  [PASS] KR1 round, walk: the board 14.8 cm off his back and 21 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, walk: the board 1.6 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, walk: the cloak 3.3 cm in her
  [PASS] KR3 round, walk: its hem 3.0 cm over her
       round, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 19.4656289604892, &"head": 0.35192108154297, &"foot_up": 0.23830950260162, &"off": 0.11894601583481, &"off_at": 0.08, &"hem_over": 0.0410965681076, &"hem_in": 0.03315609785227 }
  [PASS] KR1 round, trot: the board 11.9 cm off his back and 19 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, trot: the cloak 3.3 cm in her
  [PASS] KR3 round, trot: its hem 4.1 cm over her
       round, canter: { "board_in_him": 0.0, "board_in_her": 0.01486392143445, &"leans": 19.4656289604892, &"head": 0.35192465782166, &"foot_up": 0.11145639419556, &"off": 0.11894601583481, &"off_at": 0.08, &"hem_over": 0.03000104427338, &"hem_in": 0.03361268777114 }
  [PASS] KR1 round, canter: the board 11.9 cm off his back and 19 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, canter: the board 1.5 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, canter: the cloak 3.4 cm in her
       round, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 19.4656289604892, &"head": 0.35192108154297, &"foot_up": 0.5429767370224, &"off": 0.11894606053829, &"off_at": 0.08, &"hem_over": 0.03000020980835, &"hem_in": 0.0 }
  [PASS] KR1 round, gallop: the board 11.9 cm off his back and 19 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, gallop: the cloak 0.0 cm in her
       round_small, halt: { "board_in_him": 0.0, "board_in_her": 0.01346309918624, &"leans": 25.2269850607181, &"head": 0.37718895077705, &"foot_up": 0.00585246086121, &"off": 0.13513138890266, &"off_at": 0.1, &"hem_over": 0.03000092506409, &"hem_in": 0.05654923377498 }
  [PASS] KR1 round_small, halt: the board 13.5 cm off his back and 25 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, halt: the board 1.3 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 round_small, halt: the cloak 5.7 cm in her
  [PASS] KR3 round_small, halt: its hem 3.0 cm over her
       round_small, walk: { "board_in_him": 0.0, "board_in_her": 0.01393179343297, &"leans": 25.2269850607181, &"head": 0.3763276040554, &"foot_up": 0.00571823120117, &"off": 0.1351150944829, &"off_at": 0.1, &"hem_over": 0.03012323379517, &"hem_in": 0.0570150498421 }
  [PASS] KR1 round_small, walk: the board 13.5 cm off his back and 25 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, walk: the board 1.4 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 round_small, walk: the cloak 5.7 cm in her
  [PASS] KR3 round_small, walk: its hem 3.0 cm over her
       round_small, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 21.0842561007556, &"head": 0.36632466316223, &"foot_up": 0.19115281105042, &"off": 0.12261173129082, &"off_at": 0.1, &"hem_over": 0.03000056743622, &"hem_in": 0.04464684633108 }
  [PASS] KR1 round_small, trot: the board 12.3 cm off his back and 21 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 round_small, trot: the cloak 4.5 cm in her
  [PASS] KR3 round_small, trot: its hem 3.0 cm over her
       round_small, canter: { "board_in_him": 0.0, "board_in_her": 0.00146908271007, &"leans": 21.0842561007556, &"head": 0.36632466316223, &"foot_up": 0.09512639045715, &"off": 0.12261173129082, &"off_at": 0.1, &"hem_over": 0.03000104427338, &"hem_in": 0.04939581201627 }
  [PASS] KR1 round_small, canter: the board 12.3 cm off his back and 21 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, canter: the board 0.1 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 round_small, canter: the cloak 4.9 cm in her
       round_small, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 21.0842561007556, &"head": 0.36632466316223, &"foot_up": 0.47075700759888, &"off": 0.12261182069778, &"off_at": 0.1, &"hem_over": 0.03000020980835, &"hem_in": 0.00855121108202 }
  [PASS] KR1 round_small, gallop: the board 12.3 cm off his back and 21 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round_small, gallop: the cloak 0.9 cm in her
       tower, halt: { "board_in_him": 0.0, "board_in_her": 0.0117532482514, &"leans": 21.223899349227, &"head": 0.32593768835068, &"foot_up": 0.00889325141907, &"off": 0.23306564986706, &"off_at": 0.12, &"hem_over": 0.03000116348267, &"hem_in": 0.02334443055666 }
  [FAIL] KR1 tower, halt: the board 23.3 cm off his back and 21 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, halt: the board 1.2 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, halt: the cloak 2.3 cm in her
  [PASS] KR3 tower, halt: its hem 3.0 cm over her
       tower, walk: { "board_in_him": 0.0, "board_in_her": 0.01420328800495, &"leans": 21.223899349227, &"head": 0.33182662725449, &"foot_up": 0.01917803287506, &"off": 0.23313280940056, &"off_at": 0.12, &"hem_over": 0.0301274061203, &"hem_in": 0.03306527871352 }
  [FAIL] KR1 tower, walk: the board 23.3 cm off his back and 21 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, walk: the board 1.4 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, walk: the cloak 3.3 cm in her
  [PASS] KR3 tower, walk: its hem 3.0 cm over her
       tower, trot: { "board_in_him": 0.0, "board_in_her": 0.00868455813481, &"leans": 18.9321455514062, &"head": 0.29154691100121, &"foot_up": 0.03233027458191, &"off": 0.2279264330864, &"off_at": 0.08, &"hem_over": 0.03000116348267, &"hem_in": 0.03270227725689 }
  [FAIL] KR1 tower, trot: the board 22.8 cm off his back and 19 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, trot: the board 0.9 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, trot: the cloak 3.3 cm in her
  [PASS] KR3 tower, trot: its hem 3.0 cm over her
       tower, canter: { "board_in_him": 0.0, "board_in_her": 0.02721534875723, &"leans": 18.9321455514062, &"head": 0.30928900837898, &"foot_up": 0.02759087085724, &"off": 0.23247441649437, &"off_at": 0.06, &"hem_over": 0.0300008058548, &"hem_in": 0.03340221918546 }
  [FAIL] KR1 tower, canter: the board 23.2 cm off his back and 19 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, canter: the board 2.7 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, canter: the cloak 3.3 cm in her
       tower, gallop: { "board_in_him": 0.0, "board_in_her": 0.01428328660818, &"leans": 7.3626388433933, &"head": 0.37081265449524, &"foot_up": 0.14478695392609, &"off": 0.15985098481178, &"off_at": 0.14, &"hem_over": 0.03000020980835, &"hem_in": 0.00916730761528 }
  [PASS] KR1 tower, gallop: the board 16.0 cm off his back and 7 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, gallop: the board 1.4 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, gallop: the cloak 0.9 cm in her
       heater, halt: { "board_in_him": 0.0, "board_in_her": 0.02765335119688, &"leans": 22.0937604070958, &"head": 0.41881954669952, &"foot_up": 0.00324285030365, &"off": 0.18254889547825, &"off_at": 0.12, &"hem_over": 0.03000128269196, &"hem_in": 0.02344520367109 }
  [FAIL] KR1 heater, halt: the board 18.3 cm off his back and 22 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, halt: the board 2.8 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, halt: the cloak 2.3 cm in her
  [PASS] KR3 heater, halt: its hem 3.0 cm over her
       heater, walk: { "board_in_him": 0.0, "board_in_her": 0.03780685346177, &"leans": 22.5686501918731, &"head": 0.41852739453316, &"foot_up": 0.00569868087769, &"off": 0.18250373750925, &"off_at": 0.12, &"hem_over": 0.03012025356293, &"hem_in": 0.03278862146231 }
  [FAIL] KR1 heater, walk: the board 18.3 cm off his back and 23 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, walk: the board 3.8 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, walk: the cloak 3.3 cm in her
  [PASS] KR3 heater, walk: its hem 3.0 cm over her
       heater, trot: { "board_in_him": 0.0, "board_in_her": 0.01405294063764, &"leans": 23.4029902989418, &"head": 0.38407802581787, &"foot_up": 0.18007206916809, &"off": 0.12677705287933, &"off_at": 0.08, &"hem_over": 0.03000104427338, &"hem_in": 0.03332840112539 }
  [PASS] KR1 heater, trot: the board 12.7 cm off his back and 23 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, trot: the board 1.4 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, trot: the cloak 3.3 cm in her
  [PASS] KR3 heater, trot: its hem 3.0 cm over her
       heater, canter: { "board_in_him": 0.0, "board_in_her": 0.03258588619721, &"leans": 23.4029902989418, &"head": 0.44006884098053, &"foot_up": 0.04363405704498, &"off": 0.1623250246048, &"off_at": 0.12, &"hem_over": 0.03000092506409, &"hem_in": 0.03350796699524 }
  [PASS] KR1 heater, canter: the board 16.2 cm off his back and 23 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, canter: the board 3.3 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, canter: the cloak 3.4 cm in her
       heater, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 23.4029902989418, &"head": 0.33864751458168, &"foot_up": 0.52703464031219, &"off": 0.12677708268166, &"off_at": 0.08, &"hem_over": 0.03000032901764, &"hem_in": 0.00637916662754 }
  [PASS] KR1 heater, gallop: the board 12.7 cm off his back and 23 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, gallop: the cloak 0.6 cm in her
       heater_bare, halt: { "board_in_him": 0.0, "board_in_her": 0.00289851977275, &"leans": 5.65631564486434, &"head": 0.4103137254715, &"foot_up": -0.0112498998642, &"off": 0.07724919915199, &"off_at": 0.1 }
  [PASS] KR1 heater_bare, halt: the board 7.7 cm off his back and 6 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, halt: the board 0.3 cm in her, 0.0 in him (2.0 on foot)
       heater_bare, walk: { "board_in_him": 0.0, "board_in_her": 0.00580698343424, &"leans": 6.33976937488172, &"head": 0.41048204898834, &"foot_up": -0.01107490062714, &"off": 0.0833962187171, &"off_at": 0.08 }
  [PASS] KR1 heater_bare, walk: the board 8.3 cm off his back and 6 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, walk: the board 0.6 cm in her, 0.0 in him (2.0 on foot)
       heater_bare, trot: { "board_in_him": 0.0, "board_in_her": 0.02218789870922, &"leans": 12.9529435282842, &"head": 0.41290938854218, &"foot_up": 0.07269775867462, &"off": 0.09242895245552, &"off_at": 0.1 }
  [PASS] KR1 heater_bare, trot: the board 9.2 cm off his back and 13 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, trot: the board 2.2 cm in her, 0.0 in him (2.0 on foot)
       heater_bare, canter: { "board_in_him": 0.0, "board_in_her": 0.0173639022387, &"leans": 12.6763713004092, &"head": 0.41279396414757, &"foot_up": 0.00755906105042, &"off": 0.08197399973869, &"off_at": 0.1 }
  [PASS] KR1 heater_bare, canter: the board 8.2 cm off his back and 13 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, canter: the board 1.7 cm in her, 0.0 in him (2.0 on foot)
       heater_bare, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 12.9529435282842, &"head": 0.32972440123558, &"foot_up": 0.36615180969238, &"off": 0.07315662503242, &"off_at": 0.06 }
  [PASS] KR1 heater_bare, gallop: the board 7.3 cm off his back and 13 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, gallop: the board 0.0 cm in her, 0.0 in him (2.0 on foot)
       heater_small, halt: { "board_in_him": 0.0, "board_in_her": 0.02039329455449, &"leans": 23.3422518048885, &"head": 0.43316972255707, &"foot_up": -0.00939130783081, &"off": 0.12047830224037, &"off_at": 0.14, &"hem_over": 0.03000140190125, &"hem_in": 0.0566963764929 }
  [PASS] KR1 heater_small, halt: the board 12.0 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, halt: the board 2.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, halt: the cloak 5.7 cm in her
  [PASS] KR3 heater_small, halt: its hem 3.0 cm over her
       heater_small, walk: { "board_in_him": 0.0, "board_in_her": 0.02560150256524, &"leans": 23.3233294407287, &"head": 0.43316212296486, &"foot_up": -0.00951623916626, &"off": 0.12203381210566, &"off_at": 0.14, &"hem_over": 0.03010368347168, &"hem_in": 0.05705173169413 }
  [PASS] KR1 heater_small, walk: the board 12.2 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, walk: the board 2.6 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, walk: the cloak 5.7 cm in her
  [PASS] KR3 heater_small, walk: its hem 3.0 cm over her
       heater_small, trot: { "board_in_him": 0.0, "board_in_her": 0.01466308129139, &"leans": 22.6434514371038, &"head": 0.39104548096657, &"foot_up": 0.1223611831665, &"off": 0.13752195239067, &"off_at": 0.1, &"hem_over": 0.03000116348267, &"hem_in": 0.04485293168288 }
  [PASS] KR1 heater_small, trot: the board 13.8 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, trot: the board 1.5 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, trot: the cloak 4.5 cm in her
  [PASS] KR3 heater_small, trot: its hem 3.0 cm over her
       heater_small, canter: { "board_in_him": 0.0, "board_in_her": 0.03196103389447, &"leans": 22.831167919114, &"head": 0.42187556624413, &"foot_up": 0.0190304517746, &"off": 0.13752193748951, &"off_at": 0.1, &"hem_over": 0.0300008058548, &"hem_in": 0.04870337683421 }
  [PASS] KR1 heater_small, canter: the board 13.8 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, canter: the board 3.2 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, canter: the cloak 4.9 cm in her
       heater_small, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 22.6434514371038, &"head": 0.35964146256447, &"foot_up": 0.43915128707886, &"off": 0.13752204179764, &"off_at": 0.1, &"hem_over": 0.03000020980835, &"hem_in": 0.01080657633451 }
  [PASS] KR1 heater_small, gallop: the board 13.8 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_small, gallop: the cloak 1.1 cm in her
       heater_large, halt: { "board_in_him": 0.0, "board_in_her": 0.02149581236717, &"leans": 23.2513421889115, &"head": 0.44973295927048, &"foot_up": 0.00875008106232, &"off": 0.1796730607748, &"off_at": 0.1, &"hem_over": 0.03000092506409, &"hem_in": 0.02368670335183 }
  [PASS] KR1 heater_large, halt: the board 18.0 cm off his back and 23 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, halt: the board 2.1 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, halt: the cloak 2.4 cm in her
  [PASS] KR3 heater_large, halt: its hem 3.0 cm over her
       heater_large, walk: { "board_in_him": 0.0, "board_in_her": 0.02493792252663, &"leans": 24.4372563844388, &"head": 0.45149663090706, &"foot_up": 0.0089293718338, &"off": 0.17964673042297, &"off_at": 0.1, &"hem_over": 0.03014540672302, &"hem_in": 0.0302795820039 }
  [PASS] KR1 heater_large, walk: the board 18.0 cm off his back and 24 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, walk: the board 2.5 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, walk: the cloak 3.0 cm in her
  [PASS] KR3 heater_large, walk: its hem 3.0 cm over her
       heater_large, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 24.6620014686906, &"head": 0.36986911296844, &"foot_up": 0.24606227874756, &"off": 0.12632820010185, &"off_at": 0.1, &"hem_over": 0.03000068664551, &"hem_in": 0.02323247469389 }
  [PASS] KR1 heater_large, trot: the board 12.6 cm off his back and 25 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, trot: the cloak 2.3 cm in her
  [PASS] KR3 heater_large, trot: its hem 3.0 cm over her
       heater_large, canter: { "board_in_him": 0.0, "board_in_her": 0.02396855843373, &"leans": 24.6620014686906, &"head": 0.38595369458199, &"foot_up": 0.09304583072662, &"off": 0.13364914059639, &"off_at": 0.1, &"hem_over": 0.03000104427338, &"hem_in": 0.02597496990974 }
  [PASS] KR1 heater_large, canter: the board 13.4 cm off his back and 25 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, canter: the board 2.4 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, canter: the cloak 2.6 cm in her
       heater_large, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 24.6620014686906, &"head": 0.36986911296844, &"foot_up": 0.59149920940399, &"off": 0.12632822990417, &"off_at": 0.1, &"hem_over": 0.10940873622894, &"hem_in": 0.00412258368272 }
  [PASS] KR1 heater_large, gallop: the board 12.6 cm off his back and 25 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, gallop: the cloak 0.4 cm in her
       heater_bow, halt: { "board_in_him": 0.0, "board_in_her": 0.01183275626256, &"leans": 16.8025891073415, &"head": 0.4046483039856, &"foot_up": 0.01281082630157, &"off": 0.20367666333914, &"off_at": 0.14, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.0300008058548, &"hem_in": 0.02330300074357 }
  [PASS] KR1 heater_bow, halt: the board 20.4 cm off his back and 17 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, halt: the board 1.2 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, halt: the cloak 2.3 cm in her
  [PASS] KR3 heater_bow, halt: its hem 3.0 cm over her
  [PASS] KR4 heater_bow, halt: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow, walk: { "board_in_him": 0.0, "board_in_her": 0.013064124034, &"leans": 16.7849082210887, &"head": 0.40712568163872, &"foot_up": 0.01537978649139, &"off": 0.20944629609585, &"off_at": 0.12, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.03015005588531, &"hem_in": 0.03339237066416 }
  [PASS] KR1 heater_bow, walk: the board 20.9 cm off his back and 17 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, walk: the board 1.3 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, walk: the cloak 3.3 cm in her
  [PASS] KR3 heater_bow, walk: its hem 3.0 cm over her
  [PASS] KR4 heater_bow, walk: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow, trot: { "board_in_him": 0.0, "board_in_her": 0.04292196127085, &"leans": 16.2604162861803, &"head": 0.41071400046349, &"foot_up": 0.11604011058807, &"off": 0.21703806519508, &"off_at": 0.12, "bow_in_him": 0.0, "bow_in_her": 0.00538364373721, &"hem_over": 0.03000104427338, &"hem_in": 0.03263174203726 }
  [PASS] KR1 heater_bow, trot: the board 21.7 cm off his back and 16 degrees out at its foot, 20.2 and 23 on foot
  [FAIL] KR2 heater_bow, trot: the board 4.3 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, trot: the cloak 3.3 cm in her
  [PASS] KR3 heater_bow, trot: its hem 3.0 cm over her
  [PASS] KR4 heater_bow, trot: the bow 0.5 cm in her, 0.0 in him (0.0 on foot)
       heater_bow, canter: { "board_in_him": 0.0, "board_in_her": 0.03915937680465, &"leans": 16.5423296550197, &"head": 0.40993469953537, &"foot_up": 0.02755892276764, &"off": 0.21836030483246, &"off_at": 0.14, "bow_in_him": 0.0, "bow_in_her": 0.01327211673443, &"hem_over": 0.03000116348267, &"hem_in": 0.03353936488812 }
  [PASS] KR1 heater_bow, canter: the board 21.8 cm off his back and 17 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, canter: the board 3.9 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, canter: the cloak 3.4 cm in her
  [PASS] KR4 heater_bow, canter: the bow 1.3 cm in her, 0.0 in him (0.0 on foot)
       heater_bow, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 13.8280357050582, &"head": 0.33087310194969, &"foot_up": 0.4621285200119, &"off": 0.20241820812225, &"off_at": 0.14, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.03000020980835, &"hem_in": 0.01177896536314 }
  [PASS] KR1 heater_bow, gallop: the board 20.2 cm off his back and 14 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, gallop: the cloak 1.2 cm in her
  [PASS] KR4 heater_bow, gallop: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 20.0934776332595, &"head": 0.4125491976738, &"foot_up": 0.01743304729462, &"off": 0.17642413824797, &"off_at": 0.12, "bow_in_him": 0.0, "bow_in_her": 0.00484760082685, &"hem_over": 0.0300008058548, &"hem_in": 0.05663679876635 }
  [PASS] KR1 heater_bow_small, halt: the board 17.6 cm off his back and 20 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, halt: the cloak 5.7 cm in her
  [PASS] KR3 heater_bow_small, halt: its hem 3.0 cm over her
  [PASS] KR4 heater_bow_small, halt: the bow 0.5 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 20.0891348671266, &"head": 0.41525286436081, &"foot_up": 0.02148938179016, &"off": 0.17745667695999, &"off_at": 0.12, "bow_in_him": 0.0, "bow_in_her": 0.01127485678746, &"hem_over": 0.03011345863342, &"hem_in": 0.05741165914843 }
  [PASS] KR1 heater_bow_small, walk: the board 17.7 cm off his back and 20 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, walk: the cloak 5.7 cm in her
  [PASS] KR3 heater_bow_small, walk: its hem 3.0 cm over her
  [PASS] KR4 heater_bow_small, walk: the bow 1.1 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, trot: { "board_in_him": 0.0, "board_in_her": 0.02566526119526, &"leans": 14.5622472727912, &"head": 0.42384842038155, &"foot_up": 0.05485212802887, &"off": 0.21996527910233, &"off_at": 0.08, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.03000116348267, &"hem_in": 0.04490796969487 }
  [PASS] KR1 heater_bow_small, trot: the board 22.0 cm off his back and 15 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, trot: the board 2.6 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, trot: the cloak 4.5 cm in her
  [PASS] KR3 heater_bow_small, trot: its hem 3.0 cm over her
  [PASS] KR4 heater_bow_small, trot: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, canter: { "board_in_him": 0.0, "board_in_her": 0.01645611738547, &"leans": 19.7536453240667, &"head": 0.42439746856689, &"foot_up": 0.02139592170715, &"off": 0.18662960827351, &"off_at": 0.1, "bow_in_him": 0.02, "bow_in_her": 0.0284518792079, &"hem_over": 0.03000092506409, &"hem_in": 0.04924793518507 }
  [PASS] KR1 heater_bow_small, canter: the board 18.7 cm off his back and 20 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, canter: the board 1.6 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, canter: the cloak 4.9 cm in her
  [PASS] KR4 heater_bow_small, canter: the bow 2.8 cm in her, 2.0 in him (0.0 on foot)
       heater_bow_small, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 11.6491008392087, &"head": 0.34969744086266, &"foot_up": 0.37380123138428, &"off": 0.21996536850929, &"off_at": 0.08, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.03000032901764, &"hem_in": 0.01531506249538 }
  [PASS] KR1 heater_bow_small, gallop: the board 22.0 cm off his back and 12 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow_small, gallop: the cloak 1.5 cm in her
  [PASS] KR4 heater_bow_small, gallop: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       kite, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 11.4092587456065, &"head": 0.36708861589432, &"foot_up": 0.00875008106232, &"off": 0.20172210037708, &"off_at": 0.12, &"hem_over": 0.03000128269196, &"hem_in": 0.02308487525353 }
  [PASS] KR1 kite, halt: the board 20.2 cm off his back and 11 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, halt: the cloak 2.3 cm in her
  [PASS] KR3 kite, halt: its hem 3.0 cm over her
       kite, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 11.4092587456065, &"head": 0.36930125951767, &"foot_up": 0.00892925262451, &"off": 0.20167765766382, &"off_at": 0.12, &"hem_over": 0.03014731407166, &"hem_in": 0.03338797826033 }
  [PASS] KR1 kite, walk: the board 20.2 cm off his back and 11 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, walk: the cloak 3.3 cm in her
  [PASS] KR3 kite, walk: its hem 3.0 cm over her
       kite, trot: { "board_in_him": 0.0, "board_in_her": 0.00321164131165, &"leans": 15.0050486428996, &"head": 0.38483572006226, &"foot_up": 0.04764497280121, &"off": 0.17066210508347, &"off_at": 0.12, &"hem_over": 0.03000092506409, &"hem_in": 0.03266268143287 }
  [PASS] KR1 kite, trot: the board 17.1 cm off his back and 15 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, trot: the board 0.3 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, trot: the cloak 3.3 cm in her
  [PASS] KR3 kite, trot: its hem 3.0 cm over her
       kite, canter: { "board_in_him": 0.0, "board_in_her": 0.00836623265193, &"leans": 11.409256500439, &"head": 0.3437215089798, &"foot_up": 0.04040813446045, &"off": 0.19617608189583, &"off_at": 0.12, &"hem_over": 0.03000116348267, &"hem_in": 0.03353809943566 }
  [PASS] KR1 kite, canter: the board 19.6 cm off his back and 11 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, canter: the board 0.8 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, canter: the cloak 3.4 cm in her
       kite, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 10.2398786561599, &"head": 0.37632021307945, &"foot_up": 0.38142883777618, &"off": 0.14112281799316, &"off_at": 0.06, &"hem_over": 0.03000032901764, &"hem_in": 0.01117374897003 }
  [PASS] KR1 kite, gallop: the board 14.1 cm off his back and 10 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, gallop: the cloak 1.1 cm in her
       kite_small, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 13.6203748087312, &"head": 0.36899635195732, &"foot_up": -0.0152884721756, &"off": 0.14697202295065, &"off_at": 0.1, &"hem_over": 0.03000104427338, &"hem_in": 0.05675925747041 }
  [PASS] KR1 kite_small, halt: the board 14.7 cm off his back and 14 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, halt: the cloak 5.7 cm in her
  [PASS] KR3 kite_small, halt: its hem 3.0 cm over her
       kite_small, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 15.4678445749455, &"head": 0.37119415402412, &"foot_up": -0.01515984535217, &"off": 0.15349559485912, &"off_at": 0.1, &"hem_over": 0.03011059761047, &"hem_in": 0.05719599416179 }
  [PASS] KR1 kite_small, walk: the board 15.3 cm off his back and 15 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, walk: the cloak 5.7 cm in her
  [PASS] KR3 kite_small, walk: its hem 3.0 cm over her
       kite_small, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 18.2317678009669, &"head": 0.39753177762032, &"foot_up": 0.04949843883514, &"off": 0.18131464719772, &"off_at": 0.04, &"hem_over": 0.03000116348267, &"hem_in": 0.04492315512437 }
  [PASS] KR1 kite_small, trot: the board 18.1 cm off his back and 18 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, trot: the cloak 4.5 cm in her
  [PASS] KR3 kite_small, trot: its hem 3.0 cm over her
       kite_small, canter: { "board_in_him": 0.0, "board_in_her": 0.02235166476323, &"leans": 14.329417556516, &"head": 0.35143008828163, &"foot_up": 0.0336446762085, &"off": 0.19513829052448, &"off_at": 0.04, &"hem_over": 0.03000056743622, &"hem_in": 0.04866702831708 }
  [PASS] KR1 kite_small, canter: the board 19.5 cm off his back and 14 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, canter: the board 2.2 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, canter: the cloak 4.9 cm in her
       kite_small, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 14.7369751799346, &"head": 0.39753168821335, &"foot_up": 0.35232186317444, &"off": 0.16058000922203, &"off_at": 0.08, &"hem_over": 0.03000032901764, &"hem_in": 0.01748397923433 }
  [PASS] KR1 kite_small, gallop: the board 16.1 cm off his back and 15 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_small, gallop: the cloak 1.7 cm in her
       kite_large_bow, halt: { "board_in_him": 0.0, "board_in_her": 0.0156393289566, &"leans": 19.1445587188085, &"head": 0.33669495582581, &"foot_up": 0.00875008106232, &"off": 0.20524214208126, &"off_at": 0.08, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.03000104427338, &"hem_in": 0.02370501114772 }
  [PASS] KR1 kite_large_bow, halt: the board 20.5 cm off his back and 19 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, halt: the board 1.6 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, halt: the cloak 2.4 cm in her
  [PASS] KR3 kite_large_bow, halt: its hem 3.0 cm over her
  [PASS] KR4 kite_large_bow, halt: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, walk: { "board_in_him": 0.0, "board_in_her": 0.01935710906982, &"leans": 19.1445587188085, &"head": 0.33568972349167, &"foot_up": 0.00892925262451, &"off": 0.25176693499088, &"off_at": 0.1, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.0301479101181, &"hem_in": 0.03033974973055 }
  [PASS] KR1 kite_large_bow, walk: the board 25.2 cm off his back and 19 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, walk: the board 1.9 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, walk: the cloak 3.0 cm in her
  [PASS] KR3 kite_large_bow, walk: its hem 3.0 cm over her
  [PASS] KR4 kite_large_bow, walk: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 29.2090435600162, &"head": 0.42058259248734, &"foot_up": 0.22001481056213, &"off": 0.33120509982109, &"off_at": 0.1, "bow_in_him": 0.0, "bow_in_her": 0.00337046476511, &"hem_over": 0.03000044822693, &"hem_in": 0.02333178520203 }
  [FAIL] KR1 kite_large_bow, trot: the board 33.1 cm off his back and 29 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, trot: the cloak 2.3 cm in her
  [PASS] KR3 kite_large_bow, trot: its hem 3.0 cm over her
  [PASS] KR4 kite_large_bow, trot: the bow 0.3 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, canter: { "board_in_him": 0.0, "board_in_her": 0.0285082927117, &"leans": 31.1011209917072, &"head": 0.38176149129868, &"foot_up": 0.24833655357361, &"off": 0.32950328290462, &"off_at": 0.1, "bow_in_him": 0.0, "bow_in_her": 0.01681905159583, &"hem_over": 0.03000104427338, &"hem_in": 0.02462267508874 }
  [FAIL] KR1 kite_large_bow, canter: the board 33.0 cm off his back and 31 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, canter: the board 2.9 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, canter: the cloak 2.5 cm in her
  [PASS] KR4 kite_large_bow, canter: the bow 1.7 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 8.96757436509841, &"head": 0.40800756216049, &"foot_up": 0.46225798130035, &"off": 0.23168984055519, &"off_at": 0.04, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.03000020980835, &"hem_in": 0.01251990306072 }
  [PASS] KR1 kite_large_bow, gallop: the board 23.2 cm off his back and 9 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, gallop: the cloak 1.3 cm in her
  [PASS] KR4 kite_large_bow, gallop: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       bow, halt: { "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.03000116348267, &"hem_in": 0.03084146609673 }
  [PASS] KR3 bow, halt: the cloak 3.1 cm in her
  [PASS] KR3 bow, halt: its hem 3.0 cm over her
  [PASS] KR4 bow, halt: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       bow, walk: { "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.03023886680603, &"hem_in": 0.03826534267825 }
  [PASS] KR3 bow, walk: the cloak 3.8 cm in her
  [PASS] KR3 bow, walk: its hem 3.0 cm over her
  [PASS] KR4 bow, walk: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       bow, trot: { "bow_in_him": 0.0, "bow_in_her": 0.00538364373721, &"hem_over": 0.03000056743622, &"hem_in": 0.0306692698063 }
  [PASS] KR3 bow, trot: the cloak 3.1 cm in her
  [PASS] KR3 bow, trot: its hem 3.0 cm over her
  [PASS] KR4 bow, trot: the bow 0.5 cm in her, 0.0 in him (0.0 on foot)
       bow, canter: { "bow_in_him": 0.0, "bow_in_her": 0.01327211673443, &"hem_over": 0.03000128269196, &"hem_in": 0.03518533339867 }
  [PASS] KR3 bow, canter: the cloak 3.5 cm in her
  [PASS] KR4 bow, canter: the bow 1.3 cm in her, 0.0 in him (0.0 on foot)
       bow, gallop: { "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.24754929542542, &"hem_in": 0.0 }
  [PASS] KR3 bow, gallop: the cloak 0.0 cm in her
  [PASS] KR4 bow, gallop: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater, halt as it was: { "board_in_him": 0.0, "board_in_her": 0.03387237145351, &"leans": 31.8487126383619, &"head": 0.34233304858208, &"foot_up": -0.00311672687531, &"off": 0.14490050822496, &"off_at": 0.12, &"hem_over": -0.30411887168884, &"hem_in": 0.23108527411917 }
       heater, walk as it was: { "board_in_him": 0.0, "board_in_her": 0.03251182166741, &"leans": 31.8487126383619, &"head": 0.34233304858208, &"foot_up": 0.00576281547546, &"off": 0.14490053802729, &"off_at": 0.12, &"hem_over": -0.30989062786102, &"hem_in": 0.23181500091003 }
       heater, trot as it was: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 31.8487126383619, &"head": 0.34233304858208, &"foot_up": 0.25796520709991, &"off": 0.14490050077438, &"off_at": 0.12, &"hem_over": -0.13750469684601, &"hem_in": 0.23187751128123 }
       heater, canter as it was: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 31.8487126383619, &"head": 0.34233304858208, &"foot_up": 0.12483012676239, &"off": 0.14490051567554, &"off_at": 0.12, &"hem_over": -0.17612099647522, &"hem_in": 0.23321023536577 }
       heater, gallop as it was: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 23.4029902989418, &"head": 0.33864751458168, &"foot_up": 0.52703464031219, &"off": 0.12677708268166, &"off_at": 0.08, &"hem_over": 0.0249148607254, &"hem_in": 0.06341159893916 }
  [PASS] PLANT as it was: red in ["KR1", "KR3"]
KIT_RIDER_SUMMARY: passed=212 failed=25
```

**test_board_air [--fixed-fps 60]** @ 4cbfedc6 (rc=7, 74 s)
```
  [FAIL] BA2 :: kite_shield +cloak, halt: 16.8 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield, gallop: 5.1 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, halt: 13.5 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +bow +cloak, halt: 13.9 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield, gallop: 5.1 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, halt: 13.8 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +bow +cloak, halt: 13.9 cm of it in what is beneath
BOARD AIR: 91 checks, 7 failed, 13 open and known
```
