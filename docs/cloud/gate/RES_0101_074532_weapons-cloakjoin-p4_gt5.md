# Result 0101_074532_weapons-cloakjoin-p4_gt5 (FINAL, 07:54 UTC, by GT5; 4 of 4)
- taken by GT5, 2027-01-01 07:47 UTC
- branch: claude/prod-weapons-cloakjoin @ fcc1e6a2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_arms_worn | PASS | 57 | 3.5 | 0 | 0 |
| test_board_air | **red** (exit 4) | 115 | 3.4 | 0 | 0 |
| probe_board_air | **red** (exit 4) | 117 | 3.4 | 0 | 0 |
| test_cloak_under_board | **red** (exit 1) | 318 | 3.6 | 0 | 0 |



### test_board_air: failing lines
```
  [FAIL] BA2 :: kite_shield +cloak, halt: 4.1 cm of it in what is beneath
  [FAIL] BA1 :: kite_shield +bow +cloak, stand: air under it 13.5 cm at the top, 4.9 in the middle, 14.3 at the foot; with no bow 7.3, 4.2, 15.0
  [FAIL] BA2 :: heater_shield +cloak, walk: 4.9 cm of it in what is beneath
  [FAIL] BA2 :: heater_shield +cloak, walk: 4.9 cm of it in what is beneath
```

