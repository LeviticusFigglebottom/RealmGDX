# RES 0101_122927_motion-kit5-p8_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 13:22 UTC. claude/prod-motion-kitseat-p8 96d9333e7. **Taken by GT7, 12:30 UTC: test_kit_rider, table_gear_on_back, test_gear_on_back, test_cloak_rider, test_cloak_under_board, test_board_air, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 5 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_gear_on_back: two rows of GB2 red, both at the gallop, the thing's middle 14 to 15 cm off its place on his back.** The suite was all green here on 10182a888 (weapons-flatbow4) this morning.
**test_cloak_under_board:** 11 rows of rolls red (you know 11), 0 other.
**test_board_air:** one row red, twice: BA2, heater_shield with the cloak, at the halt, 6.9 cm of it in what is beneath.
**table_gear_on_back (199 s, not an hour):** 41 red lines, 20 of them NEW by the table's own reckoning; these whole:
```
NEW GB2 :: crossbow_and_kite_cloak, halt, shield_back kite_shield: its middle 14.0 cm off (tick 115), socket (0.0, 0.22, 0.04)
NEW GB2 :: crossbow_and_kite_cloak, trot, shield_back kite_shield: its middle 13.6 cm off (tick 55), socket (0.0, 0.23, 0.04)
NEW GB2 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: its middle 15.0 cm off (tick 95), socket (0.0, 0.22, 0.04)
NEW GB2 :: kite_cloak, halt, shield_back kite_shield: its middle 14.0 cm off (tick 115), socket (0.0, 0.22, 0.04)
NEW GB2 :: kite_cloak, trot, shield_back kite_shield: its middle 13.5 cm off (tick 45), socket (0.0, 0.23, 0.04)
NEW GB2 :: kite_cloak, gallop, shield_back kite_shield: its middle 15.0 cm off (tick 95), socket (0.0, 0.22, 0.04)
NEW GB2 :: kite_tall_plate, halt, shield_back kite_shield: its middle 14.6 cm off (tick 30), socket (0.0, 0.24, 0.04)
NEW GB2 :: kite_tall_plate, trot, shield_back kite_shield: its middle 14.6 cm off (tick 15), socket (0.0, 0.22, 0.04)
NEW GB2 :: kite_tall_plate, gallop, shield_back kite_shield: its middle 14.4 cm off (tick 65), socket (0.0, 0.22, 0.04)
NEW GB2 :: heater_short, halt, shield_back heater_shield: its middle 16.3 cm off (tick 15), socket (0.0, 0.25, 0.04)
NEW GB2 :: heater_short, trot, shield_back heater_shield: its middle 12.5 cm off (tick 30), socket (0.0, 0.19, 0.04)
NEW GB2 :: spear_heater, halt, shield_back heater_shield: its middle 16.2 cm off (tick 20), socket (0.0, 0.26, 0.04)
NEW GB2 :: spear_heater, trot, shield_back heater_shield: its middle 14.0 cm off (tick 35), socket (0.0, 0.19, 0.04)
NEW GB2 :: spear_heater, gallop, shield_back heater_shield: its middle 16.6 cm off (tick 40), socket (0.0, 0.14, 0.01)
NEW GB2 :: bow_short, halt, stow_back recurve_bow: its middle 13.9 cm off (tick 15), socket (0.0, 0.25, 0.04)
NEW GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 26.8 cm off (tick 20), socket (0.13, 0.16, 0.04)
NEW GB4 :: bow_and_kite, halt, shield_back kite_shield: its middle 31.3 cm from his back
NEW GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 23.6 cm off (tick 50), socket (0.0, 0.25, 0.02)
NEW GB4 :: bow_and_kite, trot, shield_back kite_shield: its middle 26.9 cm from his back
NEW GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 14.9 cm off (tick 60), socket (0.0, 0.22, 0.0)
```

## Lines asked for

