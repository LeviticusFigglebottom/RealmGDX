# Result 0101_060032_motion-cloakjoin-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-motion-board-p4 @ 3fa18264; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **9 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 06:03 UTC: test_cloak_under_board, test_cloak_falls, test_cloak_statures, test_cloak_rider, test_roll_cloak, test_gear_on_back, test_shoulder_closed, test_arm_clear, test_figures, test_every_script_loads.** What is not named here is free.
Red twice: test_cloak_under_board CB1 (rolls, with the heater and the kite shield) and test_cloak_falls CF7 (two rows, walk), the same rows as before the join (7d94d2f10c). test_gear_on_back is green here and on 84575e1607.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_under_board [--fixed-fps 60] | 3fa18264 | **FAIL** rc=1 | 227 | 3.8 | 0 |
| test_cloak_falls [--fixed-fps 60] | 3fa18264 | **FAIL** rc=1 | 62 | 3.8 | 0 |
| test_cloak_statures [--fixed-fps 60] | 3fa18264 | pass | 96 | 3.9 | 0 |
| test_cloak_rider [--fixed-fps 60] | 3fa18264 | pass | 48 | 3.6 | 0 |
| test_roll_cloak | 3fa18264 | pass | 64 | 3.7 | 0 |
| test_gear_on_back [--fixed-fps 60] | 3fa18264 | pass | 60 | 3.6 | 0 |
| test_shoulder_closed | 3fa18264 | pass | 423 | 3.9 | 0 |
| test_arm_clear | 3fa18264 | pass | 58 | 3.7 | 0 |
| test_figures | 3fa18264 | pass | 46 | 3.6 | 0 |
| test_every_script_loads | 3fa18264 | pass | 136 | 3.6 | 0 |
| test_gear_on_back (to_compare) [--fixed-fps 60] | 84575e16 | pass | 62 | 3.6 | 0 |
| test_cloak_falls (once more) [--fixed-fps 60] | 3fa18264 | **FAIL** rc=1 | 62 | 3.8 | 0 |
| test_cloak_under_board (once more) [--fixed-fps 60] | 3fa18264 | **FAIL** rc=1 | 227 | 3.8 | 0 |

**test_cloak_under_board [--fixed-fps 60]** @ 3fa18264 (rc=1, 227 s)
```
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 14.8 cm through the cloth below it; the board gave 0.00 to 0.02 rad; as it was 39 cells, 14.7 cm, calf 17.8 cm
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 13.0 cm
  [FAIL] CB1 kite, mail, roll_ahead: at most 145 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.7 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 161 cells, 12.8 cm, calf -8.1 cm
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 15.7 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 15.7 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.1 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [FAIL] CB2 round, short woman, back: a calf 7.5 cm through the cloth, as it was 2.4
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 8.9 cm
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```