### probe_board_air: 185 lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] BA2 :: kite_shield, stand: 1.2 cm of it in what is beneath
  [PASS] BA3 :: kite_shield, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 1.2; the sword in the board 0.0
  [OPEN] BA2 :: kite_shield, walk: 9.1 cm of it in what is beneath (known, 9.1)
  [PASS] BA3 :: kite_shield, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 9.1; the sword in the board 0.0
  [PASS] BA2 :: kite_shield, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: kite_shield, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: kite_shield, gallop: 0.0 cm of it in what is beneath
  [PASS] BA3 :: kite_shield, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: kite_shield +cloak, stand: 3.9 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 7.3, middle 4.2, foot 15.0 cm; its middle 8.8 from his back; in what is beneath 3.9; the sword in the board 0.0
  [OPEN] BA2 :: kite_shield +cloak, walk: 5.6 cm of it in what is beneath (known, 11.5)
  [PASS] BA3 :: kite_shield +cloak, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 7.7, middle 2.6, foot 16.7 cm; its middle 8.4 from his back; in what is beneath 5.6; the sword in the board 0.0
  [FAIL] BA2 :: kite_shield +cloak, halt: 4.1 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +cloak, halt, shield_back :: top 10.0, middle 2.1, foot 14.8 cm; its middle 7.6 from his back; in what is beneath 4.1; the sword in the board 0.0
  [OPEN] BA2 :: kite_shield +cloak, gallop: 6.5 cm of it in what is beneath (known, 39.2)
  [PASS] BA3 :: kite_shield +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +cloak, gallop, shield_back :: top 10.0, middle 1.9, foot 20.9 cm; its middle 7.4 from his back; in what is beneath 6.5; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA1 :: kite_shield +bow, stand: air under it 7.6 cm at the top, 2.7 in the middle, 31.4 at the foot; with no bow 3.8, 4.7, 25.1
  [PASS] BA2 :: kite_shield +bow, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow, stand, shield_back :: top 7.6, middle 2.7, foot 31.4 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [OPEN] BA2 :: kite_shield +bow, walk: 6.7 cm of it in what is beneath (known, 6.7)
  [PASS] BA3 :: kite_shield +bow, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow, walk, shield_back :: top 7.7, middle 4.1, foot 41.1 cm; its middle 16.4 from his back; in what is beneath 6.7; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: kite_shield +bow, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow, halt, shield_back :: top 6.7, middle 2.4, foot 25.6 cm; its middle 12.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: kite_shield +bow, gallop: 0.0 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow, gallop, shield_back :: top 6.8, middle 2.4, foot 26.3 cm; its middle 12.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 3.9, foot 3.5 cm; its middle 3.8 from his back; in what is beneath 3.1; the sword in the board 0.0
  [FAIL] BA1 :: kite_shield +bow +cloak, stand: air under it 13.5 cm at the top, 4.9 in the middle, 14.3 at the foot; with no bow 7.3, 4.2, 15.0
  [PASS] BA2 :: kite_shield +bow +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 13.5, middle 4.9, foot 14.3 cm; its middle 15.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 8.2, middle 4.1, foot 7.7 cm; its middle 3.6 from his back; in what is beneath 9.2; the sword in the board 0.0
  [PASS] BA2 :: kite_shield +bow +cloak, walk: 0.2 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow +cloak, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 14.9, middle 5.3, foot 22.2 cm; its middle 14.7 from his back; in what is beneath 0.2; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 8.2, middle 2.2, foot 9.4 cm; its middle 3.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: kite_shield +bow +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 11.2, middle 2.6, foot 19.3 cm; its middle 13.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 7.7, foot 9.8 cm; its middle 4.1 from his back; in what is beneath 6.1; the sword in the board 0.0
  [PASS] BA2 :: kite_shield +bow +cloak, gallop: 0.0 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, shield_back :: top 19.4, middle 3.8, foot 29.8 cm; its middle 13.5 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield, stand: 1.8 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 1.8; the sword in the board 0.0
  [OPEN] BA2 :: heater_shield, walk: 5.5 cm of it in what is beneath (known, 5.5)
  [PASS] BA3 :: heater_shield, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 5.5; the sword in the board 0.0
  [PASS] BA2 :: heater_shield, halt: 0.3 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 0.3; the sword in the board 0.0
  [PASS] BA2 :: heater_shield, gallop: 1.2 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 15.9, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 1.2; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -0.8, middle 1.8, foot 16.6 cm; its middle 5.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA2 :: heater_shield +cloak, walk: 4.9 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top 6.4, middle 5.6, foot 18.0 cm; its middle 5.8 from his back; in what is beneath 4.9; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.1, middle 1.8, foot 16.6 cm; its middle 5.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [OPEN] BA2 :: heater_shield +cloak, gallop: 4.0 cm of it in what is beneath (known, 26.1)
  [PASS] BA3 :: heater_shield +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 1.7, foot 22.1 cm; its middle 5.4 from his back; in what is beneath 4.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA1 :: heater_shield +bow, stand: air under it 1.4 cm at the top, 3.6 in the middle, 31.7 at the foot; with no bow 6.5, 6.7, 28.1
  [PASS] BA2 :: heater_shield +bow, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [OPEN] BA2 :: heater_shield +bow, walk: 6.2 cm of it in what is beneath (known, 6.2)
  [PASS] BA3 :: heater_shield +bow, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 6.2; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 1.0, middle 3.2, foot 27.4 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow, gallop: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 1.0, middle 3.2, foot 28.0 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.1, foot 1.8 cm; its middle 3.8 from his back; in what is beneath 2.6; the sword in the board 0.0
  [PASS] BA1 :: heater_shield +bow +cloak, stand: air under it 0.3 cm at the top, 4.4 in the middle, 19.4 at the foot; with no bow -0.8, 1.8, 16.6
  [PASS] BA2 :: heater_shield +bow +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 0.3, middle 4.4, foot 19.4 cm; its middle 12.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 8.2, middle 4.4, foot 2.5 cm; its middle 3.6 from his back; in what is beneath 12.7; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow +cloak, walk: 0.6 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 2.1, middle 8.6, foot 47.5 cm; its middle 12.8 from his back; in what is beneath 0.6; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 8.2, middle 2.2, foot 4.1 cm; its middle 3.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 0.7, middle 3.8, foot 19.2 cm; its middle 11.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 7.7, foot 8.6 cm; its middle 4.1 from his back; in what is beneath 6.1; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow +cloak, gallop: 1.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, shield_back :: top 0.7, middle 5.3, foot 26.5 cm; its middle 11.7 from his back; in what is beneath 1.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield, stand: 1.8 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 1.8; the sword in the board 0.0
  [OPEN] BA2 :: heater_shield, walk: 5.5 cm of it in what is beneath (known, 5.5)
  [PASS] BA3 :: heater_shield, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 5.5; the sword in the board 0.0
  [PASS] BA2 :: heater_shield, halt: 0.3 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 0.3; the sword in the board 0.0
  [PASS] BA2 :: heater_shield, gallop: 1.2 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 15.9, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 1.2; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -0.8, middle 1.8, foot 16.6 cm; its middle 5.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA2 :: heater_shield +cloak, walk: 4.9 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top 6.4, middle 5.6, foot 18.0 cm; its middle 5.8 from his back; in what is beneath 4.9; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.1, middle 1.8, foot 16.6 cm; its middle 5.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [OPEN] BA2 :: heater_shield +cloak, gallop: 4.0 cm of it in what is beneath (known, 26.1)
  [PASS] BA3 :: heater_shield +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 1.7, foot 22.1 cm; its middle 5.4 from his back; in what is beneath 4.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA1 :: heater_shield +bow, stand: air under it 1.4 cm at the top, 3.6 in the middle, 31.7 at the foot; with no bow 6.5, 6.7, 28.1
  [PASS] BA2 :: heater_shield +bow, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [OPEN] BA2 :: heater_shield +bow, walk: 6.2 cm of it in what is beneath (known, 6.2)
  [PASS] BA3 :: heater_shield +bow, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 6.2; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 1.0, middle 3.2, foot 27.4 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow, gallop: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 1.0, middle 3.2, foot 28.0 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.1, foot 1.8 cm; its middle 3.3 from his back; in what is beneath 2.6; the sword in the board 0.0
  [PASS] BA1 :: heater_shield +bow +cloak, stand: air under it 0.3 cm at the top, 4.4 in the middle, 19.4 at the foot; with no bow -0.8, 1.8, 16.6
  [PASS] BA2 :: heater_shield +bow +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 0.3, middle 4.4, foot 19.4 cm; its middle 12.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 8.2, middle 4.4, foot 2.5 cm; its middle 3.5 from his back; in what is beneath 12.7; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow +cloak, walk: 0.6 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 2.1, middle 8.6, foot 47.5 cm; its middle 12.8 from his back; in what is beneath 0.6; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 8.2, middle 2.2, foot 4.1 cm; its middle 3.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 0.7, middle 3.8, foot 19.2 cm; its middle 11.9 from his back; in what is beneath 0.0; the sword in the board 0.0
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 7.7, foot 8.6 cm; its middle 4.1 from his back; in what is beneath 6.1; the sword in the board 0.0
  [PASS] BA2 :: heater_shield +bow +cloak, gallop: 1.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, shield_back :: top 0.7, middle 5.3, foot 26.5 cm; its middle 11.7 from his back; in what is beneath 1.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow, stand, shield_back :: top 5.4, middle 7.0, foot 48.6 cm; its middle 17.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, arms_back :: top 13.3, middle 2.2, foot 11.4 cm; its middle 3.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, shield_back :: top 10.7, middle 12.2, foot 43.9 cm; its middle 20.1 from his back; in what is beneath 0.0; the sword in the board 0.0
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] AIR way 1, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 1.8; the sword in the board 2.4
  [PASS] BA4 :: planted, the string off his back: it leans out on 2 of 2 men
  [PASS] BA4 :: planted, the scabbard at 45 degrees: seen in the board on 1 men
