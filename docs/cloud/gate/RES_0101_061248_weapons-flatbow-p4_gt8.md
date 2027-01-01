# Result 0101_061248_weapons-flatbow-p4_gt8 (FINAL, 06:26 UTC, by GT8)
- branch: claude/prod-weapons-flatbow@08fcbad2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| probe_board_air | **FAIL** | 1 | 0 | 1 | 0 |
| probe_board_air_with_DEEP_0.04 | **FAIL** | 80 | 81 | 0 | 0 |
| test_arms_worn | PASS | 0 | 43 | 0 | 0 |
| test_at_ease | PASS | 0 | 206 | 0 | 0 |
| test_board_air | **FAIL** | 1 | 1 | 1 | 0 |
| test_board_air_with_DEEP_0.04 | **FAIL** | 80 | 81 | 0 | 0 |
| test_bow_on_his_back | **FAIL** | 2 | 205 | 0 | 1 |
| test_every_script_loads | PASS | 0 | 148 | 0 | 0 |

**probe_board_air** (rc=1, 0 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Could not resolve class "res://rig/tests/test_board_air.gd".
          at: GDScript::reload (res://rig/tests/probe_board_air.gd:1)
ERROR: Failed to load script "res://rig/tests/probe_board_air.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**probe_board_air_with_DEEP_0.04** (rc=80, 81 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [FAIL] BA1 :: kite_shield, stand: air under it 3.8 cm at the top, 4.7 in the middle, 25.1 at the foot
  [PASS] BA2 :: kite_shield, stand: 1.2 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield, stand: the sword at his hip is 1.8 cm in the board
  [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 1.2; the sword in the board 1.8
  [FAIL] BA1 :: kite_shield, walk: air under it 5.5 cm at the top, 7.4 in the middle, 31.5 at the foot
  [FAIL] BA2 :: kite_shield, walk: 9.1 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield, walk: the sword at his hip is 5.5 cm in the board
  [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 9.1; the sword in the board 5.5
  [FAIL] BA1 :: kite_shield, halt: air under it 3.4 cm at the top, 7.8 in the middle, 19.8 at the foot
  [PASS] BA2 :: kite_shield, halt: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield, halt: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 2.3
  [FAIL] BA1 :: kite_shield, gallop: air under it 3.4 cm at the top, 12.8 in the middle, 19.9 at the foot
  [PASS] BA2 :: kite_shield, gallop: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield, gallop: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 2.3
  [FAIL] BA1 :: kite_shield +cloak, stand: air under it 10.0 cm at the top, 2.0 in the middle, 5.0 at the foot
  [PASS] BA2 :: kite_shield +cloak, stand: 3.4 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +cloak, stand: the sword at his hip is 2.2 cm in the board
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 5.0 cm; its middle 7.5 from his back; in what is beneath 3.4; the sword in the board 2.2
  [FAIL] BA1 :: kite_shield +cloak, walk: air under it 10.0 cm at the top, 1.5 in the middle, 1.4 at the foot
  [FAIL] BA2 :: kite_shield +cloak, walk: 11.5 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +cloak, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 10.0, middle 1.5, foot 1.4 cm; its middle 7.4 from his back; in what is beneath 11.5; the sword in the board 2.3
  [FAIL] BA1 :: kite_shield +cloak, halt: air under it 10.0 cm at the top, 2.0 in the middle, 5.3 at the foot
  [PASS] BA2 :: kite_shield +cloak, halt: 3.5 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +cloak, halt, shield_back :: top 10.0, middle 2.0, foot 5.3 cm; its middle 7.5 from his back; in what is beneath 3.5; the sword in the board 0.0
  [FAIL] BA1 :: kite_shield +cloak, gallop: air under it 10.0 cm at the top, 2.0 in the middle, 14.7 at the foot
  [FAIL] BA2 :: kite_shield +cloak, gallop: 39.2 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +cloak, gallop, shield_back :: top 10.0, middle 2.0, foot 14.7 cm; its middle 7.5 from his back; in what is beneath 39.2; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: kite_shield +bow, stand: air under it 7.6 cm at the top, 2.7 in the middle, 31.4 at the foot
  [PASS] BA2 :: kite_shield +bow, stand: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow, stand: the sword at his hip is 2.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow, stand, shield_back :: top 7.6, middle 2.7, foot 31.4 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 2.0
  [FAIL] AIR way 0, kite_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: kite_shield +bow, walk: air under it 7.7 cm at the top, 4.1 in the middle, 41.1 at the foot
  [FAIL] BA2 :: kite_shield +bow, walk: 6.7 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, kite_shield +bow, walk, shield_back :: top 7.7, middle 4.1, foot 41.1 cm; its middle 16.4 from his back; in what is beneath 6.7; the sword in the board 2.3
  [FAIL] AIR way 0, kite_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: kite_shield +bow, halt: air under it 6.7 cm at the top, 2.4 in the middle, 25.6 at the foot
  [PASS] BA2 :: kite_shield +bow, halt: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow, halt: the sword at his hip is 2.2 cm in the board
  [FAIL] AIR way 0, kite_shield +bow, halt, shield_back :: top 6.7, middle 2.4, foot 25.6 cm; its middle 12.8 from his back; in what is beneath 0.0; the sword in the board 2.2
  [FAIL] AIR way 0, kite_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: kite_shield +bow, gallop: air under it 6.8 cm at the top, 2.4 in the middle, 26.3 at the foot
  [PASS] BA2 :: kite_shield +bow, gallop: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow, gallop: the sword at his hip is 2.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow, gallop, shield_back :: top 6.8, middle 2.4, foot 26.3 cm; its middle 12.9 from his back; in what is beneath 0.0; the sword in the board 2.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.0, foot 3.8 cm; its middle 3.2 from his back; in what is beneath 3.0; the sword in the board 0.0
  [FAIL] BA1 :: kite_shield +bow +cloak, stand: air under it 11.2 cm at the top, 2.6 in the middle, 11.7 at the foot
  [PASS] BA2 :: kite_shield +bow +cloak, stand: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow +cloak, stand: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 11.2, middle 2.6, foot 11.7 cm; its middle 13.6 from his back; in what is beneath 0.0; the sword in the board 2.3
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot 7.2 cm; its middle 3.2 from his back; in what is beneath 13.0; the sword in the board 0.0
  [FAIL] BA1 :: kite_shield +bow +cloak, walk: air under it 11.2 cm at the top, 2.6 in the middle, 4.1 at the foot
  [FAIL] BA2 :: kite_shield +bow +cloak, walk: 7.4 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow +cloak, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 11.2, middle 2.6, foot 4.1 cm; its middle 13.5 from his back; in what is beneath 7.4; the sword in the board 2.3
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.2, foot 4.1 cm; its middle 3.2 from his back; in what is beneath 3.4; the sword in the board 0.0
  [FAIL] BA1 :: kite_shield +bow +cloak, halt: air under it 11.2 cm at the top, 2.6 in the middle, 15.6 at the foot
  [PASS] BA2 :: kite_shield +bow +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 11.2, middle 2.6, foot 15.6 cm; its middle 13.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 2.0, foot 9.4 cm; its middle 3.6 from his back; in what is beneath 40.9; the sword in the board 0.0
  [FAIL] BA1 :: kite_shield +bow +cloak, gallop: air under it 11.2 cm at the top, 2.6 in the middle, 21.5 at the foot
  [FAIL] BA2 :: kite_shield +bow +cloak, gallop: 34.8 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, shield_back :: top 11.2, middle 2.6, foot 21.5 cm; its middle 13.6 from his back; in what is beneath 34.8; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield, stand: air under it 6.5 cm at the top, 6.7 in the middle, 28.1 at the foot
  [PASS] BA2 :: heater_shield, stand: 1.8 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield, stand: the sword at his hip is 2.4 cm in the board
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 1.8; the sword in the board 2.4
  [FAIL] BA1 :: heater_shield, walk: air under it 6.5 cm at the top, 7.7 in the middle, 28.4 at the foot
  [FAIL] BA2 :: heater_shield, walk: 5.5 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 5.5; the sword in the board 2.3
  [FAIL] BA1 :: heater_shield, halt: air under it 6.4 cm at the top, 10.3 in the middle, 26.9 at the foot
  [PASS] BA2 :: heater_shield, halt: 0.3 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 0.3; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield, gallop: air under it 6.4 cm at the top, 15.9 in the middle, 27.7 at the foot
  [PASS] BA2 :: heater_shield, gallop: 1.2 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 15.9, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 1.2; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +cloak, stand: air under it -1.2 cm at the top, 3.0 in the middle, 12.3 at the foot
  [PASS] BA2 :: heater_shield +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 3.0, foot 12.3 cm; its middle 5.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA1 :: heater_shield +cloak, walk: air under it -1.2 cm at the top, -0.2 in the middle, 4.1 at the foot
  [PASS] BA2 :: heater_shield +cloak, walk: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 4.1 cm; its middle 5.5 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +cloak, halt: air under it -1.2 cm at the top, 3.1 in the middle, 12.5 at the foot
  [PASS] BA2 :: heater_shield +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.1, foot 12.5 cm; its middle 5.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +cloak, gallop: air under it -1.2 cm at the top, 2.7 in the middle, 20.9 at the foot
  [FAIL] BA2 :: heater_shield +cloak, gallop: 26.1 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 2.7, foot 20.9 cm; its middle 5.6 from his back; in what is beneath 26.1; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow, stand: air under it 1.4 cm at the top, 3.6 in the middle, 31.7 at the foot
  [PASS] BA2 :: heater_shield +bow, stand: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow, stand: the sword at his hip is 2.4 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 2.4
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow, walk: air under it 4.8 cm at the top, 4.8 in the middle, 42.3 at the foot
  [FAIL] BA2 :: heater_shield +bow, walk: 6.2 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow, walk: the sword at his hip is 2.4 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 6.2; the sword in the board 2.4
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow, halt: air under it 1.0 cm at the top, 3.2 in the middle, 27.4 at the foot
  [PASS] BA2 :: heater_shield +bow, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 1.0, middle 3.2, foot 27.4 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow, gallop: air under it 1.0 cm at the top, 3.2 in the middle, 28.0 at the foot
  [PASS] BA2 :: heater_shield +bow, gallop: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 1.0, middle 3.2, foot 28.0 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.0, foot 3.8 cm; its middle 3.2 from his back; in what is beneath 3.1; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 0.7 cm at the top, 3.8 in the middle, 13.8 at the foot
  [PASS] BA2 :: heater_shield +bow +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 0.7, middle 3.8, foot 13.8 cm; its middle 11.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot -0.3 cm; its middle 3.2 from his back; in what is beneath 13.0; the sword in the board 0.0
  [PASS] BA1 :: heater_shield +bow +cloak, walk: air under it 0.7 cm at the top, 3.1 in the middle, 5.0 at the foot
  [PASS] BA2 :: heater_shield +bow +cloak, walk: 3.4 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow +cloak, walk: the sword at his hip is 1.6 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 0.7, middle 3.1, foot 5.0 cm; its middle 11.6 from his back; in what is beneath 3.4; the sword in the board 1.6
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.2, foot 4.0 cm; its middle 3.2 from his back; in what is beneath 3.4; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow +cloak, halt: air under it 0.7 cm at the top, 3.8 in the middle, 14.3 at the foot
  [PASS] BA2 :: heater_shield +bow +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 0.7, middle 3.8, foot 14.3 cm; its middle 11.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 3.0, foot 9.4 cm; its middle 3.6 from his back; in what is beneath 40.9; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow +cloak, gallop: air under it 0.7 cm at the top, 3.8 in the middle, 18.2 at the foot
  [FAIL] BA2 :: heater_shield +bow +cloak, gallop: 32.9 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, shield_back :: top 0.7, middle 3.8, foot 18.2 cm; its middle 11.7 from his back; in what is beneath 32.9; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield, stand: air under it 6.5 cm at the top, 6.7 in the middle, 28.1 at the foot
  [PASS] BA2 :: heater_shield, stand: 1.8 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield, stand: the sword at his hip is 2.4 cm in the board
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 1.8; the sword in the board 2.4
  [FAIL] BA1 :: heater_shield, walk: air under it 6.5 cm at the top, 7.7 in the middle, 28.4 at the foot
  [FAIL] BA2 :: heater_shield, walk: 5.5 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 5.5; the sword in the board 2.3
  [FAIL] BA1 :: heater_shield, halt: air under it 6.4 cm at the top, 10.3 in the middle, 26.9 at the foot
  [PASS] BA2 :: heater_shield, halt: 0.3 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 0.3; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield, gallop: air under it 6.4 cm at the top, 15.9 in the middle, 27.7 at the foot
  [PASS] BA2 :: heater_shield, gallop: 1.2 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 15.9, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 1.2; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +cloak, stand: air under it -1.2 cm at the top, 3.0 in the middle, 12.3 at the foot
  [PASS] BA2 :: heater_shield +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -1.2, middle 3.0, foot 12.3 cm; its middle 5.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA1 :: heater_shield +cloak, walk: air under it -1.2 cm at the top, -0.2 in the middle, 4.1 at the foot
  [PASS] BA2 :: heater_shield +cloak, walk: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top -1.2, middle -0.2, foot 4.1 cm; its middle 5.5 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +cloak, halt: air under it -1.2 cm at the top, 3.1 in the middle, 12.4 at the foot
  [PASS] BA2 :: heater_shield +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.2, middle 3.1, foot 12.4 cm; its middle 5.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +cloak, gallop: air under it -1.2 cm at the top, 2.7 in the middle, 20.9 at the foot
  [FAIL] BA2 :: heater_shield +cloak, gallop: 26.1 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 2.7, foot 20.9 cm; its middle 5.6 from his back; in what is beneath 26.1; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow, stand: air under it 1.4 cm at the top, 3.6 in the middle, 31.7 at the foot
  [PASS] BA2 :: heater_shield +bow, stand: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow, stand: the sword at his hip is 2.4 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 2.4
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow, walk: air under it 4.8 cm at the top, 4.8 in the middle, 42.3 at the foot
  [FAIL] BA2 :: heater_shield +bow, walk: 6.2 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow, walk: the sword at his hip is 2.4 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 6.2; the sword in the board 2.4
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow, halt: air under it 1.0 cm at the top, 3.2 in the middle, 27.4 at the foot
  [PASS] BA2 :: heater_shield +bow, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 1.0, middle 3.2, foot 27.4 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow, gallop: air under it 1.0 cm at the top, 3.2 in the middle, 28.0 at the foot
  [PASS] BA2 :: heater_shield +bow, gallop: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 1.0, middle 3.2, foot 28.0 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.0, foot 3.8 cm; its middle 3.2 from his back; in what is beneath 3.1; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 0.7 cm at the top, 3.8 in the middle, 13.7 at the foot
  [PASS] BA2 :: heater_shield +bow +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, stand: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 0.7, middle 3.8, foot 13.7 cm; its middle 11.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 8.2, middle 3.2, foot 7.2 cm; its middle 3.2 from his back; in what is beneath 13.1; the sword in the board 0.0
  [PASS] BA1 :: heater_shield +bow +cloak, walk: air under it 0.7 cm at the top, 3.1 in the middle, 5.0 at the foot
  [PASS] BA2 :: heater_shield +bow +cloak, walk: 3.5 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow +cloak, walk: the sword at his hip is 1.6 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 0.7, middle 3.1, foot 5.0 cm; its middle 11.6 from his back; in what is beneath 3.5; the sword in the board 1.6
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 8.2, middle 3.7, foot 4.0 cm; its middle 3.2 from his back; in what is beneath 3.5; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow +cloak, halt: air under it 0.7 cm at the top, 3.8 in the middle, 14.3 at the foot
  [PASS] BA2 :: heater_shield +bow +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 0.7, middle 3.8, foot 14.3 cm; its middle 11.7 from his back; in what is beneath 0.0; the sword in the board 0.0
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 3.0, foot 9.4 cm; its middle 3.6 from his back; in what is beneath 40.9; the sword in the board 0.0
  [FAIL] BA1 :: heater_shield +bow +cloak, gallop: air under it 0.7 cm at the top, 3.8 in the middle, 18.2 at the foot
  [FAIL] BA2 :: heater_shield +bow +cloak, gallop: 32.9 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, shield_back :: top 0.7, middle 3.8, foot 18.2 cm; its middle 11.7 from his back; in what is beneath 32.9; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow, stand, shield_back :: top 5.4, middle 7.0, foot 48.6 cm; its middle 17.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow, walk, arms_back :: top 13.2, middle 9.6, foot 27.7 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow, walk, shield_back :: top 5.5, middle 8.0, foot 49.9 cm; its middle 18.2 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, arms_back :: top 13.3, middle 4.0, foot 12.0 cm; its middle 3.5 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, shield_back :: top 13.4, middle 7.2, foot 35.7 cm; its middle 18.1 from his back; in what is beneath 0.0; the sword in the board 0.0
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] AIR way 1, kite_shield +bow +cloak, walk, arms_back :: top 13.3, middle 3.3, foot 7.2 cm; its middle 3.5 from his back; in what is beneath 5.9; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, walk, shield_back :: top 13.4, middle 7.2, foot 33.4 cm; its middle 18.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [PASS] BA4 :: planted, the string off his back: it leans out in 4 doings
BOARD AIR: 145 checks, 80 failed
```

**test_arms_worn** (rc=0, 43 s)
```
```

**test_at_ease** (rc=0, 206 s)
```
```

**test_board_air** (rc=1, 1 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Identifier "DEEP" not declared in the current scope.
          at: GDScript::reload (res://rig/tests/test_board_air.gd:82)
ERROR: Failed to load script "res://rig/tests/test_board_air.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

**test_board_air_with_DEEP_0.04** (rc=80, 81 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [FAIL] BA1 :: kite_shield, stand: air under it 3.8 cm at the top, 4.7 in the middle, 25.1 at the foot
  [PASS] BA2 :: kite_shield, stand: 1.2 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield, stand: the sword at his hip is 1.8 cm in the board
  [FAIL] BA1 :: kite_shield, walk: air under it 5.5 cm at the top, 7.4 in the middle, 31.5 at the foot
  [FAIL] BA2 :: kite_shield, walk: 9.1 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield, walk: the sword at his hip is 5.5 cm in the board
  [FAIL] BA1 :: kite_shield, halt: air under it 3.4 cm at the top, 7.8 in the middle, 19.8 at the foot
  [PASS] BA2 :: kite_shield, halt: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield, halt: the sword at his hip is 2.3 cm in the board
  [FAIL] BA1 :: kite_shield, gallop: air under it 3.4 cm at the top, 12.8 in the middle, 19.9 at the foot
  [PASS] BA2 :: kite_shield, gallop: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield, gallop: the sword at his hip is 2.3 cm in the board
  [FAIL] BA1 :: kite_shield +cloak, stand: air under it 10.0 cm at the top, 2.0 in the middle, 5.0 at the foot
  [PASS] BA2 :: kite_shield +cloak, stand: 3.4 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +cloak, stand: the sword at his hip is 2.2 cm in the board
  [FAIL] BA1 :: kite_shield +cloak, walk: air under it 10.0 cm at the top, 1.5 in the middle, 1.4 at the foot
  [FAIL] BA2 :: kite_shield +cloak, walk: 11.5 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +cloak, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] BA1 :: kite_shield +cloak, halt: air under it 10.0 cm at the top, 2.0 in the middle, 5.3 at the foot
  [PASS] BA2 :: kite_shield +cloak, halt: 3.5 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: kite_shield +cloak, gallop: air under it 10.0 cm at the top, 2.0 in the middle, 14.7 at the foot
  [FAIL] BA2 :: kite_shield +cloak, gallop: 39.2 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: kite_shield +bow, stand: air under it 7.6 cm at the top, 2.7 in the middle, 31.4 at the foot
  [PASS] BA2 :: kite_shield +bow, stand: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow, stand: the sword at his hip is 2.0 cm in the board
  [FAIL] BA1 :: kite_shield +bow, walk: air under it 7.7 cm at the top, 4.1 in the middle, 41.1 at the foot
  [FAIL] BA2 :: kite_shield +bow, walk: 6.7 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] BA1 :: kite_shield +bow, halt: air under it 6.7 cm at the top, 2.4 in the middle, 25.6 at the foot
  [PASS] BA2 :: kite_shield +bow, halt: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow, halt: the sword at his hip is 2.2 cm in the board
  [FAIL] BA1 :: kite_shield +bow, gallop: air under it 6.8 cm at the top, 2.4 in the middle, 26.3 at the foot
  [PASS] BA2 :: kite_shield +bow, gallop: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow, gallop: the sword at his hip is 2.0 cm in the board
  [FAIL] BA1 :: kite_shield +bow +cloak, stand: air under it 11.2 cm at the top, 2.6 in the middle, 11.7 at the foot
  [PASS] BA2 :: kite_shield +bow +cloak, stand: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow +cloak, stand: the sword at his hip is 2.3 cm in the board
  [FAIL] BA1 :: kite_shield +bow +cloak, walk: air under it 11.2 cm at the top, 2.6 in the middle, 4.1 at the foot
  [FAIL] BA2 :: kite_shield +bow +cloak, walk: 7.4 cm of it in what is beneath
  [FAIL] BA3 :: kite_shield +bow +cloak, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] BA1 :: kite_shield +bow +cloak, halt: air under it 11.2 cm at the top, 2.6 in the middle, 15.6 at the foot
  [PASS] BA2 :: kite_shield +bow +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: kite_shield +bow +cloak, gallop: air under it 11.2 cm at the top, 2.6 in the middle, 21.5 at the foot
  [FAIL] BA2 :: kite_shield +bow +cloak, gallop: 34.9 cm of it in what is beneath
  [PASS] BA3 :: kite_shield +bow +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield, stand: air under it 6.5 cm at the top, 6.7 in the middle, 28.1 at the foot
  [PASS] BA2 :: heater_shield, stand: 1.8 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield, stand: the sword at his hip is 2.4 cm in the board
  [FAIL] BA1 :: heater_shield, walk: air under it 6.5 cm at the top, 7.7 in the middle, 28.4 at the foot
  [FAIL] BA2 :: heater_shield, walk: 5.5 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] BA1 :: heater_shield, halt: air under it 6.4 cm at the top, 10.3 in the middle, 26.9 at the foot
  [PASS] BA2 :: heater_shield, halt: 0.3 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield, gallop: air under it 6.4 cm at the top, 15.9 in the middle, 27.7 at the foot
  [PASS] BA2 :: heater_shield, gallop: 1.2 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +cloak, stand: air under it -1.2 cm at the top, 3.0 in the middle, 12.3 at the foot
  [PASS] BA2 :: heater_shield +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, stand: the sword at his hip is 0.0 cm in the board
  [PASS] BA1 :: heater_shield +cloak, walk: air under it -1.2 cm at the top, -0.2 in the middle, 4.2 at the foot
  [PASS] BA2 :: heater_shield +cloak, walk: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +cloak, halt: air under it -1.2 cm at the top, 3.1 in the middle, 12.5 at the foot
  [PASS] BA2 :: heater_shield +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +cloak, gallop: air under it -1.2 cm at the top, 2.7 in the middle, 20.9 at the foot
  [FAIL] BA2 :: heater_shield +cloak, gallop: 26.1 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +bow, stand: air under it 1.4 cm at the top, 3.6 in the middle, 31.7 at the foot
  [PASS] BA2 :: heater_shield +bow, stand: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow, stand: the sword at his hip is 2.4 cm in the board
  [FAIL] BA1 :: heater_shield +bow, walk: air under it 4.8 cm at the top, 4.8 in the middle, 42.3 at the foot
  [FAIL] BA2 :: heater_shield +bow, walk: 6.2 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow, walk: the sword at his hip is 2.4 cm in the board
  [FAIL] BA1 :: heater_shield +bow, halt: air under it 1.0 cm at the top, 3.2 in the middle, 27.4 at the foot
  [PASS] BA2 :: heater_shield +bow, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +bow, gallop: air under it 1.0 cm at the top, 3.2 in the middle, 28.0 at the foot
  [PASS] BA2 :: heater_shield +bow, gallop: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 0.7 cm at the top, 3.8 in the middle, 14.0 at the foot
  [PASS] BA2 :: heater_shield +bow +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, stand: the sword at his hip is 0.0 cm in the board
  [PASS] BA1 :: heater_shield +bow +cloak, walk: air under it 0.7 cm at the top, 3.1 in the middle, 5.1 at the foot
  [PASS] BA2 :: heater_shield +bow +cloak, walk: 3.3 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow +cloak, walk: the sword at his hip is 1.6 cm in the board
  [FAIL] BA1 :: heater_shield +bow +cloak, halt: air under it 0.7 cm at the top, 3.8 in the middle, 14.2 at the foot
  [PASS] BA2 :: heater_shield +bow +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +bow +cloak, gallop: air under it 0.7 cm at the top, 3.8 in the middle, 18.2 at the foot
  [FAIL] BA2 :: heater_shield +bow +cloak, gallop: 32.9 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield, stand: air under it 6.5 cm at the top, 6.7 in the middle, 28.1 at the foot
  [PASS] BA2 :: heater_shield, stand: 1.8 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield, stand: the sword at his hip is 2.4 cm in the board
  [FAIL] BA1 :: heater_shield, walk: air under it 6.5 cm at the top, 7.7 in the middle, 28.4 at the foot
  [FAIL] BA2 :: heater_shield, walk: 5.5 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield, walk: the sword at his hip is 2.3 cm in the board
  [FAIL] BA1 :: heater_shield, halt: air under it 6.4 cm at the top, 10.3 in the middle, 26.9 at the foot
  [PASS] BA2 :: heater_shield, halt: 0.3 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield, gallop: air under it 6.4 cm at the top, 15.9 in the middle, 27.7 at the foot
  [PASS] BA2 :: heater_shield, gallop: 1.2 cm of it in what is beneath
  [PASS] BA3 :: heater_shield, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +cloak, stand: air under it -1.2 cm at the top, 3.0 in the middle, 12.3 at the foot
  [PASS] BA2 :: heater_shield +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, stand: the sword at his hip is 0.0 cm in the board
  [PASS] BA1 :: heater_shield +cloak, walk: air under it -1.2 cm at the top, -0.2 in the middle, 4.1 at the foot
  [PASS] BA2 :: heater_shield +cloak, walk: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, walk: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +cloak, halt: air under it -1.2 cm at the top, 3.1 in the middle, 12.4 at the foot
  [PASS] BA2 :: heater_shield +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +cloak, gallop: air under it -1.2 cm at the top, 2.7 in the middle, 20.9 at the foot
  [FAIL] BA2 :: heater_shield +cloak, gallop: 26.1 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +cloak, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +bow, stand: air under it 1.4 cm at the top, 3.6 in the middle, 31.7 at the foot
  [PASS] BA2 :: heater_shield +bow, stand: 0.0 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow, stand: the sword at his hip is 2.4 cm in the board
  [FAIL] BA1 :: heater_shield +bow, walk: air under it 4.8 cm at the top, 4.8 in the middle, 42.3 at the foot
  [FAIL] BA2 :: heater_shield +bow, walk: 6.2 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow, walk: the sword at his hip is 2.4 cm in the board
  [FAIL] BA1 :: heater_shield +bow, halt: air under it 1.0 cm at the top, 3.2 in the middle, 27.4 at the foot
  [PASS] BA2 :: heater_shield +bow, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, halt: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +bow, gallop: air under it 1.0 cm at the top, 3.2 in the middle, 28.0 at the foot
  [PASS] BA2 :: heater_shield +bow, gallop: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow, gallop: the sword at his hip is 0.0 cm in the board
  [FAIL] BA1 :: heater_shield +bow +cloak, stand: air under it 0.7 cm at the top, 3.8 in the middle, 13.8 at the foot
  [PASS] BA2 :: heater_shield +bow +cloak, stand: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, stand: the sword at his hip is 0.0 cm in the board
  [PASS] BA1 :: heater_shield +bow +cloak, walk: air under it 0.7 cm at the top, 3.1 in the middle, 5.0 at the foot
  [PASS] BA2 :: heater_shield +bow +cloak, walk: 3.4 cm of it in what is beneath
  [FAIL] BA3 :: heater_shield +bow +cloak, walk: the sword at his hip is 1.6 cm in the board
  [FAIL] BA1 :: heater_shield +bow +cloak, halt: air under it 0.7 cm at the top, 3.8 in the middle, 14.3 at the foot
  [PASS] BA2 :: heater_shield +bow +cloak, halt: 0.0 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, halt: the sword at his hip is 0.0 cm in the board
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] BA1 :: heater_shield +bow +cloak, gallop: air under it 0.7 cm at the top, 3.8 in the middle, 18.2 at the foot
  [FAIL] BA2 :: heater_shield +bow +cloak, gallop: 32.9 cm of it in what is beneath
  [PASS] BA3 :: heater_shield +bow +cloak, gallop: the sword at his hip is 0.0 cm in the board
GEAR ON BACK: 0 checks, 0 failed
  [PASS] BA4 :: planted, the string off his back: it leans out in 4 doings
BOARD AIR: 145 checks, 80 failed
```

**test_bow_on_his_back** (rc=2, 205 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (120, 460): stone, green round shrine_close, 28 buildings, hearthfolk, temperate_meadow
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
  [PASS] BB0 the longbow is held ready (state 1, button true, aim 1.00)
       planted, the longbow held, the shortbow hung on him: 1 degrees astray
  [PASS] BB1 the longbow lies at most 0.0 degrees off the shot (with the throwing_knife hung on him)
  [PASS] BB2 the longbow: he stands as with nothing hung on him, at most 0.9 degrees elsewhere (upper_arm_r, with the staff)
  [PASS] BB0 the shortbow is held ready (state 1, button true, aim 1.00)
       planted, the shortbow held, the longbow hung on him: 0 degrees astray
  [FAIL] BB1 the shortbow lies at most 4.7 degrees off the shot (with the crossbow hung on him)
  [FAIL] BB2 the shortbow: he stands as with nothing hung on him, at most 6.2 degrees elsewhere (upper_arm_r, with the crossbow)
  [PASS] BB0 the crossbow is held ready (state 1, button true, aim 1.00)
       planted, the crossbow held, the longbow hung on him: 116 degrees astray
       planted, the crossbow held, the shortbow hung on him: 118 degrees astray
  [PASS] BB1 the crossbow lies at most 0.0 degrees off the shot (with the sling hung on him)
  [PASS] BB2 the crossbow: he stands as with nothing hung on him, at most 0.9 degrees elsewhere (upper_arm_r, with the sling)
  [PASS] BB4 2.1 s of winding left on the crossbow, he takes the sling: it does not wait for that
  [PASS] BB0 the sling is held ready (state 1, button true, aim 1.00)
       planted, the sling held, the longbow hung on him: 59 degrees astray
       planted, the sling held, the shortbow hung on him: 60 degrees astray
  [PASS] BB2 the sling: he stands as with nothing hung on him, at most 1.5 degrees elsewhere (upper_arm_l, with the shortbow)
  [PASS] BB0 the staff is held ready
  [PASS] BB2 the staff: he stands as with nothing hung on him, at most 2.6 degrees elsewhere (lower_arm_l, with the crossbow)
       planted, the staff held, the longbow hung on him: 8 degrees astray
  [PASS] BB0 the javelin is held ready (state 1, button true, aim 1.00)
       planted, the javelin held, the longbow hung on him: 59 degrees astray
       planted, the javelin held, the shortbow hung on him: 58 degrees astray
  [PASS] BB2 the javelin: he stands as with nothing hung on him, at most 0.5 degrees elsewhere (torso, with the shortbow)
  [PASS] BB0 the axe is held ready (state 1, button true, aim 1.00)
       planted, the axe held, the longbow hung on him: 41 degrees astray
       planted, the axe held, the shortbow hung on him: 42 degrees astray
  [PASS] BB2 the axe: he stands as with nothing hung on him, at most 0.7 degrees elsewhere (lower_arm_r, with the staff)
  [PASS] BB0 the knife is held ready (state 1, button true, aim 1.00)
       planted, the knife held, the longbow hung on him: 42 degrees astray
       planted, the knife held, the shortbow hung on him: 41 degrees astray
  [PASS] BB2 the knife: he stands as with nothing hung on him, at most 0.8 degrees elsewhere (torso, with the longbow)
  [PASS] BB3 planted, the first bow found on him: astray in 11 holds
  [PASS] BB5 the left arm was let off for a hilt at his hip in 2 of 56 looks, a quarter at most
BOW ON HIS BACK: 20 of 22
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_every_script_loads** (rc=0, 148 s)
```
```

**Taken by GT8, 06:13 UTC: test_board_air, probe_board_air, test_gear_on_back, test_arms_worn, test_bow_on_his_back, test_ride_pose, test_gear_through_play, test_cloak_under_board, test_at_ease, test_every_script_loads, test_list_guard.** What is not named here is free.

**test_cloak_under_board does not exist on 08fcbad2** (it is on claude/prod-motion-board-p4), so it is not run.

**test_board_air and probe_board_air do not load on 08fcbad2:** test_board_air.gd:82 asks for `DEEP`, which its parent test_gear_on_back.gd has on claude/prod-weapons-p4 (`const DEEP := 0.04`) and not on this branch. GT8 plays both with that one line added to test_board_air.gd and nothing else: the rows `_with_DEEP_0.04`.

**test_board_air with `DEEP` 0.04: 80 of 145 red, and the owner sees right: the foot of the shield stands off his back.** Air in cm, the limit is 10; the first look of each doing:

| shield | stand: top, middle, foot | walk, foot | halt, foot | gallop, foot |
|---|---|---|---|---|
| kite_shield | 3.8, 4.7, 25.1 | 31.5 | 19.8 | 19.9 |
| kite_shield +cloak | 10.0, 2.0, 5.0 | 1.4 | 5.3 | 14.7 |
| kite_shield +bow | 7.6, 2.7, 31.4 | 41.1 | 25.6 | 26.3 |
| kite_shield +bow +cloak | 11.2, 2.6, 11.7 | 4.1 | 15.6 | 21.5 |
| heater_shield | 6.5, 6.7, 28.1 | 28.4 | 26.9 | 27.7 |
| heater_shield +cloak | -1.2, 3.0, 12.3 | 4.2 | 12.5 | 20.9 |
| heater_shield +bow | 1.4, 3.6, 31.7 | 42.3 | 27.4 | 28.0 |
| heater_shield +bow +cloak | 0.7, 3.8, 14.0 | 5.1 | 14.2 | 18.2 |

BA4, the plant, is green. Kite and heater without bow or cloak stand off as well (25 and 28 cm), so the bow under it is not the whole cause. The suite names a round shield too; no row of it is in the log. The `GEAR ON BACK: 0 checks` lines are its parent speaking. probe_board_air gives the same numbers whole, above.

**test_bow_on_his_back: the two old rows again** (shortbow with the crossbow on him, 4.7 and 6.2 degrees), the same as on fab4e31a. Newer requests stand: 0101_062327 and 0101_062358.

**Replaced by 0101_062327_weapons-flatbow3-p4 (GT6) and 0101_062358_weapons-flatbow4-p4 (GT7): test_gear_on_back, gear_through_play, ride_pose and list_guard are not played on 08fcbad2.**