test_cloak_under_board [--fixed-fps 60] @ 3fa18264, lines asked for:
```
  [PASS] CB0 heater: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 heater, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -25.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 4 cells, 0.8 cm, calf -28.1 cm
  [PASS] CB2 heater, guard: a calf -25.4 cm through the cloth, as it was -28.1
  [PASS] CB1 heater, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -20.2 cm
  [PASS] CB2 heater, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 heater, walk: at most 2 cells of cloth before the shield, 5.7 cm (tick 4); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.12 rad; as it was 5 cells, 1.6 cm, calf -2.6 cm
  [PASS] CB2 heater, walk: a calf -2.8 cm through the cloth, as it was -2.6
  [PASS] CB1 heater, run: at most 2 cells of cloth before the shield, 5.8 cm (tick 4); a calf -1.6 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 3 cells, 1.7 cm, calf -5.5 cm
  [PASS] CB2 heater, run: a calf -1.6 cm through the cloth, as it was -5.5
  [PASS] CB1 heater, back: at most 1 cells of cloth before the shield, 3.8 cm (tick 31); a calf 0.9 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 5 cells, 1.7 cm, calf -5.9 cm
  [PASS] CB2 heater, back: a calf 0.9 cm through the cloth, as it was -5.9
  [PASS] CB1 heater, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -inf cm
  [PASS] CB2 heater, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 heater, sag: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -24.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.7 cm, calf -24.9 cm
  [PASS] CB2 heater, sag: a calf -24.4 cm through the cloth, as it was -24.9
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [PASS] CB2 heater, roll_ahead: a calf -8.7 cm through the cloth, as it was 3.0
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 14.8 cm through the cloth below it; the board gave 0.00 to 0.02 rad; as it was 39 cells, 14.7 cm, calf 17.8 cm
  [PASS] CB2 heater, roll_back: a calf 14.8 cm through the cloth, as it was 17.8
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 13.0 cm
  [PASS] CB2 heater, roll_left: a calf 0.8 cm through the cloth, as it was 13.0
  [PASS] CB0 kite, mail: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 kite, mail, guard: at most 1 cells of cloth before the shield, 4.9 cm (tick 0); a calf -13.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 12 cells, 8.6 cm, calf -28.1 cm
  [PASS] CB2 kite, mail, guard: a calf -13.4 cm through the cloth, as it was -28.1
  [PASS] CB1 kite, mail, ease: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.4 cm, calf -20.2 cm
  [PASS] CB2 kite, mail, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 kite, mail, walk: at most 2 cells of cloth before the shield, 5.7 cm (tick 1); a calf -1.6 cm through the cloth below it; the board gave 0.01 to 0.16 rad; as it was 17 cells, 8.9 cm, calf -2.6 cm
  [PASS] CB2 kite, mail, walk: a calf -1.6 cm through the cloth, as it was -2.6
  [PASS] CB1 kite, mail, run: at most 1 cells of cloth before the shield, 6.7 cm (tick 6); a calf 2.0 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 62 cells, 9.2 cm, calf -5.5 cm
  [PASS] CB2 kite, mail, run: a calf 2.0 cm through the cloth, as it was -5.5
  [PASS] CB1 kite, mail, back: at most 1 cells of cloth before the shield, 5.3 cm (tick 1); a calf -2.2 cm through the cloth below it; the board gave 0.00 to 0.14 rad; as it was 22 cells, 8.6 cm, calf -5.9 cm
  [PASS] CB2 kite, mail, back: a calf -2.2 cm through the cloth, as it was -5.9
  [PASS] CB1 kite, mail, crouch: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.2 cm, calf -inf cm
  [PASS] CB2 kite, mail, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 kite, mail, sag: at most 1 cells of cloth before the shield, 5.7 cm (tick 0); a calf -12.3 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 11 cells, 9.0 cm, calf -23.9 cm
  [PASS] CB2 kite, mail, sag: a calf -12.3 cm through the cloth, as it was -23.9
  [FAIL] CB1 kite, mail, roll_ahead: at most 145 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.7 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 161 cells, 12.8 cm, calf -8.1 cm
  [PASS] CB2 kite, mail, roll_ahead: a calf -5.7 cm through the cloth, as it was -8.1
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 15.7 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 15.7 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.1 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [PASS] CB2 kite, mail, roll_left: a calf 3.1 cm through the cloth, as it was 3.6
  [PASS] CB0 round, short woman: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 round, short woman, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -19.1 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -21.1 cm
  [PASS] CB2 round, short woman, guard: a calf -19.1 cm through the cloth, as it was -21.1
  [PASS] CB1 round, short woman, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -15.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -16.6 cm
  [PASS] CB2 round, short woman, ease: a calf -15.7 cm through the cloth, as it was -16.6
  [PASS] CB1 round, short woman, walk: at most 1 cells of cloth before the shield, 5.1 cm (tick 10); a calf -9.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 3 cells, 1.2 cm, calf 4.5 cm
  [PASS] CB2 round, short woman, walk: a calf -9.2 cm through the cloth, as it was 4.5
  [PASS] CB1 round, short woman, run: at most 1 cells of cloth before the shield, 6.3 cm (tick 2); a calf 0.2 cm through the cloth below it; the board gave 0.05 to 0.16 rad; as it was 2 cells, 0.8 cm, calf -3.9 cm
  [PASS] CB2 round, short woman, run: a calf 0.2 cm through the cloth, as it was -3.9
  [PASS] CB1 round, short woman, back: at most 1 cells of cloth before the shield, 3.3 cm (tick 8); a calf 7.5 cm through the cloth below it; the board gave 0.00 to 0.10 rad; as it was 4 cells, 1.5 cm, calf 2.4 cm
  [FAIL] CB2 round, short woman, back: a calf 7.5 cm through the cloth, as it was 2.4
  [PASS] CB1 round, short woman, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 5.2 cm, calf -inf cm
  [PASS] CB2 round, short woman, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 round, short woman, sag: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -17.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 4 cells, 1.3 cm, calf -21.4 cm
  [PASS] CB2 round, short woman, sag: a calf -17.4 cm through the cloth, as it was -21.4
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 8.9 cm
  [PASS] CB2 round, short woman, roll_back: a calf 6.6 cm through the cloth, as it was 8.9
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```