`test_kit_rider`, every line:
```
       round, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 21.0637033259506, &"head": 0.4083848297596, &"foot_up": 0.04774940013885, &"off": 0.13635296374559, &"off_at": 0.14, &"hem_over": 0.0200012922287, &"hem_in": 0.03062635751871 }
  [PASS] KR1 round, halt: the board 13.6 cm off his back and 21 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, halt: the cloak 3.1 cm in her
  [PASS] KR3 round, halt: its hem 2.0 cm over her
       round, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 21.0637043372987, &"head": 0.40737211704254, &"foot_up": 0.04777371883392, &"off": 0.13696528971195, &"off_at": 0.14, &"hem_over": 0.02014684677124, &"hem_in": 0.03610899906892 }
  [PASS] KR1 round, walk: the board 13.7 cm off his back and 21 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, walk: the cloak 3.6 cm in her
  [PASS] KR3 round, walk: its hem 2.0 cm over her
       round, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 19.4656289604892, &"head": 0.35192108154297, &"foot_up": 0.23830950260162, &"off": 0.11894601583481, &"off_at": 0.08, &"hem_over": 0.04109692573547, &"hem_in": 0.03787385133597 }
  [PASS] KR1 round, trot: the board 11.9 cm off his back and 19 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, trot: the cloak 3.8 cm in her
  [PASS] KR3 round, trot: its hem 4.1 cm over her
       round, canter: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 20.6226715533292, &"head": 0.3910099864006, &"foot_up": 0.11145639419556, &"off": 0.15441818535328, &"off_at": 0.12, &"hem_over": 0.02000105381012, &"hem_in": 0.03709220634057 }
  [PASS] KR1 round, canter: the board 15.4 cm off his back and 21 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, canter: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, canter: the cloak 3.7 cm in her
       round, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 19.4656289604892, &"head": 0.35192108154297, &"foot_up": 0.5429767370224, &"off": 0.11894606053829, &"off_at": 0.08, &"hem_over": 0.0249148607254, &"hem_in": 0.00353346971365 }
  [PASS] KR1 round, gallop: the board 11.9 cm off his back and 19 degrees out at its foot, 17.5 and 29 on foot
  [PASS] KR2 round, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round, gallop: the cloak 0.4 cm in her
       round_small, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 24.7932510324808, &"head": 0.41220921278, &"foot_up": 0.06306505203247, &"off": 0.12201769649982, &"off_at": 0.14, &"hem_over": 0.02000057697296, &"hem_in": 0.04817500325941 }
  [PASS] KR1 round_small, halt: the board 12.2 cm off his back and 25 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 round_small, halt: the cloak 4.8 cm in her
  [PASS] KR3 round_small, halt: its hem 2.0 cm over her
       round_small, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 24.7932510324808, &"head": 0.41203737258911, &"foot_up": 0.06307983398438, &"off": 0.13614179939032, &"off_at": 0.0, &"hem_over": 0.02012038230896, &"hem_in": 0.05299941955074 }
  [PASS] KR1 round_small, walk: the board 13.6 cm off his back and 25 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 round_small, walk: the cloak 5.3 cm in her
  [PASS] KR3 round_small, walk: its hem 2.0 cm over her
       round_small, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 21.0842561007556, &"head": 0.36632466316223, &"foot_up": 0.21636688709259, &"off": 0.12261173129082, &"off_at": 0.1, &"hem_over": 0.02000093460083, &"hem_in": 0.04614277619582 }
  [PASS] KR1 round_small, trot: the board 12.3 cm off his back and 21 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 round_small, trot: the cloak 4.6 cm in her
  [PASS] KR3 round_small, trot: its hem 2.0 cm over her
       round_small, canter: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 25.2269830999157, &"head": 0.39986670017242, &"foot_up": 0.1240770816803, &"off": 0.13374106585979, &"off_at": 0.12, &"hem_over": 0.02000105381012, &"hem_in": 0.05251073470482 }
  [PASS] KR1 round_small, canter: the board 13.4 cm off his back and 25 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, canter: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 round_small, canter: the cloak 5.3 cm in her
       round_small, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 21.0842561007556, &"head": 0.36632466316223, &"foot_up": 0.50491535663605, &"off": 0.12261182069778, &"off_at": 0.1, &"hem_over": 0.02000021934509, &"hem_in": 0.01435737059667 }
  [PASS] KR1 round_small, gallop: the board 12.3 cm off his back and 21 degrees out at its foot, 13.4 and 30 on foot
  [PASS] KR2 round_small, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 round_small, gallop: the cloak 1.4 cm in her
       tower, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 4.11239533725646, &"head": 0.67358922958374, &"foot_up": 0.05871307849884, &"off": 0.26258558034897, &"off_at": 0.16, &"hem_over": 0.0200012922287, &"hem_in": 0.03134473103743 }
  [FAIL] KR1 tower, halt: the board 26.3 cm off his back and 4 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, halt: the cloak 3.1 cm in her
  [PASS] KR3 tower, halt: its hem 2.0 cm over her
       tower, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 4.11239533725646, &"head": 0.67990946769714, &"foot_up": 0.05960547924042, &"off": 0.26258558034897, &"off_at": 0.16, &"hem_over": 0.02013075351715, &"hem_in": 0.03556849039518 }
  [FAIL] KR1 tower, walk: the board 26.3 cm off his back and 4 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, walk: the cloak 3.6 cm in her
  [PASS] KR3 tower, walk: its hem 2.0 cm over her
       tower, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 17.0744099642875, &"head": 0.64314496517181, &"foot_up": 0.0909298658371, &"off": 0.27831870317459, &"off_at": 0.12, &"hem_over": 0.02000117301941, &"hem_in": 0.03836620740401 }
  [FAIL] KR1 tower, trot: the board 27.8 cm off his back and 17 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, trot: the cloak 3.8 cm in her
  [PASS] KR3 tower, trot: its hem 2.0 cm over her
       tower, canter: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 5.49474808581952, &"head": 0.67163324356079, &"foot_up": 0.080601811409, &"off": 0.27030456066132, &"off_at": 0.12, &"hem_over": 0.02000105381012, &"hem_in": 0.03688114170845 }
  [FAIL] KR1 tower, canter: the board 27.0 cm off his back and 5 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, canter: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, canter: the cloak 3.7 cm in her
       tower, gallop: { "board_in_him": 0.0, "board_in_her": 0.01426734312987, &"leans": 7.3626388433933, &"head": 0.37083745002747, &"foot_up": 0.14478695392609, &"off": 0.15985098481178, &"off_at": 0.14, &"hem_over": 0.0249148607254, &"hem_in": 0.00353873326228 }
  [PASS] KR1 tower, gallop: the board 16.0 cm off his back and 7 degrees out at its foot, 19.5 and 19 on foot
  [PASS] KR2 tower, gallop: the board 1.4 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 tower, gallop: the cloak 0.4 cm in her
       heater, halt: { "board_in_him": 0.0, "board_in_her": 0.01466240882874, &"leans": 21.5300238517195, &"head": 0.46141862869263, &"foot_up": 0.01617860794067, &"off": 0.10872209072113, &"off_at": 0.12, &"hem_over": 0.02000105381012, &"hem_in": 0.03124279792492 }
  [PASS] KR1 heater, halt: the board 10.9 cm off his back and 22 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, halt: the board 1.5 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, halt: the cloak 3.1 cm in her
  [PASS] KR3 heater, halt: its hem 2.0 cm over her
       heater, walk: { "board_in_him": 0.0, "board_in_her": 0.01562431682478, &"leans": 21.9717144726913, &"head": 0.46025711297989, &"foot_up": 0.01735293865204, &"off": 0.12283695489168, &"off_at": 0.16, &"hem_over": 0.0201278924942, &"hem_in": 0.03564907587492 }
  [PASS] KR1 heater, walk: the board 12.3 cm off his back and 22 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, walk: the board 1.6 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, walk: the cloak 3.6 cm in her
  [PASS] KR3 heater, walk: its hem 2.0 cm over her
       heater, trot: { "board_in_him": 0.0, "board_in_her": 0.00837223285284, &"leans": 23.4029902989418, &"head": 0.3859595656395, &"foot_up": 0.18007206916809, &"off": 0.16344341635704, &"off_at": 0.12, &"hem_over": 0.02000117301941, &"hem_in": 0.03762620779184 }
  [PASS] KR1 heater, trot: the board 16.3 cm off his back and 23 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, trot: the board 0.8 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, trot: the cloak 3.8 cm in her
  [PASS] KR3 heater, trot: its hem 2.0 cm over her
       heater, canter: { "board_in_him": 0.0, "board_in_her": 0.01602209164546, &"leans": 23.4029902989418, &"head": 0.43590140342712, &"foot_up": 0.04363405704498, &"off": 0.16344341635704, &"off_at": 0.12, &"hem_over": 0.02000033855438, &"hem_in": 0.03633901110062 }
  [PASS] KR1 heater, canter: the board 16.3 cm off his back and 23 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, canter: the board 1.6 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, canter: the cloak 3.6 cm in her
       heater, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 23.4029902989418, &"head": 0.33864751458168, &"foot_up": 0.52703464031219, &"off": 0.12677708268166, &"off_at": 0.08, &"hem_over": 0.02491497993469, &"hem_in": 0.00353737611037 }
  [PASS] KR1 heater, gallop: the board 12.7 cm off his back and 23 degrees out at its foot, 14.5 and 32 on foot
  [PASS] KR2 heater, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater, gallop: the cloak 0.4 cm in her
       heater_bare, halt: { "board_in_him": 0.04, "board_in_her": 0.0, &"leans": 18.719011476596, &"head": 0.50902432203293, &"foot_up": 0.05211186408997, &"off": 0.0532590597868, &"off_at": 0.24 }
  [PASS] KR1 heater_bare, halt: the board 5.3 cm off his back and 19 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, halt: the board 0.0 cm in her, 4.0 in him (2.0 on foot)
       heater_bare, walk: { "board_in_him": 0.04, "board_in_her": 0.0, &"leans": 18.719011476596, &"head": 0.50902134180069, &"foot_up": 0.05265212059021, &"off": 0.0532590597868, &"off_at": 0.24 }
  [PASS] KR1 heater_bare, walk: the board 5.3 cm off his back and 19 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, walk: the board 0.0 cm in her, 4.0 in him (2.0 on foot)
       heater_bare, trot: { "board_in_him": 0.02, "board_in_her": 0.0, &"leans": 18.719011476596, &"head": 0.46655702590942, &"foot_up": 0.07269775867462, &"off": 0.07315653562546, &"off_at": 0.06 }
  [PASS] KR1 heater_bare, trot: the board 7.3 cm off his back and 19 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, trot: the board 0.0 cm in her, 2.0 in him (2.0 on foot)
       heater_bare, canter: { "board_in_him": 0.04, "board_in_her": 0.0, &"leans": 18.719011476596, &"head": 0.50194716453552, &"foot_up": 0.06397128105164, &"off": 0.0532590597868, &"off_at": 0.24 }
  [PASS] KR1 heater_bare, canter: the board 5.3 cm off his back and 19 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, canter: the board 0.0 cm in her, 4.0 in him (2.0 on foot)
       heater_bare, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 12.9529435282842, &"head": 0.32972440123558, &"foot_up": 0.36615180969238, &"off": 0.07315662503242, &"off_at": 0.06 }
  [PASS] KR1 heater_bare, gallop: the board 7.3 cm off his back and 13 degrees out at its foot, 7.5 and 13 on foot
  [PASS] KR2 heater_bare, gallop: the board 0.0 cm in her, 0.0 in him (2.0 on foot)
       heater_small, halt: { "board_in_him": 0.0, "board_in_her": 0.00925493790553, &"leans": 20.4990990693684, &"head": 0.47377172112465, &"foot_up": 0.01575636863708, &"off": 0.09458339214325, &"off_at": 0.0, &"hem_over": 0.02000045776367, &"hem_in": 0.04828269875819 }
  [PASS] KR1 heater_small, halt: the board 9.5 cm off his back and 20 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, halt: the board 0.9 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, halt: the cloak 4.8 cm in her
  [PASS] KR3 heater_small, halt: its hem 2.0 cm over her
       heater_small, walk: { "board_in_him": 0.0, "board_in_her": 0.01426092026146, &"leans": 20.4990990693684, &"head": 0.47266736626625, &"foot_up": 0.01559042930603, &"off": 0.09721330553293, &"off_at": 0.0, &"hem_over": 0.02012145519257, &"hem_in": 0.05299847741281 }
  [PASS] KR1 heater_small, walk: the board 9.7 cm off his back and 20 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, walk: the board 1.4 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, walk: the cloak 5.3 cm in her
  [PASS] KR3 heater_small, walk: its hem 2.0 cm over her
       heater_small, trot: { "board_in_him": 0.0, "board_in_her": 0.01992098429264, &"leans": 22.6434514371038, &"head": 0.40280613303185, &"foot_up": 0.14757740497589, &"off": 0.13752195239067, &"off_at": 0.1, &"hem_over": 0.02000093460083, &"hem_in": 0.04615612763625 }
  [PASS] KR1 heater_small, trot: the board 13.8 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, trot: the board 2.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, trot: the cloak 4.6 cm in her
  [PASS] KR3 heater_small, trot: its hem 2.0 cm over her
       heater_small, canter: { "board_in_him": 0.0, "board_in_her": 0.01510280462412, &"leans": 22.6434514371038, &"head": 0.45117801427841, &"foot_up": 0.04798114299774, &"off": 0.13752193748951, &"off_at": 0.1, &"hem_over": 0.02000105381012, &"hem_in": 0.05251700694744 }
  [PASS] KR1 heater_small, canter: the board 13.8 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, canter: the board 1.5 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_small, canter: the cloak 5.3 cm in her
       heater_small, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 22.6434514371038, &"head": 0.35964146256447, &"foot_up": 0.47339880466461, &"off": 0.13752204179764, &"off_at": 0.1, &"hem_over": 0.02000021934509, &"hem_in": 0.01435704047863 }
  [PASS] KR1 heater_small, gallop: the board 13.8 cm off his back and 23 degrees out at its foot, 14.1 and 31 on foot
  [PASS] KR2 heater_small, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_small, gallop: the cloak 1.4 cm in her
       heater_large, halt: { "board_in_him": 0.0, "board_in_her": 0.0077272433501, &"leans": 21.3566358318992, &"head": 0.45583552122116, &"foot_up": 0.02034151554108, &"off": 0.14234326779842, &"off_at": 0.08, &"hem_over": 0.02000141143799, &"hem_in": 0.03112608286051 }
  [PASS] KR1 heater_large, halt: the board 14.2 cm off his back and 21 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, halt: the board 0.8 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, halt: the cloak 3.1 cm in her
  [PASS] KR3 heater_large, halt: its hem 2.0 cm over her
       heater_large, walk: { "board_in_him": 0.0, "board_in_her": 0.01093124976525, &"leans": 24.2196994407137, &"head": 0.4546405673027, &"foot_up": 0.03272175788879, &"off": 0.14234326779842, &"off_at": 0.08, &"hem_over": 0.0201313495636, &"hem_in": 0.03860521942285 }
  [PASS] KR1 heater_large, walk: the board 14.2 cm off his back and 24 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, walk: the board 1.1 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, walk: the cloak 3.9 cm in her
  [PASS] KR3 heater_large, walk: its hem 2.0 cm over her
       heater_large, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 24.6620014686906, &"head": 0.37692299485207, &"foot_up": 0.24606227874756, &"off": 0.12632820010185, &"off_at": 0.1, &"hem_over": 0.0210075378418, &"hem_in": 0.03046282988328 }
  [PASS] KR1 heater_large, trot: the board 12.6 cm off his back and 25 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, trot: the cloak 3.0 cm in her
  [PASS] KR3 heater_large, trot: its hem 2.1 cm over her
       heater_large, canter: { "board_in_him": 0.0, "board_in_her": 0.00307417771755, &"leans": 24.6620014686906, &"head": 0.427454829216, &"foot_up": 0.09304583072662, &"off": 0.12632817029953, &"off_at": 0.1, &"hem_over": 0.02000033855438, &"hem_in": 0.03114929199219 }
  [PASS] KR1 heater_large, canter: the board 12.6 cm off his back and 25 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, canter: the board 0.3 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, canter: the cloak 3.1 cm in her
       heater_large, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 24.6620014686906, &"head": 0.36986911296844, &"foot_up": 0.59149920940399, &"off": 0.12632822990417, &"off_at": 0.1, &"hem_over": 0.13874852657318, &"hem_in": 0.00291783626263 }
  [PASS] KR1 heater_large, gallop: the board 12.6 cm off his back and 25 degrees out at its foot, 18.3 and 32 on foot
  [PASS] KR2 heater_large, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_large, gallop: the cloak 0.3 cm in her
       heater_bow, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 22.9043305706882, &"head": 0.50012385845184, &"foot_up": 0.06797516345978, &"off": 0.22780663520098, &"off_at": 0.14, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000117301941, &"hem_in": 0.03109429982992 }
  [PASS] KR1 heater_bow, halt: the board 22.8 cm off his back and 23 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, halt: the cloak 3.1 cm in her
  [PASS] KR3 heater_bow, halt: its hem 2.0 cm over her
  [PASS] KR4 heater_bow, halt: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 22.9043298141747, &"head": 0.49896061420441, &"foot_up": 0.0684005022049, &"off": 0.23126175999641, &"off_at": 0.12, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02014231681824, &"hem_in": 0.0359801705067 }
  [PASS] KR1 heater_bow, walk: the board 23.1 cm off his back and 23 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, walk: the cloak 3.6 cm in her
  [PASS] KR3 heater_bow, walk: its hem 2.0 cm over her
  [PASS] KR4 heater_bow, walk: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow, trot: { "board_in_him": 0.0, "board_in_her": 0.02430458191114, &"leans": 15.6999367563041, &"head": 0.4209571480751, &"foot_up": 0.11604011058807, &"off": 0.21996709704399, &"off_at": 0.12, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000117301941, &"hem_in": 0.03776796597701 }
  [PASS] KR1 heater_bow, trot: the board 22.0 cm off his back and 16 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, trot: the board 2.4 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, trot: the cloak 3.8 cm in her
  [PASS] KR3 heater_bow, trot: its hem 2.0 cm over her
  [PASS] KR4 heater_bow, trot: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow, canter: { "board_in_him": 0.0, "board_in_her": 0.02508506958301, &"leans": 22.9043298141747, &"head": 0.47736278176308, &"foot_up": 0.07238268852234, &"off": 0.23126173019409, &"off_at": 0.12, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000069618225, &"hem_in": 0.03677447002668 }
  [PASS] KR1 heater_bow, canter: the board 23.1 cm off his back and 23 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, canter: the board 2.5 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, canter: the cloak 3.7 cm in her
  [PASS] KR4 heater_bow, canter: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 13.8280357050582, &"head": 0.33087310194969, &"foot_up": 0.4621285200119, &"off": 0.20241820812225, &"off_at": 0.14, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02491497993469, &"hem_in": 0.0035355421213 }
  [PASS] KR1 heater_bow, gallop: the board 20.2 cm off his back and 14 degrees out at its foot, 20.2 and 23 on foot
  [PASS] KR2 heater_bow, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow, gallop: the cloak 0.4 cm in her
  [PASS] KR4 heater_bow, gallop: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 20.2442779597425, &"head": 0.52676349878311, &"foot_up": 0.07243263721466, &"off": 0.29095885157585, &"off_at": 0.0, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000105381012, &"hem_in": 0.04883526602099 }
  [FAIL] KR1 heater_bow_small, halt: the board 29.1 cm off his back and 20 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, halt: the cloak 4.9 cm in her
  [PASS] KR3 heater_bow_small, halt: its hem 2.0 cm over her
  [PASS] KR4 heater_bow_small, halt: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 20.2442786323418, &"head": 0.52597320079803, &"foot_up": 0.07328629493713, &"off": 0.29095885902643, &"off_at": 0.0, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02012133598328, &"hem_in": 0.0528460356497 }
  [FAIL] KR1 heater_bow_small, walk: the board 29.1 cm off his back and 20 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, walk: the cloak 5.3 cm in her
  [PASS] KR3 heater_bow_small, walk: its hem 2.0 cm over her
  [PASS] KR4 heater_bow_small, walk: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, trot: { "board_in_him": 0.0, "board_in_her": 0.00511874235593, &"leans": 20.244278871603, &"head": 0.46525827050209, &"foot_up": 0.08565092086792, &"off": 0.21996521949768, &"off_at": 0.08, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000093460083, &"hem_in": 0.04653034087939 }
  [PASS] KR1 heater_bow_small, trot: the board 22.0 cm off his back and 20 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, trot: the board 0.5 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, trot: the cloak 4.7 cm in her
  [PASS] KR3 heater_bow_small, trot: its hem 2.0 cm over her
  [PASS] KR4 heater_bow_small, trot: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, canter: { "board_in_him": 0.0, "board_in_her": 0.00135217813345, &"leans": 20.2442779597425, &"head": 0.50965249538422, &"foot_up": 0.08604872226715, &"off": 0.22174407541752, &"off_at": 0.0, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000093460083, &"hem_in": 0.0525577215048 }
  [PASS] KR1 heater_bow_small, canter: the board 22.2 cm off his back and 20 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, canter: the board 0.1 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 heater_bow_small, canter: the cloak 5.3 cm in her
  [PASS] KR4 heater_bow_small, canter: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater_bow_small, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 11.6491008392087, &"head": 0.34969744086266, &"foot_up": 0.40807330608368, &"off": 0.21996536850929, &"off_at": 0.08, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000021934509, &"hem_in": 0.0143622306677 }
  [PASS] KR1 heater_bow_small, gallop: the board 22.0 cm off his back and 12 degrees out at its foot, 22.0 and 21 on foot
  [PASS] KR2 heater_bow_small, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 heater_bow_small, gallop: the cloak 1.4 cm in her
  [PASS] KR4 heater_bow_small, gallop: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       kite, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 15.8590282097264, &"head": 0.61822134256363, &"foot_up": 0.04840016365051, &"off": 0.17108306288719, &"off_at": 0.16, &"hem_over": 0.02000057697296, &"hem_in": 0.03118916291457 }
  [PASS] KR1 kite, halt: the board 17.1 cm off his back and 16 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, halt: the cloak 3.1 cm in her
  [PASS] KR3 kite, halt: its hem 2.0 cm over her
       kite, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 17.2836021951565, &"head": 0.62277048826218, &"foot_up": 0.05713164806366, &"off": 0.18082862347364, &"off_at": 0.16, &"hem_over": 0.02014851570129, &"hem_in": 0.03591780570837 }
  [PASS] KR1 kite, walk: the board 18.1 cm off his back and 17 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, walk: the cloak 3.6 cm in her
  [PASS] KR3 kite, walk: its hem 2.0 cm over her
       kite, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 20.2806490951277, &"head": 0.55552494525909, &"foot_up": 0.08849227428436, &"off": 0.26125314831734, &"off_at": 0.16, &"hem_over": 0.02000069618225, &"hem_in": 0.03818762852595 }
  [FAIL] KR1 kite, trot: the board 26.1 cm off his back and 20 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, trot: the cloak 3.8 cm in her
  [PASS] KR3 kite, trot: its hem 2.0 cm over her
       kite, canter: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 20.2806490951277, &"head": 0.60055685043335, &"foot_up": 0.08211517333984, &"off": 0.26125314831734, &"off_at": 0.16, &"hem_over": 0.02000105381012, &"hem_in": 0.03711500397095 }
  [FAIL] KR1 kite, canter: the board 26.1 cm off his back and 20 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, canter: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, canter: the cloak 3.7 cm in her
       kite, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 10.2398786561599, &"head": 0.37632021307945, &"foot_up": 0.38142883777618, &"off": 0.14112281799316, &"off_at": 0.06, &"hem_over": 0.0249148607254, &"hem_in": 0.00353737611037 }
  [PASS] KR1 kite, gallop: the board 14.1 cm off his back and 10 degrees out at its foot, 22.7 and 19 on foot
  [PASS] KR2 kite, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite, gallop: the cloak 0.4 cm in her
       kite_small, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 14.2945891093517, &"head": 0.61962568759918, &"foot_up": 0.0339937210083, &"off": 0.15258194506168, &"off_at": 0.06, &"hem_over": 0.02000105381012, &"hem_in": 0.04807584131918 }
  [PASS] KR1 kite_small, halt: the board 15.3 cm off his back and 14 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, halt: the cloak 4.8 cm in her
  [PASS] KR3 kite_small, halt: its hem 2.0 cm over her
       kite_small, walk: { "board_in_him": 0.02, "board_in_her": 0.0, &"leans": 17.0506746120371, &"head": 0.62422496080399, &"foot_up": 0.0451602935791, &"off": 0.17643313109875, &"off_at": 0.04, &"hem_over": 0.02011299133301, &"hem_in": 0.05298516442699 }
  [PASS] KR1 kite_small, walk: the board 17.6 cm off his back and 17 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, walk: the board 0.0 cm in her, 2.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, walk: the cloak 5.3 cm in her
  [PASS] KR3 kite_small, walk: its hem 2.0 cm over her
       kite_small, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 20.3321123449112, &"head": 0.55385375022888, &"foot_up": 0.07079172134399, &"off": 0.18688827753067, &"off_at": 0.0, &"hem_over": 0.02000117301941, &"hem_in": 0.04605489143958 }
  [PASS] KR1 kite_small, trot: the board 18.7 cm off his back and 20 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, trot: the cloak 4.6 cm in her
  [PASS] KR3 kite_small, trot: its hem 2.0 cm over her
       kite_small, canter: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 19.3526547875914, &"head": 0.5998443365097, &"foot_up": 0.06694376468658, &"off": 0.18413305282593, &"off_at": 0.0, &"hem_over": 0.02000105381012, &"hem_in": 0.05246437146113 }
  [PASS] KR1 kite_small, canter: the board 18.4 cm off his back and 19 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, canter: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [FAIL] KR3 kite_small, canter: the cloak 5.2 cm in her
       kite_small, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 14.7369751799346, &"head": 0.39753168821335, &"foot_up": 0.38663303852081, &"off": 0.16058000922203, &"off_at": 0.08, &"hem_over": 0.02000021934509, &"hem_in": 0.01435322578137 }
  [PASS] KR1 kite_small, gallop: the board 16.1 cm off his back and 15 degrees out at its foot, 17.0 and 24 on foot
  [PASS] KR2 kite_small, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_small, gallop: the cloak 1.4 cm in her
       kite_large_bow, halt: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 10.8419798430103, &"head": 0.61710584163666, &"foot_up": 0.03706610202789, &"off": 0.22995482385159, &"off_at": 0.08, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000141143799, &"hem_in": 0.03113776537088 }
  [PASS] KR1 kite_large_bow, halt: the board 23.0 cm off his back and 11 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, halt: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, halt: the cloak 3.1 cm in her
  [PASS] KR3 kite_large_bow, halt: its hem 2.0 cm over her
  [PASS] KR4 kite_large_bow, halt: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, walk: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 10.8419798430103, &"head": 0.62283354997635, &"foot_up": 0.03721630573273, &"off": 0.23159505426884, &"off_at": 0.1, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.0201461315155, &"hem_in": 0.03874939771799 }
  [PASS] KR1 kite_large_bow, walk: the board 23.2 cm off his back and 11 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, walk: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, walk: the cloak 3.9 cm in her
  [PASS] KR3 kite_large_bow, walk: its hem 2.0 cm over her
  [PASS] KR4 kite_large_bow, walk: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, trot: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 11.9999067680514, &"head": 0.54886943101883, &"foot_up": 0.09857511520386, &"off": 0.26955643296242, &"off_at": 0.0, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000093460083, &"hem_in": 0.03037731097295 }
  [PASS] KR1 kite_large_bow, trot: the board 27.0 cm off his back and 12 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, trot: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, trot: the cloak 3.0 cm in her
  [PASS] KR3 kite_large_bow, trot: its hem 2.0 cm over her
  [PASS] KR4 kite_large_bow, trot: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, canter: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 11.9999071297677, &"head": 0.59755289554596, &"foot_up": 0.05181765556335, &"off": 0.27111665904522, &"off_at": 0.0, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000105381012, &"hem_in": 0.03148307188963 }
  [PASS] KR1 kite_large_bow, canter: the board 27.1 cm off his back and 12 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, canter: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, canter: the cloak 3.1 cm in her
  [PASS] KR4 kite_large_bow, canter: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       kite_large_bow, gallop: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 8.96757436509841, &"head": 0.40800756216049, &"foot_up": 0.46225798130035, &"off": 0.23168984055519, &"off_at": 0.04, "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.1387482881546, &"hem_in": 0.00290325604952 }
  [PASS] KR1 kite_large_bow, gallop: the board 23.2 cm off his back and 9 degrees out at its foot, 27.5 and 18 on foot
  [PASS] KR2 kite_large_bow, gallop: the board 0.0 cm in her, 0.0 in him (0.0 on foot)
  [PASS] KR3 kite_large_bow, gallop: the cloak 0.3 cm in her
  [PASS] KR4 kite_large_bow, gallop: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       bow, halt: { "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000069618225, &"hem_in": 0.03649117946625 }
  [PASS] KR3 bow, halt: the cloak 3.6 cm in her
  [PASS] KR3 bow, halt: its hem 2.0 cm over her
  [PASS] KR4 bow, halt: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       bow, walk: { "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02022242546082, &"hem_in": 0.04454853534698 }
  [FAIL] KR3 bow, walk: the cloak 4.5 cm in her
  [PASS] KR3 bow, walk: its hem 2.0 cm over her
  [PASS] KR4 bow, walk: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       bow, trot: { "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000164985657, &"hem_in": 0.03392875744746 }
  [PASS] KR3 bow, trot: the cloak 3.4 cm in her
  [PASS] KR3 bow, trot: its hem 2.0 cm over her
  [PASS] KR4 bow, trot: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       bow, canter: { "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.02000093460083, &"hem_in": 0.04011359214783 }
  [FAIL] KR3 bow, canter: the cloak 4.0 cm in her
  [PASS] KR4 bow, canter: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       bow, gallop: { "bow_in_him": 0.0, "bow_in_her": 0.0, &"hem_over": 0.247554063797, &"hem_in": 0.0 }
  [PASS] KR3 bow, gallop: the cloak 0.0 cm in her
  [PASS] KR4 bow, gallop: the bow 0.0 cm in her, 0.0 in him (0.0 on foot)
       heater, halt as it was: { "board_in_him": 0.0, "board_in_her": 0.03387237145351, &"leans": 31.8487126383619, &"head": 0.34233304858208, &"foot_up": -0.00311672687531, &"off": 0.14490050822496, &"off_at": 0.12, &"hem_over": -0.30411887168884, &"hem_in": 0.23108853374082 }
       heater, walk as it was: { "board_in_him": 0.0, "board_in_her": 0.03251182166741, &"leans": 31.8487126383619, &"head": 0.34233304858208, &"foot_up": 0.00576281547546, &"off": 0.14490053802729, &"off_at": 0.12, &"hem_over": -0.30986881256104, &"hem_in": 0.23181565770736 }
       heater, trot as it was: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 31.8487126383619, &"head": 0.34233304858208, &"foot_up": 0.25796520709991, &"off": 0.14490050077438, &"off_at": 0.12, &"hem_over": -0.13750445842743, &"hem_in": 0.23149510622025 }
       heater, canter as it was: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 31.8487126383619, &"head": 0.34233304858208, &"foot_up": 0.12483012676239, &"off": 0.14490051567554, &"off_at": 0.12, &"hem_over": -0.1761212348938, &"hem_in": 0.23376879787687 }
       heater, gallop as it was: { "board_in_him": 0.0, "board_in_her": 0.0, &"leans": 23.4029902989418, &"head": 0.33864751458168, &"foot_up": 0.52703464031219, &"off": 0.12677708268166, &"off_at": 0.08, &"hem_over": 0.0249148607254, &"hem_in": 0.06341390976539 }
  [PASS] PLANT as it was: red in ["KR1", "KR3"]
KIT_RIDER_SUMMARY: passed=211 failed=26
```

