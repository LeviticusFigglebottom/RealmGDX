# RES 0101_061751_weapons-flatbow2-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:47 UTC. claude/prod-weapons-flatbow2 aab485afa. **Taken by GT7, 06:20 UTC: probe_board_air.** The seven tests are GT3's (named in the same minute); not run here.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Lines asked for

`probe_board_air`, every line:
```
  [PASS] BA2 :: kite_shield, stand: 1.2 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield, stand: the sword at his hip is 1.8 cm in the board
  [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 1.2; the sword in the board 1.8
  [FAIL] BA2 :: kite_shield, walk: 9.1 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield, walk: the sword at his hip is 5.5 cm in the board
  [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 9.1; the sword in the board 5.5
  [PASS] BA2 :: kite_shield, halt: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield, halt: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 2.3
  [PASS] BA2 :: kite_shield, gallop: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield, gallop: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 2.3
  [PASS] BA2 :: kite_shield +cloak, stand: 3.4 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +cloak, stand: the sword at his hip is 2.2 cm in the board
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 4.9 cm; its middle 7.5 from his back; in what is beneath 3.4; the sword in the board 2.2
  [FAIL] BA2 :: kite_shield +cloak, walk: 11.6 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +cloak, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 10.0, middle 1.5, foot 1.3 cm; its middle 7.4 from his back; in what is beneath 11.6; the sword in the board 2.3
  [PASS] BA2 :: kite_shield +cloak, halt: 3.5 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +cloak, halt, shield_back :: top 10.0, middle 2.0, foot 5.2 cm; its middle 7.5 from his back; in what is beneath 3.5; the sword in the board 0.0
  [FAIL] BA2 :: kite_shield +cloak, gallop: 39.1 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +cloak, gallop, shield_back :: top 10.0, middle 2.0, foot 14.7 cm; its middle 7.5 from his back; in what is beneath 39.1; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA1 :: kite_shield +bow, stand: air under it 7.6 cm at the top, 2.7 in the middle, 31.4 at the foot; with no bow 3.8, 4.7, 25.1
  [PASS] BA2 :: kite_shield +bow, stand: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow, stand: the sword at his hip is 2.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow, stand, shield_back :: top 7.6, middle 2.7, foot 31.4 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 2.0
  [FAIL] AIR way 0, kite_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA2 :: kite_shield +bow, walk: 6.7 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, kite_shield +bow, walk, shield_back :: top 7.7, middle 4.1, foot 41.1 cm; its middle 16.4 from his back; in what is beneath 6.7; the sword in the board 2.3
  [FAIL] AIR way 0, kite_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: kite_shield +bow, halt: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow, halt: the sword at his hip is 2.2 cm in the board
  [FAIL] AIR way 0, kite_shield +bow, halt, shield_back :: top 6.7, middle 2.4, foot 25.6 cm; its middle 12.8 from his back; in what is beneath 0.0; the sword in the board 2.2
  [FAIL] AIR way 0, kite_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: kite_shield +bow, gallop: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow, gallop: the sword at his hip is 2.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow, gallop, shield_back :: top 6.8, middle 2.4, foot 26.3 cm; its middle 12.9 from his back; in what is beneath 0.0; the sword in the board 2.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.0, foot 3.7 cm; its middle 3.2 from his back; in what is beneath 3.3; the sword in the board 0.0
  [PASS] BA1 :: kite_shield +bow +cloak, stand: air under it 11.2 cm at the top, 2.6 in the middle, 11.4 at the foot; with no bow 10.0, 2.0, 4.9
  [PASS] BA2 :: kite_shield +bow +cloak, stand: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow +cloak, stand: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 11.2, middle 2.6, foot 11.4 cm; its middle 13.6 from his back; in what is beneath 0.0; the sword in the board 2.3
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot -0.4 cm; its middle 3.2 from his back; in what is beneath 13.2; the sword in the board 0.0
  [FAIL] BA2 :: kite_shield +bow +cloak, walk: 7.6 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow +cloak, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 11.2, middle 2.6, foot 3.9 cm; its middle 13.5 from his back; in what is beneath 7.6; the sword in the board 2.3
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.2, foot 3.9 cm; its middle 3.2 from his back; in what is beneath 3.5; the sword in the board 0.0
  [PASS] BA2 :: kite_shield +bow +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 11.2, middle 2.6, foot 15.5 cm; its middle 13.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 2.0, foot 9.4 cm; its middle 3.6 from his back; in what is beneath 40.9; the sword in the board 0.0
  [FAIL] BA2 :: kite_shield +bow +cloak, gallop: 34.8 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, shield_back :: top 11.2, middle 2.6, foot 21.5 cm; its middle 13.6 from his back; in what is beneath 34.8; the sword in the board 0.0
  [PASS] BA2 :: heater_shield, stand: 1.8 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield, stand: the sword at his hip is 2.4 cm in the board
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 1.8; the sword in the board 2.4
  [FAIL] BA2 :: heater_shield, walk: 5.5 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 5.5; the sword in the board 2.3
  [PASS] BA2 :: heater_shield, halt: 0.3 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 0.3; the sword in the board 0.0
  [PASS] BA2 :: heater_shield, gallop: 1.2 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 15.9, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 1.2; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 3.0, foot 11.8 cm; its middle 5.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +cloak, walk: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 3.9 cm; its middle 5.5 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.1, foot 12.4 cm; its middle 5.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA2 :: heater_shield +cloak, gallop: 26.1 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 2.7, foot 20.9 cm; its middle 5.6 from his back; in what is beneath 26.1; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA1 :: heater_shield +bow, stand: air under it 1.4 cm at the top, 3.6 in the middle, 31.7 at the foot; with no bow 6.5, 6.7, 28.1
  [PASS] BA2 :: heater_shield +bow, stand: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow, stand: the sword at his hip is 2.4 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 2.4
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA2 :: heater_shield +bow, walk: 6.2 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow, walk: the sword at his hip is 2.4 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 6.2; the sword in the board 2.4
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 1.0, middle 3.2, foot 27.4 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow, gallop: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 1.0, middle 3.2, foot 28.0 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.0, foot 3.8 cm; its middle 3.2 from his back; in what is beneath 3.1; the sword in the board 0.0
  [PASS] BA1 :: heater_shield +bow +cloak, stand: air under it 0.7 cm at the top, 3.8 in the middle, 13.9 at the foot; with no bow -1.2, 3.0, 11.8
  [PASS] BA2 :: heater_shield +bow +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 0.7, middle 3.8, foot 13.9 cm; its middle 11.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot -0.2 cm; its middle 3.2 from his back; in what is beneath 13.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow +cloak, walk: 3.3 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow +cloak, walk: the sword at his hip is 1.6 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 0.7, middle 3.3, foot 5.1 cm; its middle 11.6 from his back; in what is beneath 3.3; the sword in the board 1.6
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.2, foot 4.1 cm; its middle 3.2 from his back; in what is beneath 3.3; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 0.7, middle 3.8, foot 14.4 cm; its middle 11.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 2.0, foot 9.4 cm; its middle 3.6 from his back; in what is beneath 40.9; the sword in the board 0.0
  [FAIL] BA2 :: heater_shield +bow +cloak, gallop: 32.8 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, shield_back :: top 0.7, middle 3.8, foot 18.2 cm; its middle 11.7 from his back; in what is beneath 32.8; the sword in the board 0.0
  [PASS] BA2 :: heater_shield, stand: 1.8 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield, stand: the sword at his hip is 2.4 cm in the board
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 1.8; the sword in the board 2.4
  [FAIL] BA2 :: heater_shield, walk: 5.5 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 5.5; the sword in the board 2.3
  [PASS] BA2 :: heater_shield, halt: 0.3 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 0.3; the sword in the board 0.0
  [PASS] BA2 :: heater_shield, gallop: 1.2 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 15.9, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 1.2; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 2.9, foot 11.7 cm; its middle 5.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +cloak, walk: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 3.9 cm; its middle 5.5 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.1, foot 12.4 cm; its middle 5.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA2 :: heater_shield +cloak, gallop: 26.1 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 2.7, foot 20.9 cm; its middle 5.6 from his back; in what is beneath 26.1; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA1 :: heater_shield +bow, stand: air under it 1.4 cm at the top, 3.6 in the middle, 31.7 at the foot; with no bow 6.5, 6.7, 28.1
  [PASS] BA2 :: heater_shield +bow, stand: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow, stand: the sword at his hip is 2.4 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 2.4
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA2 :: heater_shield +bow, walk: 6.2 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow, walk: the sword at his hip is 2.4 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 6.2; the sword in the board 2.4
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 1.0, middle 3.2, foot 27.4 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow, gallop: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 1.0, middle 3.2, foot 28.0 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.0, foot 3.7 cm; its middle 3.2 from his back; in what is beneath 3.2; the sword in the board 0.0
  [PASS] BA1 :: heater_shield +bow +cloak, stand: air under it 0.7 cm at the top, 3.8 in the middle, 13.6 at the foot; with no bow -1.2, 2.9, 11.7
  [PASS] BA2 :: heater_shield +bow +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 0.7, middle 3.8, foot 13.6 cm; its middle 11.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot 7.2 cm; its middle 3.2 from his back; in what is beneath 13.1; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow +cloak, walk: 3.5 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow +cloak, walk: the sword at his hip is 1.6 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 0.7, middle 3.0, foot 4.9 cm; its middle 11.6 from his back; in what is beneath 3.5; the sword in the board 1.6
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 8.2, middle 2.0, foot 3.9 cm; its middle 3.2 from his back; in what is beneath 3.5; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 0.7, middle 3.8, foot 14.3 cm; its middle 11.7 from his back; in what is beneath 0.0; the sword in the board 0.0
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 3.0, foot 9.4 cm; its middle 3.6 from his back; in what is beneath 40.9; the sword in the board 0.0
  [FAIL] BA2 :: heater_shield +bow +cloak, gallop: 32.9 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, shield_back :: top 0.7, middle 3.8, foot 18.2 cm; its middle 11.7 from his back; in what is beneath 32.9; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow, stand, shield_back :: top 5.4, middle 7.0, foot 48.6 cm; its middle 17.4 from his back; in what is beneath 0.0; the sword in the board 0.0
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, arms_back :: top 13.3, middle 4.0, foot 10.4 cm; its middle 3.5 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, shield_back :: top 13.4, middle 7.2, foot 35.7 cm; its middle 18.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA4 :: planted, the string off his back: it leans out on 2 of 2 men
BOARD AIR: 103 checks, 36 failed
```

