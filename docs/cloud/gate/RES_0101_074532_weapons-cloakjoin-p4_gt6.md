# Result 0101_074532_weapons-cloakjoin-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-cloakjoin @ fcc1e6a2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites probe_board_air, 07:48 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_board_air [--fixed-fps 60] | fcc1e6a2 | **FAIL** rc=4 | 72 | 3.6 | 0 |

**probe_board_air [--fixed-fps 60]** @ fcc1e6a2 (rc=4, 72 s)
```
  [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 1.2; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 9.1; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 7.3, middle 4.2, foot 15.0 cm; its middle 8.8 from his back; in what is beneath 3.9; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 7.7, middle 2.6, foot 16.7 cm; its middle 8.4 from his back; in what is beneath 5.6; the sword in the board 0.0
  [FAIL] BA2 :: kite_shield +cloak, halt: 4.1 cm of it in what is beneath
  [FAIL] AIR way 0, kite_shield +cloak, halt, shield_back :: top 10.0, middle 2.1, foot 16.5 cm; its middle 7.6 from his back; in what is beneath 4.1; the sword in the board 0.0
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
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 8.2, middle 4.2, foot 7.7 cm; its middle 3.6 from his back; in what is beneath 9.2; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 14.9, middle 5.3, foot 22.4 cm; its middle 14.7 from his back; in what is beneath 0.2; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 8.2, middle 2.2, foot 9.4 cm; its middle 3.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 11.2, middle 2.6, foot 19.3 cm; its middle 13.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 7.7, foot 9.8 cm; its middle 4.1 from his back; in what is beneath 6.1; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, shield_back :: top 19.4, middle 3.8, foot 29.8 cm; its middle 13.5 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 1.8; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 5.5; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 0.3; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 15.9, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 1.2; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -0.8, middle 1.7, foot 16.6 cm; its middle 5.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] BA2 :: heater_shield +cloak, walk: 5.0 cm of it in what is beneath
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top 6.4, middle 5.6, foot 18.0 cm; its middle 5.8 from his back; in what is beneath 5.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.1, middle 1.8, foot 16.6 cm; its middle 5.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 1.7, foot 22.1 cm; its middle 5.4 from his back; in what is beneath 4.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 6.2; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
```