## Red
- `test_kit_rider` rc 1, 105 s, 0 SCRIPT ERROR, peak 3827 MB, 1 beside at start
    - [FAIL] KR3 round_small, halt: the cloak 4.8 cm in her
    - [FAIL] KR3 round_small, walk: the cloak 5.3 cm in her
    - [FAIL] KR3 round_small, trot: the cloak 4.6 cm in her
    - [FAIL] KR3 round_small, canter: the cloak 5.3 cm in her
    - [FAIL] KR1 tower, halt: the board 26.3 cm off his back and 4 degrees out at its foot, 19.5 and 19 on foot
    - [FAIL] KR1 tower, walk: the board 26.3 cm off his back and 4 degrees out at its foot, 19.5 and 19 on foot
    - [FAIL] KR1 tower, trot: the board 27.8 cm off his back and 17 degrees out at its foot, 19.5 and 19 on foot
    - [FAIL] KR1 tower, canter: the board 27.0 cm off his back and 5 degrees out at its foot, 19.5 and 19 on foot
    - [FAIL] KR3 heater_small, halt: the cloak 4.8 cm in her
    - [FAIL] KR3 heater_small, walk: the cloak 5.3 cm in her
    - [FAIL] KR3 heater_small, trot: the cloak 4.6 cm in her
    - [FAIL] KR3 heater_small, canter: the cloak 5.3 cm in her
    - [FAIL] KR1 heater_bow_small, halt: the board 29.1 cm off his back and 20 degrees out at its foot, 22.0 and 21 on foot
    - [FAIL] KR3 heater_bow_small, halt: the cloak 4.9 cm in her
    - [FAIL] KR1 heater_bow_small, walk: the board 29.1 cm off his back and 20 degrees out at its foot, 22.0 and 21 on foot
    - [FAIL] KR3 heater_bow_small, walk: the cloak 5.3 cm in her
    - [FAIL] KR3 heater_bow_small, trot: the cloak 4.7 cm in her
    - [FAIL] KR3 heater_bow_small, canter: the cloak 5.3 cm in her
    - [FAIL] KR1 kite, trot: the board 26.1 cm off his back and 20 degrees out at its foot, 22.7 and 19 on foot
    - [FAIL] KR1 kite, canter: the board 26.1 cm off his back and 20 degrees out at its foot, 22.7 and 19 on foot
    - [FAIL] KR3 kite_small, halt: the cloak 4.8 cm in her
    - [FAIL] KR3 kite_small, walk: the cloak 5.3 cm in her
    - [FAIL] KR3 kite_small, trot: the cloak 4.6 cm in her
    - [FAIL] KR3 kite_small, canter: the cloak 5.2 cm in her
    - [FAIL] KR3 bow, walk: the cloak 4.5 cm in her
    - [FAIL] KR3 bow, canter: the cloak 4.0 cm in her