## Red
- `probe_board_air` rc 36, 58 s, 0 SCRIPT ERROR, peak 3482 MB, 1 beside at start
    - [FAIL] BA3 :: kite_shield, stand: the sword at his hip is 1.8 cm in the board
    - [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 1.2; the sword in the board 1.8
    - [FAIL] BA2 :: kite_shield, walk: 9.1 cm of it in what is beneath
    - [FAIL] BA3 :: kite_shield, walk: the sword at his hip is 5.5 cm in the board
    - [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 9.1; the sword in the board 5.5
    - [FAIL] BA3 :: kite_shield, halt: the sword at his hip is 2.3 cm in the board
    - [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 2.3
    - [FAIL] BA3 :: kite_shield, gallop: the sword at his hip is 2.3 cm in the board
    - [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 2.3
    - [FAIL] BA3 :: kite_shield +cloak, stand: the sword at his hip is 2.2 cm in the board
    - [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 4.9 cm; its middle 7.5 from his back; in what is beneath 3.4; the sword in the board 2.2
    - [FAIL] BA2 :: kite_shield +cloak, walk: 11.6 cm of it in what is beneath
    - [FAIL] BA3 :: kite_shield +cloak, walk: the sword at his hip is 2.3 cm in the board
    - [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 10.0, middle 1.5, foot 1.3 cm; its middle 7.4 from his back; in what is beneath 11.6; the sword in the board 2.3
    - [FAIL] AIR way 0, kite_shield +cloak, halt, shield_back :: top 10.0, middle 2.0, foot 5.2 cm; its middle 7.5 from his back; in what is beneath 3.5; the sword in the board 0.0
    - [FAIL] BA2 :: kite_shield +cloak, gallop: 39.1 cm of it in what is beneath
    - [FAIL] AIR way 0, kite_shield +cloak, gallop, shield_back :: top 10.0, middle 2.0, foot 14.7 cm; its middle 7.5 from his back; in what is beneath 39.1; the sword in the board 0.0
    - [FAIL] AIR way 0, kite_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
    - [FAIL] BA3 :: kite_shield +bow, stand: the sword at his hip is 2.0 cm in the board
    - [FAIL] AIR way 0, kite_shield +bow, stand, shield_back :: top 7.6, middle 2.7, foot 31.4 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 2.0
    - [FAIL] AIR way 0, kite_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
    - [FAIL] BA2 :: kite_shield +bow, walk: 6.7 cm of it in what is beneath
    - [FAIL] BA3 :: kite_shield +bow, walk: the sword at his hip is 2.3 cm in the board
    - [FAIL] AIR way 0, kite_shield +bow, walk, shield_back :: top 7.7, middle 4.1, foot 41.1 cm; its middle 16.4 from his back; in what is beneath 6.7; the sword in the board 2.3
    - [FAIL] AIR way 0, kite_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
    - [FAIL] BA3 :: kite_shield +bow, halt: the sword at his hip is 2.2 cm in the board
    - [FAIL] AIR way 0, kite_shield +bow, halt, shield_back :: top 6.7, middle 2.4, foot 25.6 cm; its middle 12.8 from his back; in what is beneath 0.0; the sword in the board 2.2
    - [FAIL] AIR way 0, kite_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
    - [FAIL] BA3 :: kite_shield +bow, gallop: the sword at his hip is 2.0 cm in the board
    - [FAIL] AIR way 0, kite_shield +bow, gallop, shield_back :: top 6.8, middle 2.4, foot 26.3 cm; its middle 12.9 from his back; in what is beneath 0.0; the sword in the board 2.0
    - [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.0, foot 3.7 cm; its middle 3.2 from his back; in what is beneath 3.3; the sword in the board 0.0
    - [FAIL] BA3 :: kite_shield +bow +cloak, stand: the sword at his hip is 2.3 cm in the board
    - [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 11.2, middle 2.6, foot 11.4 cm; its middle 13.6 from his back; in what is beneath 0.0; the sword in the board 2.3
    - [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot -0.4 cm; its middle 3.2 from his back; in what is beneath 13.2; the sword in the board 0.0
    - [FAIL] BA2 :: kite_shield +bow +cloak, walk: 7.6 cm of it in what is beneath
    - [FAIL] BA3 :: kite_shield +bow +cloak, walk: the sword at his hip is 2.3 cm in the board
    - [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 11.2, middle 2.6, foot 3.9 cm; its middle 13.5 from his back; in what is beneath 7.6; the sword in the board 2.3
    - [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.2, foot 3.9 cm; its middle 3.2 from his back; in what is beneath 3.5; the sword in the board 0.0
    - [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 11.2, middle 2.6, foot 15.5 cm; its middle 13.6 from his back; in what is beneath 0.0; the sword in the board 0.0
    - [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 2.0, foot 9.4 cm; its middle 3.6 from his back; in what is beneath 40.9; the sword in the board 0.0

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