BOARD AIR: 94 checks, 4 failed, 10 open and known
```

### probe_board_air: failing lines
```
  [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 1.2; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 9.1; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 7.3, middle 4.2, foot 15.0 cm; its middle 8.8 from his back; in what is beneath 3.9; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 7.7, middle 2.6, foot 16.7 cm; its middle 8.4 from his back; in what is beneath 5.6; the sword in the board 0.0
  [FAIL] BA2 :: kite_shield +cloak, halt: 4.1 cm of it in what is beneath
  [FAIL] AIR way 0, kite_shield +cloak, halt, shield_back :: top 10.0, middle 2.1, foot 14.8 cm; its middle 7.6 from his back; in what is beneath 4.1; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +cloak, gallop, shield_back :: top 10.0, middle 1.9, foot 20.9 cm; its middle 7.4 from his back; in what is beneath 6.5; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, stand, shield_back :: top 7.6, middle 2.7, foot 31.4 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, walk, shield_back :: top 7.7, middle 4.1, foot 41.1 cm; its middle 16.4 from his back; in what is beneath 6.7; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, halt, shield_back :: top 6.7, middle 2.4, foot 25.6 cm; its middle 12.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, gallop, shield_back :: top 6.8, middle 2.4, foot 26.3 cm; its middle 12.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 3.9, foot 3.5 cm; its middle 3.8 from his back; in what is beneath 3.1; the sword in the board 0.0
  [FAIL] BA1 :: kite_shield +bow +cloak, stand: air under it 13.5 cm at the top, 4.9 in the middle, 14.3 at the foot; with no bow 7.3, 4.2, 15.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 13.5, middle 4.9, foot 14.3 cm; its middle 15.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 8.2, middle 4.1, foot 7.7 cm; its middle 3.6 from his back; in what is beneath 9.2; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 14.9, middle 5.3, foot 22.2 cm; its middle 14.7 from his back; in what is beneath 0.2; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 8.2, middle 2.2, foot 9.4 cm; its middle 3.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 11.2, middle 2.6, foot 19.3 cm; its middle 13.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 7.7, foot 9.8 cm; its middle 4.1 from his back; in what is beneath 6.1; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, shield_back :: top 19.4, middle 3.8, foot 29.8 cm; its middle 13.5 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 1.8; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 5.5; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 0.3; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 15.9, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 1.2; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -0.8, middle 1.8, foot 16.6 cm; its middle 5.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA2 :: heater_shield +cloak, walk: 4.9 cm of it in what is beneath
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top 6.4, middle 5.6, foot 18.0 cm; its middle 5.8 from his back; in what is beneath 4.9; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.1, middle 1.8, foot 16.6 cm; its middle 5.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 1.7, foot 22.1 cm; its middle 5.4 from his back; in what is beneath 4.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 6.2; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
```

### test_cloak_under_board: failing lines
```
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.9 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 14.6 cm through the cloth below it; the board gave 0.00 to 0.02 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm
  [FAIL] CB1 kite, mail, roll_ahead: at most 145 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.7 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 161 cells, 12.8 cm, calf -8.1 cm
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 15.7 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 15.7 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.1 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [FAIL] CB2 round, short woman, back: a calf 7.5 cm through the cloth, as it was 2.4
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 10.0 cm
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```

## Notes
- test_board_air, 90 of 94 (10 more open and known): all four reds are boards **with the cloak under them**: kite and bow standing (air 13.5 cm at the top, 7.3 without the bow), kite halting (4.1 cm in what is beneath), heater walking (4.9 cm, twice). Every board without a cloak is green, and the suite was green on 10182a88 (GT, 62 s), before this join of scabbard and cloak. test_arms_worn is green.
- test_cloak_under_board, 51 of 64; 13 red: 3 heater, 3 kite, 3 round in CB1; 1 kite, 3 round in CB2. On MOTION's own 5aae8f20a it was 45 of 64 with 19 red (GT7), so the join is better but not green. Every failing row:
```
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.9 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 14.6 cm through the cloth below it; the board gave 0.00 to 0.02 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm
  [FAIL] CB1 kite, mail, roll_ahead: at most 145 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.7 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 161 cells, 12.8 cm, calf -8.1 cm
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 15.7 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 15.7 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.1 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [FAIL] CB2 round, short woman, back: a calf 7.5 cm through the cloth, as it was 2.4
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 10.0 cm
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```
