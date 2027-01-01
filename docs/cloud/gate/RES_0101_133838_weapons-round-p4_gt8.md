# Result 0101_133838_weapons-round-p4_gt8 (FINAL, 15:51 UTC, by GT8)
- branch: claude/prod-weapons-waster-p4@8f9e2e32; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_cloak_under_board | **FAIL** | 1 | 438 | 0 | 0 |

**test_cloak_under_board** (rc=1, 438 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] CB0 heater: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 heater, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 4 cells, 0.8 cm, calf -28.1 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, guard: a calf -inf cm through the cloth, as it was -28.1
  [PASS] CB1 heater, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -20.2 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 heater, walk: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -6.2 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 5 cells, 1.6 cm, calf -2.6 cm; of the gown 0 cells at most, 0.0 on the mean (were 3, 0.3)
  [PASS] CB2 heater, walk: a calf -6.2 cm through the cloth, as it was -2.6
  [PASS] CB1 heater, run: at most 1 cells of cloth before the shield, 6.7 cm (tick 5); a calf -3.7 cm through the cloth below it; the board gave 0.05 to 0.12 rad; as it was 3 cells, 1.7 cm, calf -5.6 cm; of the gown 2 cells at most, 0.2 on the mean (were 1, 0.0)
  [PASS] CB2 heater, run: a calf -3.7 cm through the cloth, as it was -5.6
  [PASS] CB1 heater, back: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -16.7 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 5 cells, 1.7 cm, calf -5.9 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, back: a calf -16.7 cm through the cloth, as it was -5.9
  [PASS] CB1 heater, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -inf cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 heater, sag: at most 1 cells of cloth before the shield, 3.2 cm (tick 6); a calf -27.1 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 5 cells, 1.7 cm, calf -20.7 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, sag: a calf -27.1 cm through the cloth, as it was -20.7
  [FAIL] CB1 heater, roll_ahead: at most 201 cells of cloth before the shield, 16.3 cm (tick 16); a calf -13.1 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm; of the gown 6 cells at most, 0.3 on the mean (were 10, 0.6)
  [PASS] CB2 heater, roll_ahead: a calf -13.1 cm through the cloth, as it was 3.0
  [FAIL] CB1 heater, roll_back: at most 44 cells of cloth before the shield, 11.1 cm (tick 31); a calf 12.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm; of the gown 17 cells at most, 0.6 on the mean (were 19, 0.7)
  [PASS] CB2 heater, roll_back: a calf 12.3 cm through the cloth, as it was 18.2
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf -4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 22 cells, 7.3 cm, calf 13.0 cm; of the gown 20 cells at most, 0.6 on the mean (were 17, 1.0)
  [PASS] CB2 heater, roll_left: a calf -4.9 cm through the cloth, as it was 13.0
  [PASS] PLANT as it was: 5 cells before the shield in the sag, 8 in the roll
  [PASS] CB0 kite, mail: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 kite, mail, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -34.2 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 12 cells, 8.6 cm, calf -28.1 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, guard: a calf -34.2 cm through the cloth, as it was -28.1
  [PASS] CB1 kite, mail, ease: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.4 cm, calf -20.2 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 kite, mail, walk: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -7.0 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 17 cells, 8.9 cm, calf -2.5 cm; of the gown 0 cells at most, 0.0 on the mean (were 6, 0.6)
  [PASS] CB2 kite, mail, walk: a calf -7.0 cm through the cloth, as it was -2.5
  [PASS] CB1 kite, mail, run: at most 1 cells of cloth before the shield, 6.7 cm (tick 16); a calf 1.9 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 62 cells, 9.2 cm, calf -5.5 cm; of the gown 6 cells at most, 0.4 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, run: a calf 1.9 cm through the cloth, as it was -5.5
  [PASS] CB1 kite, mail, back: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -12.7 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 22 cells, 8.6 cm, calf -5.9 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, back: a calf -12.7 cm through the cloth, as it was -5.9
  [PASS] CB1 kite, mail, crouch: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.2 cm, calf -inf cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 kite, mail, sag: at most 2 cells of cloth before the shield, 5.4 cm (tick 16); a calf -27.1 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 12 cells, 9.0 cm, calf -25.1 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, sag: a calf -27.1 cm through the cloth, as it was -25.1
  [FAIL] CB1 kite, mail, roll_ahead: at most 142 cells of cloth before the shield, 14.8 cm (tick 17); a calf -14.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm; of the gown 7 cells at most, 0.2 on the mean (were 13, 0.5)
  [PASS] CB2 kite, mail, roll_ahead: a calf -14.8 cm through the cloth, as it was -7.7
  [FAIL] CB1 kite, mail, roll_back: at most 126 cells of cloth before the shield, 17.9 cm (tick 14); a calf 9.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm; of the gown 20 cells at most, 0.6 on the mean (were 19, 0.5)
  [PASS] CB2 kite, mail, roll_back: a calf 9.3 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 152 cells of cloth before the shield, 14.6 cm (tick 18); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm; of the gown 18 cells at most, 0.6 on the mean (were 16, 0.6)
  [PASS] CB2 kite, mail, roll_left: a calf -2.8 cm through the cloth, as it was 3.6
  [PASS] CB0 round, short woman: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 round, short woman, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -40.7 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 1 cells, 0.8 cm, calf -21.6 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 round, short woman, guard: a calf -40.7 cm through the cloth, as it was -21.6
  [PASS] CB1 round, short woman, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -15.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -16.6 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 round, short woman, ease: a calf -15.7 cm through the cloth, as it was -16.6
  [PASS] CB1 round, short woman, walk: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -12.6 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 1 cells, 0.8 cm, calf 4.6 cm; of the gown 0 cells at most, 0.0 on the mean (were 12, 1.7)
  [PASS] CB2 round, short woman, walk: a calf -12.6 cm through the cloth, as it was 4.6
  [PASS] CB1 round, short woman, run: at most 1 cells of cloth before the shield, 4.2 cm (tick 0); a calf 0.4 cm through the cloth below it; the board gave 0.07 to 0.12 rad; as it was 0 cells, 0.0 cm, calf -3.1 cm; of the gown 7 cells at most, 0.5 on the mean (were 2, 0.1)
  [PASS] CB2 round, short woman, run: a calf 0.4 cm through the cloth, as it was -3.1
  [PASS] CB1 round, short woman, back: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -23.8 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 1 cells, 2.0 cm, calf 2.4 cm; of the gown 0 cells at most, 0.0 on the mean (were 5, 0.3)
  [PASS] CB2 round, short woman, back: a calf -23.8 cm through the cloth, as it was 2.4
  [PASS] CB1 round, short woman, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -inf cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 round, short woman, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 round, short woman, sag: at most 1 cells of cloth before the shield, 1.2 cm (tick 7); a calf -23.9 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 1 cells, 1.3 cm, calf -21.9 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 round, short woman, sag: a calf -23.9 cm through the cloth, as it was -21.9
  [FAIL] CB1 round, short woman, roll_ahead: at most 195 cells of cloth before the shield, 18.8 cm (tick 17); a calf 25.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 204 cells, 18.0 cm, calf -6.8 cm; of the gown 11 cells at most, 0.8 on the mean (were 7, 0.1)
  [FAIL] CB2 round, short woman, roll_ahead: a calf 25.3 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 196 cells of cloth before the shield, 26.5 cm (tick 15); a calf 2.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 234 cells, 27.6 cm, calf 8.8 cm; of the gown 17 cells at most, 0.5 on the mean (were 13, 0.4)
  [PASS] CB2 round, short woman, roll_back: a calf 2.9 cm through the cloth, as it was 8.8
  [FAIL] CB1 round, short woman, roll_left: at most 55 cells of cloth before the shield, 16.2 cm (tick 18); a calf 18.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 234 cells, 17.3 cm, calf 5.9 cm; of the gown 17 cells at most, 1.0 on the mean (were 8, 0.3)
  [FAIL] CB2 round, short woman, roll_left: a calf 18.8 cm through the cloth, as it was 5.9
