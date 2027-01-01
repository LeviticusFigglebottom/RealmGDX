# Result 0101_054401_motion-cloak13-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-motion-board-p4 @ 7d94d2f1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 05:52 UTC: test_cloak_under_board, test_cloak_falls, test_cloak_statures, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_under_board [--fixed-fps 60] | 7d94d2f1 | **FAIL** rc=1 | 225 | 3.6 | 0 |
| test_cloak_falls [--fixed-fps 60] | 7d94d2f1 | **FAIL** rc=1 | 62 | 3.6 | 0 |
| test_cloak_statures [--fixed-fps 60] | 7d94d2f1 | pass | 90 | 3.7 | 0 |
| test_every_script_loads | 7d94d2f1 | pass | 132 | 3.5 | 0 |
| test_cloak_under_board (once more) [--fixed-fps 60] | 7d94d2f1 | **FAIL** rc=1 | 229 | 3.6 | 0 |
| test_cloak_falls (once more) [--fixed-fps 60] | 7d94d2f1 | **FAIL** rc=1 | 62 | 3.6 | 0 |

**test_cloak_under_board [--fixed-fps 60]** @ 7d94d2f1 (rc=1, 225 s)
```
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [FAIL] CB1 heater, roll_back: at most 43 cells of cloth before the shield, 11.1 cm (tick 31); a calf 14.6 cm through the cloth below it; the board gave 0.00 to 0.02 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm
  [FAIL] CB1 kite, mail, roll_ahead: at most 144 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.7 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 16.1 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 16.1 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.1 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [FAIL] CB2 round, short woman, back: a calf 7.5 cm through the cloth, as it was 2.4
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 10.0 cm
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```

test_cloak_under_board [--fixed-fps 60] @ 7d94d2f1, lines asked for:
```
  [PASS] CB2 heater, guard: a calf -25.4 cm through the cloth, as it was -28.1
  [PASS] CB2 heater, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB2 heater, walk: a calf -2.8 cm through the cloth, as it was -2.5
  [PASS] CB2 heater, run: a calf -1.7 cm through the cloth, as it was -5.5
  [PASS] CB2 heater, back: a calf 0.9 cm through the cloth, as it was -5.9
  [PASS] CB2 heater, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB2 heater, sag: a calf -24.4 cm through the cloth, as it was -24.9
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [PASS] CB2 heater, roll_ahead: a calf -8.7 cm through the cloth, as it was 3.0
  [FAIL] CB1 heater, roll_back: at most 43 cells of cloth before the shield, 11.1 cm (tick 31); a calf 14.6 cm through the cloth below it; the board gave 0.00 to 0.02 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm
  [PASS] CB2 heater, roll_back: a calf 14.6 cm through the cloth, as it was 18.2
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm
  [PASS] CB2 heater, roll_left: a calf 0.8 cm through the cloth, as it was 12.9
  [PASS] CB2 kite, mail, guard: a calf -13.4 cm through the cloth, as it was -27.7
  [PASS] CB2 kite, mail, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB2 kite, mail, walk: a calf -1.6 cm through the cloth, as it was -2.5
  [PASS] CB2 kite, mail, run: a calf 2.0 cm through the cloth, as it was -5.6
  [PASS] CB2 kite, mail, back: a calf -2.2 cm through the cloth, as it was -5.9
  [PASS] CB2 kite, mail, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB2 kite, mail, sag: a calf -12.0 cm through the cloth, as it was -20.7
  [FAIL] CB1 kite, mail, roll_ahead: at most 144 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.7 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm
  [PASS] CB2 kite, mail, roll_ahead: a calf -5.7 cm through the cloth, as it was -7.7
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 16.1 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 16.1 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.1 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [PASS] CB2 kite, mail, roll_left: a calf 3.1 cm through the cloth, as it was 3.6
  [PASS] CB2 round, short woman, guard: a calf -18.3 cm through the cloth, as it was -21.1
  [PASS] CB2 round, short woman, ease: a calf -15.7 cm through the cloth, as it was -16.6
  [PASS] CB2 round, short woman, walk: a calf -9.2 cm through the cloth, as it was 4.6
  [PASS] CB2 round, short woman, run: a calf 0.2 cm through the cloth, as it was -3.1
  [FAIL] CB2 round, short woman, back: a calf 7.5 cm through the cloth, as it was 2.4
  [PASS] CB2 round, short woman, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB2 round, short woman, sag: a calf -18.2 cm through the cloth, as it was -21.9
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 10.0 cm
  [PASS] CB2 round, short woman, roll_back: a calf 6.6 cm through the cloth, as it was 10.0
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```

**test_cloak_falls [--fixed-fps 60]** @ 7d94d2f1 (rc=1, 62 s)
```
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
```

test_cloak_falls [--fixed-fps 60] @ 7d94d2f1, lines asked for:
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