probe_board_air [--fixed-fps 60] @ fcc1e6a2, lines asked for:
```
  [FAIL] AIR way 0, kite_shield, stand, shield_back :: top 3.8, middle 4.7, foot 25.1 cm; its middle 8.2 from his back; in what is beneath 1.2; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield, walk, shield_back :: top 5.5, middle 7.4, foot 31.5 cm; its middle 9.7 from his back; in what is beneath 9.1; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield, halt, shield_back :: top 3.4, middle 7.8, foot 19.8 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield, gallop, shield_back :: top 3.4, middle 12.8, foot 19.9 cm; its middle 8.2 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 7.3, middle 4.2, foot 15.0 cm; its middle 8.8 from his back; in what is beneath 3.9; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +cloak, walk, shield_back :: top 7.7, middle 2.6, foot 16.7 cm; its middle 8.4 from his back; in what is beneath 5.6; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +cloak, halt, shield_back :: top 10.0, middle 2.1, foot 16.5 cm; its middle 7.6 from his back; in what is beneath 4.1; the sword in the board 0.0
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
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 13.5, middle 4.9, foot 14.3 cm; its middle 15.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, arms_back :: top 8.2, middle 4.2, foot 7.7 cm; its middle 3.6 from his back; in what is beneath 9.2; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, walk, shield_back :: top 14.9, middle 5.3, foot 22.4 cm; its middle 14.7 from his back; in what is beneath 0.2; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, arms_back :: top 8.2, middle 2.2, foot 9.4 cm; its middle 3.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, halt, shield_back :: top 11.2, middle 2.6, foot 19.3 cm; its middle 13.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 7.7, foot 9.8 cm; its middle 4.1 from his back; in what is beneath 6.1; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, gallop, shield_back :: top 19.4, middle 3.8, foot 29.8 cm; its middle 13.5 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 1.8; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 5.5; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 0.3; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 15.9, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 1.2; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -0.8, middle 1.7, foot 16.6 cm; its middle 5.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top 6.4, middle 5.6, foot 18.0 cm; its middle 5.8 from his back; in what is beneath 5.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.1, middle 1.8, foot 16.6 cm; its middle 5.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 1.7, foot 22.1 cm; its middle 5.4 from his back; in what is beneath 4.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 6.2; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 1.0, middle 3.2, foot 27.4 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 1.0, middle 3.2, foot 28.0 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.1, foot 1.8 cm; its middle 3.3 from his back; in what is beneath 2.6; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 0.3, middle 4.4, foot 19.4 cm; its middle 12.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 8.2, middle 4.4, foot 2.5 cm; its middle 3.6 from his back; in what is beneath 12.7; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 2.1, middle 8.6, foot 47.5 cm; its middle 12.8 from his back; in what is beneath 0.6; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 8.2, middle 2.2, foot 4.1 cm; its middle 3.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 0.7, middle 3.8, foot 19.2 cm; its middle 11.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 7.7, foot 8.6 cm; its middle 4.1 from his back; in what is beneath 6.1; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, shield_back :: top 0.7, middle 5.3, foot 22.6 cm; its middle 11.7 from his back; in what is beneath 1.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 1.8; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, walk, shield_back :: top 6.5, middle 7.7, foot 28.4 cm; its middle 6.2 from his back; in what is beneath 5.5; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, halt, shield_back :: top 6.4, middle 10.3, foot 26.9 cm; its middle 6.0 from his back; in what is beneath 0.3; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield, gallop, shield_back :: top 6.4, middle 15.9, foot 27.7 cm; its middle 6.0 from his back; in what is beneath 1.2; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, stand, shield_back :: top -0.8, middle 1.7, foot 16.6 cm; its middle 5.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, walk, shield_back :: top 6.4, middle 5.6, foot 18.0 cm; its middle 5.8 from his back; in what is beneath 5.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, halt, shield_back :: top -1.1, middle 1.8, foot 16.6 cm; its middle 5.6 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +cloak, gallop, shield_back :: top -1.2, middle 1.7, foot 22.1 cm; its middle 5.4 from his back; in what is beneath 4.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, arms_back :: top 6.0, middle 4.3, foot 19.6 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, stand, shield_back :: top 1.4, middle 3.6, foot 31.7 cm; its middle 14.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, walk, arms_back :: top 6.2, middle 9.9, foot 21.8 cm; its middle 4.0 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, walk, shield_back :: top 4.8, middle 4.8, foot 42.3 cm; its middle 16.2 from his back; in what is beneath 6.2; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, halt, arms_back :: top 5.3, middle 5.1, foot 8.4 cm; its middle 2.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, halt, shield_back :: top 1.0, middle 3.2, foot 27.4 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, arms_back :: top 5.3, middle 10.0, foot 14.8 cm; its middle 2.9 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow, gallop, shield_back :: top 1.0, middle 3.2, foot 28.0 cm; its middle 13.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.1, foot 1.8 cm; its middle 3.8 from his back; in what is beneath 2.6; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, stand, shield_back :: top 0.3, middle 4.4, foot 19.4 cm; its middle 12.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, arms_back :: top 8.2, middle 4.4, foot 2.5 cm; its middle 3.6 from his back; in what is beneath 12.7; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, walk, shield_back :: top 2.1, middle 8.6, foot 47.5 cm; its middle 12.8 from his back; in what is beneath 0.6; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, arms_back :: top 8.2, middle 2.2, foot 4.1 cm; its middle 3.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, halt, shield_back :: top 0.7, middle 3.8, foot 19.2 cm; its middle 11.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, arms_back :: top 8.2, middle 7.7, foot 8.6 cm; its middle 3.9 from his back; in what is beneath 6.2; the sword in the board 0.0
  [FAIL] AIR way 0, heater_shield +bow +cloak, gallop, shield_back :: top 0.7, middle 5.3, foot 26.5 cm; its middle 11.7 from his back; in what is beneath 1.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow, stand, arms_back :: top 4.3, middle 6.6, foot 24.5 cm; its middle 3.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow, stand, shield_back :: top 5.4, middle 7.0, foot 48.6 cm; its middle 17.4 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, arms_back :: top 13.3, middle 2.2, foot 11.4 cm; its middle 3.7 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, shield_back :: top 10.7, middle 12.2, foot 43.9 cm; its middle 20.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, heater_shield, stand, shield_back :: top 6.5, middle 6.7, foot 28.1 cm; its middle 6.1 from his back; in what is beneath 1.8; the sword in the board 2.4
```