**test_cloak_falls [--fixed-fps 60]** @ 3fa18264 (rc=1, 62 s)
```
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
```

test_cloak_falls [--fixed-fps 60] @ 3fa18264, lines asked for:
```
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [PASS] CF7 cloak, trot: it slants 30.0 degrees, its last link 10.4 more than its first; the hem swings 101 mm
  [PASS] CF7 cloak, run: it slants 38.4 degrees, its last link 13.9 more than its first; the hem swings 107 mm
  [PASS] CF7 cloak: from shoulder to hem it slants 17 degrees at a walk, 30 at a trot, 38 at a run
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [PASS] CF7 mail+cloak, trot: it slants 30.0 degrees, its last link 10.3 more than its first; the hem swings 101 mm
  [PASS] CF7 mail+cloak, run: it slants 38.4 degrees, its last link 13.9 more than its first; the hem swings 107 mm
  [PASS] CF7 mail+cloak: from shoulder to hem it slants 17 degrees at a walk, 30 at a trot, 38 at a run
```

**test_cloak_falls (once more) [--fixed-fps 60]** @ 3fa18264 (rc=1, 62 s)
```
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
```

test_cloak_falls (once more) [--fixed-fps 60] @ 3fa18264, lines asked for:
```
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [PASS] CF7 cloak, trot: it slants 30.0 degrees, its last link 10.4 more than its first; the hem swings 101 mm
  [PASS] CF7 cloak, run: it slants 38.4 degrees, its last link 13.9 more than its first; the hem swings 107 mm
  [PASS] CF7 cloak: from shoulder to hem it slants 17 degrees at a walk, 30 at a trot, 38 at a run
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [PASS] CF7 mail+cloak, trot: it slants 30.0 degrees, its last link 10.4 more than its first; the hem swings 101 mm
  [PASS] CF7 mail+cloak, run: it slants 38.4 degrees, its last link 13.9 more than its first; the hem swings 107 mm
  [PASS] CF7 mail+cloak: from shoulder to hem it slants 17 degrees at a walk, 30 at a trot, 38 at a run
```

**test_cloak_under_board (once more) [--fixed-fps 60]** @ 3fa18264 (rc=1, 227 s)
```
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [FAIL] CB1 heater, roll_back: at most 43 cells of cloth before the shield, 11.1 cm (tick 31); a calf 14.6 cm through the cloth below it; the board gave 0.00 to 0.02 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm
  [FAIL] CB1 kite, mail, roll_ahead: at most 144 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.7 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 16.1 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 16.1 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.1 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 8.8 cm
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```