CLOAK_UNDER_BOARD_SUMMARY: passed=53 failed=11
```

**Taken by GT8, 14:56 UTC: test_cloak_under_board.** What is not named here is free.

**test_cloak_under_board on 8f9e2e32: 53 of 64, the same eleven roll rows as on MOTION's 053d3d8a this morning** (0101_104610); no other row is red. Heater and kite: the same numbers within a cell or two. **Only the round shield differs, now that it is the game's own and no heater** (the short woman):

| row | 053d3d8a | 8f9e2e32 |
|---|---|---|
| roll_ahead: cloth before the shield / calf through it | 234 cells, 21.4 cm / 11.2 cm | 195 cells, 18.8 cm / **25.3 cm** |
| roll_back | 258 cells, 28.2 cm / 4.9 cm | 196 cells, 26.5 cm / 2.9 cm |
| roll_left | 7 cells, 11.1 cm / 27.5 cm | **55 cells, 16.2 cm** / 18.8 cm |

**test_at_ease, proved: its five red rows begin with 277c4c8e24 ("Beside a tall board the scabbard hangs closer to his leg, not through the board's edge").** On the commit before it, dbb3ddb5c9, the suite is green (220 s, GT8, 15:50 UTC); on 277c4c8e it is red twice (GT10, 0101_072044). The rows: a robe running and sprinting with battle axe and kite on the hip (6.0 and 5.9 cm into the skirt), robe and small man sitting (2.1 cm into the ground), a tall man riding with sword and heater (5.8 cm off him). Named head 66d7fd8655: green.