- `test_gear_on_back` rc 1, 54 s, 0 SCRIPT ERROR, peak 3784 MB, 1 beside at start
    - [FAIL] GB2 :: kite_tall_plate, gallop, shield_back kite_shield: its middle 14.6 cm off (tick 5), socket (0.0, 0.26, 0.04)
    - [FAIL] GB2 :: bow_short, gallop, stow_back recurve_bow: its middle 13.9 cm off (tick 15), socket (0.0, 0.25, 0.04)
- `test_cloak_under_board` rc 1, 296 s, 0 SCRIPT ERROR, peak 3783 MB, 1 beside at start
    - [FAIL] CB1 heater, roll_ahead: at most 201 cells of cloth before the shield, 16.3 cm (tick 16); a calf -13.1 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm; of the gown 6 cells at most, 0.3 on the mean (were 10, 0.6)
    - [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 12.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm; of the gown 17 cells at most, 0.6 on the mean (were 19, 0.7)
    - [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf -4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 22 cells, 7.3 cm, calf 13.0 cm; of the gown 20 cells at most, 0.6 on the mean (were 17, 1.0)
    - [FAIL] CB1 kite, mail, roll_ahead: at most 143 cells of cloth before the shield, 14.8 cm (tick 17); a calf -14.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm; of the gown 7 cells at most, 0.2 on the mean (were 13, 0.5)
    - [FAIL] CB1 kite, mail, roll_back: at most 126 cells of cloth before the shield, 17.9 cm (tick 14); a calf 9.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm; of the gown 20 cells at most, 0.6 on the mean (were 19, 0.5)
    - [FAIL] CB1 kite, mail, roll_left: at most 152 cells of cloth before the shield, 14.6 cm (tick 18); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm; of the gown 18 cells at most, 0.6 on the mean (were 16, 0.6)
    - [FAIL] CB1 round, short woman, roll_ahead: at most 234 cells of cloth before the shield, 21.4 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm; of the gown 11 cells at most, 0.7 on the mean (were 7, 0.1)
    - [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
    - [FAIL] CB1 round, short woman, roll_back: at most 258 cells of cloth before the shield, 28.2 cm (tick 15); a calf 4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 217 cells, 22.1 cm, calf 10.0 cm; of the gown 21 cells at most, 0.6 on the mean (were 13, 0.3)
    - [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm; of the gown 17 cells at most, 1.0 on the mean (were 8, 0.3)
    - [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
- `test_board_air` rc 2, 66 s, 0 SCRIPT ERROR, peak 3790 MB, 1 beside at start
    - [FAIL] BA2 :: heater_shield +cloak, halt: 6.9 cm of it in what is beneath
    - [FAIL] BA2 :: heater_shield +cloak, halt: 6.9 cm of it in what is beneath
- `table_gear_on_back` rc 1, 199 s, 0 SCRIPT ERROR, peak 3802 MB, 1 beside at start
    - [FAIL] GB2 :: crossbow_and_kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
    - [FAIL] NEW GB2 :: crossbow_and_kite_cloak, halt, shield_back kite_shield: its middle 14.0 cm off (tick 115), socket (0.0, 0.22, 0.04)
    - [FAIL] NEW GB2 :: crossbow_and_kite_cloak, trot, shield_back kite_shield: its middle 13.6 cm off (tick 55), socket (0.0, 0.23, 0.04)
    - [FAIL] NEW GB2 :: crossbow_and_kite_cloak, gallop, shield_back kite_shield: its middle 15.0 cm off (tick 95), socket (0.0, 0.22, 0.04)
    - [FAIL] GB2 :: kite_cloak, sit, shield_back kite_shield: its middle 14.6 cm off (tick 20), socket (0.39, 0.08, 0.07) (known: 14.6, before 12.8)
    - [FAIL] NEW GB2 :: kite_cloak, halt, shield_back kite_shield: its middle 14.0 cm off (tick 115), socket (0.0, 0.22, 0.04)
    - [FAIL] NEW GB2 :: kite_cloak, trot, shield_back kite_shield: its middle 13.5 cm off (tick 45), socket (0.0, 0.23, 0.04)
    - [FAIL] NEW GB2 :: kite_cloak, gallop, shield_back kite_shield: its middle 15.0 cm off (tick 95), socket (0.0, 0.22, 0.04)
    - [FAIL] GB1 :: heater_cloak, walk, stow_hip arming_sword: 6.8 cm off at the nearest (tick 125) (known: 6.8, before 0.0)
    - [FAIL] GB1 :: heater_cloak, back, stow_hip arming_sword: 6.4 cm off at the nearest (tick 75) (known: 6.4, before 0.0)
    - [FAIL] GB2 :: heater_cloak, sit, shield_back heater_shield: its middle 12.5 cm off (tick 20), socket (0.35, -0.06, 0.01) (known: 12.5, before 0.0)
    - [FAIL] NEW GB2 :: kite_tall_plate, halt, shield_back kite_shield: its middle 14.6 cm off (tick 30), socket (0.0, 0.24, 0.04)
    - [FAIL] NEW GB2 :: kite_tall_plate, trot, shield_back kite_shield: its middle 14.6 cm off (tick 15), socket (0.0, 0.22, 0.04)
    - [FAIL] NEW GB2 :: kite_tall_plate, gallop, shield_back kite_shield: its middle 14.4 cm off (tick 65), socket (0.0, 0.22, 0.04)
    - [FAIL] GB2 :: heater_short, sit, shield_back heater_shield: its middle 14.8 cm off (tick 30), socket (0.4, -0.02, -0.01) (known: 14.8, before 14.8)
    - [FAIL] NEW GB2 :: heater_short, halt, shield_back heater_shield: its middle 16.3 cm off (tick 15), socket (0.0, 0.25, 0.04)
    - [FAIL] NEW GB2 :: heater_short, trot, shield_back heater_shield: its middle 12.5 cm off (tick 30), socket (0.0, 0.19, 0.04)
    - [FAIL] GB2 :: heater_short, gallop, shield_back heater_shield: its middle 12.5 cm off (tick 235), socket (0.0, 0.0, 0.03) (known: 12.5, before 12.5)
    - [FAIL] GB2 :: spear_heater, sit, shield_back heater_shield: its middle 12.6 cm off (tick 5), socket (0.0, 0.08, 0.01) (known: 12.6, before 0.0)
    - [FAIL] GB2 :: spear_heater, swim, shield_back heater_shield: its middle 17.3 cm off (tick 35), socket (0.0, 0.0, -0.03) (known: 17.3, before 14.4)
    - [FAIL] NEW GB2 :: spear_heater, halt, shield_back heater_shield: its middle 16.2 cm off (tick 20), socket (0.0, 0.26, 0.04)
    - [FAIL] NEW GB2 :: spear_heater, trot, shield_back heater_shield: its middle 14.0 cm off (tick 35), socket (0.0, 0.19, 0.04)
    - [FAIL] NEW GB2 :: spear_heater, gallop, shield_back heater_shield: its middle 16.6 cm off (tick 40), socket (0.0, 0.14, 0.01)
    - [FAIL] NEW GB2 :: bow_short, halt, stow_back recurve_bow: its middle 13.9 cm off (tick 15), socket (0.0, 0.25, 0.04)
    - [FAIL] GB2 :: bow_and_kite, stand, shield_back kite_shield: its middle 13.1 cm off (tick 145), socket (0.0, 0.0, -0.01) (known: 13.1, before 15.9)
    - [FAIL] GB2 :: bow_and_kite, walk, shield_back kite_shield: its middle 14.8 cm off (tick 110), socket (0.0, 0.0, 0.0) (known: 14.8, before 16.3)
    - [FAIL] GB2 :: bow_and_kite, run, shield_back kite_shield: its middle 18.9 cm off (tick 0), socket (0.0, 0.0, -0.01) (known: 18.9, before 21.0)
    - [FAIL] GB4 :: bow_and_kite, run, shield_back kite_shield: its middle 22.1 cm from his back (known: 22.1, before 24.4)
    - [FAIL] GB2 :: bow_and_kite, sprint, shield_back kite_shield: its middle 12.2 cm off (tick 55), socket (0.0, 0.0, 0.0) (known: 12.2, before 15.2)
    - [FAIL] GB2 :: bow_and_kite, back, shield_back kite_shield: its middle 15.1 cm off (tick 0), socket (0.0, 0.0, -0.01) (known: 15.1, before 16.7)
    - [FAIL] GB2 :: bow_and_kite, crouch, shield_back kite_shield: its middle 12.8 cm off (tick 90), socket (0.0, 0.04, 0.0) (known: 12.8, before 14.7)
    - [FAIL] GB2 :: bow_and_kite, sneak, shield_back kite_shield: its middle 12.9 cm off (tick 130), socket (0.0, 0.06, 0.0) (known: 12.9, before 14.6)
    - [FAIL] GB2 :: bow_and_kite, sit, shield_back kite_shield: its middle 15.0 cm off (tick 35), socket (0.4, 0.15, 0.04) (known: 15.0, before 25.2)
    - [FAIL] GB2 :: bow_and_kite, fall, shield_back kite_shield: its middle 12.0 cm off (tick 5), socket (0.0, 0.0, 0.0) (known: 12.0, before 14.6)
    - [FAIL] GB2 :: bow_and_kite, swim, shield_back kite_shield: its middle 15.0 cm off (tick 30), socket (0.0, 0.0, 0.0) (known: 15.0, before 16.2)
    - [FAIL] NEW GB2 :: bow_and_kite, halt, shield_back kite_shield: its middle 26.8 cm off (tick 20), socket (0.13, 0.16, 0.04)
    - [FAIL] NEW GB4 :: bow_and_kite, halt, shield_back kite_shield: its middle 31.3 cm from his back
    - [FAIL] NEW GB2 :: bow_and_kite, trot, shield_back kite_shield: its middle 23.6 cm off (tick 50), socket (0.0, 0.25, 0.02)
    - [FAIL] NEW GB4 :: bow_and_kite, trot, shield_back kite_shield: its middle 26.9 cm from his back
    - [FAIL] NEW GB2 :: bow_and_kite, gallop, shield_back kite_shield: its middle 14.9 cm off (tick 60), socket (0.0, 0.22, 0.0)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_cloak_rider | 96d9333e7 | pass | 40 | 3.6 | 0 |
| test_every_script_loads | 96d9333e7 | pass | 119 | 3.7 | 0 |