test_cloak_statures [--fixed-fps 60] @ 7d94d2f1, lines asked for:
```
(none printed)
```

**test_cloak_under_board (once more) [--fixed-fps 60]** @ 7d94d2f1 (rc=1, 229 s)
```
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.2 cm (tick 31); a calf 14.6 cm through the cloth below it; the board gave 0.00 to 0.02 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm
  [FAIL] CB1 kite, mail, roll_ahead: at most 145 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.7 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 161 cells, 12.8 cm, calf -8.1 cm
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 15.7 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 15.7 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.1 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [FAIL] CB2 round, short woman, back: a calf 6.5 cm through the cloth, as it was 2.4
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 263 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 8.9 cm
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```

test_cloak_under_board (once more) [--fixed-fps 60] @ 7d94d2f1, lines asked for:
```
  [PASS] CB2 heater, guard: a calf -25.4 cm through the cloth, as it was -27.7
  [PASS] CB2 heater, ease: a calf -19.5 cm through the cloth, as it was -20.2
  [PASS] CB2 heater, walk: a calf -2.8 cm through the cloth, as it was -2.5
  [PASS] CB2 heater, run: a calf -1.7 cm through the cloth, as it was -5.5
  [PASS] CB2 heater, back: a calf 0.9 cm through the cloth, as it was -5.9
  [PASS] CB2 heater, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB2 heater, sag: a calf -24.4 cm through the cloth, as it was -20.7
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [PASS] CB2 heater, roll_ahead: a calf -8.7 cm through the cloth, as it was 3.0
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.2 cm (tick 31); a calf 14.6 cm through the cloth below it; the board gave 0.00 to 0.02 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm
  [PASS] CB2 heater, roll_back: a calf 14.6 cm through the cloth, as it was 18.2
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm
  [PASS] CB2 heater, roll_left: a calf 0.8 cm through the cloth, as it was 12.9
  [PASS] CB2 kite, mail, guard: a calf -13.4 cm through the cloth, as it was -27.7
  [PASS] CB2 kite, mail, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB2 kite, mail, walk: a calf -1.6 cm through the cloth, as it was -2.5
  [PASS] CB2 kite, mail, run: a calf 2.0 cm through the cloth, as it was -5.5
  [PASS] CB2 kite, mail, back: a calf -2.2 cm through the cloth, as it was -5.9
  [PASS] CB2 kite, mail, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB2 kite, mail, sag: a calf -11.4 cm through the cloth, as it was -24.9
  [FAIL] CB1 kite, mail, roll_ahead: at most 145 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.7 cm through the cloth below it; the board gave 0.00 to 0.06 rad; as it was 161 cells, 12.8 cm, calf -8.1 cm
  [PASS] CB2 kite, mail, roll_ahead: a calf -5.7 cm through the cloth, as it was -8.1
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 15.7 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 15.7 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.1 cm through the cloth below it; the board gave 0.00 to 0.04 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [PASS] CB2 kite, mail, roll_left: a calf 3.1 cm through the cloth, as it was 3.6
  [PASS] CB2 round, short woman, guard: a calf -18.6 cm through the cloth, as it was -21.1
  [PASS] CB2 round, short woman, ease: a calf -15.7 cm through the cloth, as it was -16.6
  [PASS] CB2 round, short woman, walk: a calf -9.2 cm through the cloth, as it was 4.5
  [PASS] CB2 round, short woman, run: a calf 0.2 cm through the cloth, as it was -3.1
  [FAIL] CB2 round, short woman, back: a calf 6.5 cm through the cloth, as it was 2.4
  [PASS] CB2 round, short woman, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB2 round, short woman, sag: a calf -18.6 cm through the cloth, as it was -21.4
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 263 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 8.9 cm
  [PASS] CB2 round, short woman, roll_back: a calf 6.6 cm through the cloth, as it was 8.9
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```

**test_cloak_falls (once more) [--fixed-fps 60]** @ 7d94d2f1 (rc=1, 62 s)
```
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
```

test_cloak_falls (once more) [--fixed-fps 60] @ 7d94d2f1, lines asked for:
```
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [PASS] CF7 cloak, trot: it slants 30.0 degrees, its last link 10.3 more than its first; the hem swings 101 mm
  [PASS] CF7 cloak, run: it slants 38.4 degrees, its last link 13.9 more than its first; the hem swings 107 mm
  [PASS] CF7 cloak: from shoulder to hem it slants 17 degrees at a walk, 30 at a trot, 38 at a run
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [PASS] CF7 mail+cloak, trot: it slants 30.0 degrees, its last link 10.4 more than its first; the hem swings 101 mm
  [PASS] CF7 mail+cloak, run: it slants 38.4 degrees, its last link 13.9 more than its first; the hem swings 107 mm
  [PASS] CF7 mail+cloak: from shoulder to hem it slants 17 degrees at a walk, 30 at a trot, 38 at a run
```