test_cloak_under_board (once more) [--fixed-fps 60] @ 3fa18264, lines asked for:
```
  [PASS] CB0 heater: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 heater, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -25.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 4 cells, 0.8 cm, calf -28.1 cm
  [PASS] CB2 heater, guard: a calf -25.4 cm through the cloth, as it was -28.1
  [PASS] CB1 heater, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -19.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -20.2 cm
  [PASS] CB2 heater, ease: a calf -19.5 cm through the cloth, as it was -20.2
  [PASS] CB1 heater, walk: at most 2 cells of cloth before the shield, 5.7 cm (tick 4); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.12 rad; as it was 5 cells, 1.6 cm, calf -2.5 cm
  [PASS] CB2 heater, walk: a calf -2.8 cm through the cloth, as it was -2.5
  [PASS] CB1 heater, run: at most 2 cells of cloth before the shield, 5.8 cm (tick 4); a calf -1.7 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 3 cells, 1.7 cm, calf -5.5 cm
  [PASS] CB2 heater, run: a calf -1.7 cm through the cloth, as it was -5.5
  [PASS] CB1 heater, back: at most 1 cells of cloth before the shield, 3.8 cm (tick 31); a calf 0.9 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 5 cells, 1.7 cm, calf -5.9 cm
  [PASS] CB2 heater, back: a calf 0.9 cm through the cloth, as it was -5.9
  [PASS] CB1 heater, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -inf cm
  [PASS] CB2 heater, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 heater, sag: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -24.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.7 cm, calf -24.9 cm
  [PASS] CB2 heater, sag: a calf -24.4 cm through the cloth, as it was -24.9
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [PASS] CB2 heater, roll_ahead: a calf -8.7 cm through the cloth, as it was 3.0
  [FAIL] CB1 heater, roll_back: at most 43 cells of cloth before the shield, 11.1 cm (tick 31); a calf 14.6 cm through the cloth below it; the board gave 0.00 to 0.02 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm
  [PASS] CB2 heater, roll_back: a calf 14.6 cm through the cloth, as it was 18.2
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm
  [PASS] CB2 heater, roll_left: a calf 0.8 cm through the cloth, as it was 12.9
  [PASS] CB0 kite, mail: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 kite, mail, guard: at most 1 cells of cloth before the shield, 4.9 cm (tick 0); a calf -13.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 12 cells, 8.6 cm, calf -27.7 cm
  [PASS] CB2 kite, mail, guard: a calf -13.4 cm through the cloth, as it was -27.7
  [PASS] CB1 kite, mail, ease: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.4 cm, calf -20.2 cm
  [PASS] CB2 kite, mail, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 kite, mail, walk: at most 2 cells of cloth before the shield, 5.7 cm (tick 1); a calf -1.6 cm through the cloth below it; the board gave 0.01 to 0.16 rad; as it was 17 cells, 8.9 cm, calf -2.5 cm
  [PASS] CB2 kite, mail, walk: a calf -1.6 cm through the cloth, as it was -2.5
  [PASS] CB1 kite, mail, run: at most 1 cells of cloth before the shield, 6.7 cm (tick 6); a calf 0.8 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 62 cells, 9.2 cm, calf -5.6 cm
  [PASS] CB2 kite, mail, run: a calf 0.8 cm through the cloth, as it was -5.6
  [PASS] CB1 kite, mail, back: at most 1 cells of cloth before the shield, 5.4 cm (tick 1); a calf -2.2 cm through the cloth below it; the board gave 0.00 to 0.14 rad; as it was 22 cells, 8.6 cm, calf -5.9 cm
  [PASS] CB2 kite, mail, back: a calf -2.2 cm through the cloth, as it was -5.9
  [PASS] CB1 kite, mail, crouch: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.2 cm, calf -inf cm
  [PASS] CB2 kite, mail, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 kite, mail, sag: at most 1 cells of cloth before the shield, 5.7 cm (tick 0); a calf -11.5 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 12 cells, 9.0 cm, calf -20.7 cm
  [PASS] CB2 kite, mail, sag: a calf -11.5 cm through the cloth, as it was -20.7
  [FAIL] CB1 kite, mail, roll_ahead: at most 144 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.7 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm
  [PASS] CB2 kite, mail, roll_ahead: a calf -5.7 cm through the cloth, as it was -7.7
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 16.1 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 16.1 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.1 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [PASS] CB2 kite, mail, roll_left: a calf 3.1 cm through the cloth, as it was 3.6
  [PASS] CB0 round, short woman: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 round, short woman, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -18.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -21.1 cm
  [PASS] CB2 round, short woman, guard: a calf -18.6 cm through the cloth, as it was -21.1
  [PASS] CB1 round, short woman, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -15.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -16.6 cm
  [PASS] CB2 round, short woman, ease: a calf -15.7 cm through the cloth, as it was -16.6
  [PASS] CB1 round, short woman, walk: at most 1 cells of cloth before the shield, 5.1 cm (tick 10); a calf -9.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 4 cells, 1.2 cm, calf 4.5 cm
  [PASS] CB2 round, short woman, walk: a calf -9.2 cm through the cloth, as it was 4.5
  [PASS] CB1 round, short woman, run: at most 1 cells of cloth before the shield, 6.3 cm (tick 2); a calf 0.2 cm through the cloth below it; the board gave 0.05 to 0.16 rad; as it was 2 cells, 0.8 cm, calf -3.1 cm
  [PASS] CB2 round, short woman, run: a calf 0.2 cm through the cloth, as it was -3.1
  [PASS] CB1 round, short woman, back: at most 1 cells of cloth before the shield, 3.3 cm (tick 8); a calf 1.8 cm through the cloth below it; the board gave 0.00 to 0.10 rad; as it was 4 cells, 1.5 cm, calf 2.4 cm
  [PASS] CB2 round, short woman, back: a calf 1.8 cm through the cloth, as it was 2.4
  [PASS] CB1 round, short woman, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 5.2 cm, calf -inf cm
  [PASS] CB2 round, short woman, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 round, short woman, sag: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -17.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 4 cells, 1.3 cm, calf -21.4 cm
  [PASS] CB2 round, short woman, sag: a calf -17.4 cm through the cloth, as it was -21.4
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 8.8 cm
  [PASS] CB2 round, short woman, roll_back: a calf 6.6 cm through the cloth, as it was 8.8
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```
