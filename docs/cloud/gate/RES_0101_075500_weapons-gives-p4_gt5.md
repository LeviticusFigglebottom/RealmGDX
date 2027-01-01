# Result 0101_075500_weapons-gives-p4_gt5 (FINAL, 09:02 UTC, by GT5; 1 of 1)
- taken by GT5, 2027-01-01 07:58 UTC
- branch: claude/prod-weapons-gives @ 75d71756; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| probe_gives | **red** (exit 1) | 65 | 3.4 | 0 | 0 |

### probe_gives: 9 lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 7.3, middle 4.2, foot 15.0 cm; its middle 8.8 from his back; in what is beneath 3.9; the sword in the board 0.0
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 3.9, foot 3.5 cm; its middle 3.8 from his back; in what is beneath 3.1; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 13.5, middle 4.9, foot 14.3 cm; its middle 15.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 16.5 cm; its middle 7.5 from his back; in what is beneath 4.1; the sword in the board 0.0
GEAR ON BACK: 0 checks, 0 failed
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.1, foot 9.4 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, shield_back :: top 11.2, middle 2.6, foot 17.6 cm; its middle 13.6 from his back; in what is beneath 0.0; the sword in the board 0.0
```

### probe_gives: failing lines
```
  [FAIL] AIR way 0, kite_shield +cloak, stand, shield_back :: top 7.3, middle 4.2, foot 15.0 cm; its middle 8.8 from his back; in what is beneath 3.9; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 3.9, foot 3.5 cm; its middle 3.8 from his back; in what is beneath 3.1; the sword in the board 0.0
  [FAIL] AIR way 0, kite_shield +bow +cloak, stand, shield_back :: top 13.5, middle 4.9, foot 14.3 cm; its middle 15.1 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +cloak, stand, shield_back :: top 10.0, middle 2.0, foot 16.5 cm; its middle 7.5 from his back; in what is beneath 4.1; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, arms_back :: top 8.2, middle 2.1, foot 9.4 cm; its middle 3.8 from his back; in what is beneath 0.0; the sword in the board 0.0
  [FAIL] AIR way 1, kite_shield +bow +cloak, stand, shield_back :: top 11.2, middle 2.6, foot 17.6 cm; its middle 13.6 from his back; in what is beneath 0.0; the sword in the board 0.0
```
