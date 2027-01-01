# Result 0101_075500_weapons-gives-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-gives @ 75d71756; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites probe_gives, 07:57 UTC. **What is not named here is free.**

**probe_gives on 75d71756 (a measure, it always ends with rc 1). Standing, kite and cloak, in cm:**

| | top | middle | foot | board's middle from his back | in what is beneath |
|---|---|---|---|---|---|
| no bow, the board gives | 7.3 | 4.2 | 15.0 | 8.9 | 3.9 |
| no bow, board_gives 0 | 10.0 | 2.0 | 16.5 | 7.5 | 4.1 |
| bow, sword and shield on the arms, gives | 8.2 | 3.8 | 3.5 | 3.8 | 3.1 |
| bow, on the arms, 0 | 8.2 | 2.1 | 9.4 | 3.8 | 0.0 |
| bow, shield on the back, gives | 13.5 | 4.9 | 18.3 | 15.1 | 0.0 |
| bow, shield on the back, 0 | 11.2 | 2.6 | 17.6 | 13.6 | 0.0 |

**So the giving is not the cause by itself.** Over a bow it opens the top by 2.3 cm (13.5 against 11.2) and the whole board lies 1.5 cm farther out; without a bow it does the opposite at the top: 7.3 with it, 10.0 without. The other 11 cm at the top over a bow stand there also with board_gives 0.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_gives | 75d71756 | **FAIL** rc=1 | 38 | 3.6 | 0 |

**probe_gives** @ 75d71756 (rc=1, 38 s)
```
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 7.3, middle 4.2, foot 15.0 cm; its middle 8.9 from his back; in what is beneath 3.9; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 3.8, foot 3.5 cm; its middle 3.8 from his back; in what is beneath 3.1; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 13.5, middle 4.9, foot 18.3 cm; its middle 15.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 16.5 cm; its middle 7.5 from his back; in what is beneath 4.1; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.1, foot 9.4 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, shield_back :: top 11.2, middle 2.6, foot 17.6 cm; its middle 13.6 from his back; in what is beneath 0.0; the sword in the board 0.0
```

probe_gives @ 75d71756, lines asked for:
```
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 7.3, middle 4.2, foot 15.0 cm; its middle 8.9 from his back; in what is beneath 3.9; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 3.8, foot 3.5 cm; its middle 3.8 from his back; in what is beneath 3.1; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 13.5, middle 4.9, foot 18.3 cm; its middle 15.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 16.5 cm; its middle 7.5 from his back; in what is beneath 4.1; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.1, foot 9.4 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, shield_back :: top 11.2, middle 2.6, foot 17.6 cm; its middle 13.6 from his back; in what is beneath 0.0; the sword in the board 0.0
```
