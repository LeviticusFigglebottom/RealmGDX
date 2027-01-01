# Result 0101_050322_motion-cloak12-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-motion-board-p4 @ 91a5118e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

1 name(s) not on the branch, not run.

**Taken by GT9, 05:07 UTC: test_cloak_rider, test_cloak_under_board, test_every_script_loads, test_gear_on_back, test_roll_cloak, test_shoulder_closed.** What is not named here is free.

**test_cloak_rider and test_roll_cloak are green.** The rider has the new cloak now (on 8977da1c he still had the figures of cloak4).

**test_cloak_under_board:** better at the walk (against 8977da1c); what is left is mostly the roll. In all red rolls but two the line says "the board gave 0.00 to 0.00 rad": there the shield does not turn with the cloth at all, and the figures of heater and kite are the same as on 8977da1c to the millimetre. So the new give does not act in a roll. Every line is quoted below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_rider [--fixed-fps 60] | 91a5118e | pass | 42 | 3.4 | 0 |
| test_cloak_under_board [--fixed-fps 60] | 91a5118e | **FAIL** rc=1 | 207 | 3.6 | 0 |
| test_every_script_loads | 91a5118e | pass | 128 | 3.5 | 0 |
| test_gear_on_back [--fixed-fps 60] | 91a5118e | **NOT RUN** | 0 |  | 0 |
| test_roll_cloak [--fixed-fps 60] | 91a5118e | pass | 42 | 3.6 | 0 |
| test_shoulder_closed [--fixed-fps 60] | 91a5118e | pass | 397 | 3.7 | 0 |

test_cloak_rider [--fixed-fps 60] @ 91a5118e, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
       halt: { &"laid": true, &"top": 0.15538066377242, &"breaks": 1.41541570723057, &"hem": 0.60949776892861, &"swing": 0.01009990274906, &"seen": 120, &"jump": 0.00016564130783, &"into": 0.0, &"v": 0.0, &"where": "", &"flutter": 0.01957273483276 }
       trot: { &"laid": true, &"top": 0.38480978906155, &"breaks": 1.18598657945792, &"hem": 0.67546862331219, &"swing": 0.03946104645729, &"seen": 120, &"jump": 0.00562542118132, &"into": 0.0, &"v": 6.4, &"where": "", &"flutter": 0.1173323392868 }
       canter: { &"laid": true, &"top": 0.46221030751864, &"breaks": 1.16670072873433, &"hem": 0.71923284990092, &"swing": 0.0250549018383, &"seen": 120, &"jump": 0.00749404728413, &"into": 0.0, &"v": 8.2, &"where": "", &"flutter": 0.13354682922363 }
       gallop: { &"laid": true, &"top": 0.97397232353687, &"breaks": 0.52762719045083, &"hem": 0.8676142791907, &"swing": 0.02950263023376, &"seen": 120, &"jump": 0.00703102350235, &"into": 0.0, &"v": 10.8, &"where": "", &"flutter": 0.47949960827827 }
       halt as it was: { &"laid": true, &"top": 0.48487108324965, &"breaks": 0.29560106794039, &"hem": 0.36113324649632, &"swing": 0.0201760828495, &"seen": 120, &"jump": 0.00093039870262, &"into": 0.20918831825256, &"v": 0.0, &"where": "his hips 1.87 over the ground, the hem 0.52 behind her middle at 1.33; links [0.48342597484589, 0.48342600464821, 0.18342600762844]", &"flutter": 0.03051880002022 }
       trot as it was: { &"laid": true, &"top": 0.6018778493007, &"breaks": 0.29463806574543, &"hem": 0.46151725547388, &"swing": 0.06319967657328, &"seen": 120, &"jump": 0.00742128118873, &"into": 0.19099614620209, &"v": 6.4, &"where": "his hips 1.85 over the ground, the hem 0.53 behind her middle at 1.35; links [0.55198282003403, 0.56085640192032, 0.27113983035088]", &"flutter": 0.01938593387604 }
       canter as it was: { &"laid": true, &"top": 0.53852054153879, &"breaks": 0.29597063437104, &"hem": 0.40768898700674, &"swing": 0.04804103821516, &"seen": 120, &"jump": 0.00722382962704, &"into": 0.21075472831726, &"v": 8.2, &"where": "his hips 1.84 over the ground, the hem 0.44 behind her middle at 1.33; links [0.52375781536102, 0.52965700626373, 0.2354985922575]", &"flutter": 0.01556161046028 }
       gallop as it was: { &"laid": true, &"top": 0.97045548160871, &"breaks": 0.20461564858754, &"hem": 0.74970583543181, &"swing": 0.02666482329369, &"seen": 120, &"jump": 0.02034026384354, &"into": 0.0, &"v": 10.8, &"where": "", &"flutter": 0.1090879291296 }
  [PASS] CR0 the cloak was laid in 120 and 120 ticks
  [PASS] CR1 halt: its upper half 0.16 rad from the plumb line
  [PASS] CR1 trot: its upper half 0.38 rad from the plumb line
  [PASS] CR2 trot: the hem swings 0.039 m, at most 0.006 m in a tick
  [PASS] CR5 trot: from its first link to its last it bends by 1.19 rad; as it was 0.29
  [PASS] CR6 gallop: it bends to and fro by 0.48 rad; as it was 0.11
  [PASS] CR3 gallop: the hem 0.87 m out, 0.68 at the trot; its upper half 0.97 and 0.38 rad
  [PASS] CR4 halt: the hem 0.000 m into her croup at most
  [PASS] CR4 trot: the hem 0.000 m into her croup at most
  [PASS] CR4 canter: the hem 0.000 m into her croup at most
  [PASS] CR4 gallop: the hem 0.000 m into her croup at most
  [PASS] PLANT as it was it neither streams nor lies on her
CLOAK_RIDER_SUMMARY: passed=12 failed=0
```

**test_cloak_under_board [--fixed-fps 60]** @ 91a5118e (rc=1, 207 s)
```
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.9 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 15.3 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm
  [FAIL] CB2 kite, mail, run: a calf 2.1 cm through the cloth, as it was -5.6
  [FAIL] CB1 kite, mail, roll_ahead: at most 145 cells of cloth before the shield, 14.8 cm (tick 17); a calf -2.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 17.3 cm through the cloth below it; the board gave 0.00 to 0.05 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 17.3 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 5.2 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [FAIL] CB2 round, short woman, back: a calf 6.5 cm through the cloth, as it was 2.4
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 12.3 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 12.3 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 10.0 cm
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
```

test_cloak_under_board [--fixed-fps 60] @ 91a5118e, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] CB0 heater: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 heater, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -25.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 4 cells, 0.8 cm, calf -27.7 cm
  [PASS] CB2 heater, guard: a calf -25.4 cm through the cloth, as it was -27.7
  [PASS] CB1 heater, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -20.2 cm
  [PASS] CB2 heater, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 heater, walk: at most 2 cells of cloth before the shield, 5.7 cm (tick 3); a calf -0.6 cm through the cloth below it; the board gave 0.00 to 0.11 rad; as it was 5 cells, 1.6 cm, calf -2.5 cm
  [PASS] CB2 heater, walk: a calf -0.6 cm through the cloth, as it was -2.5
  [PASS] CB1 heater, run: at most 2 cells of cloth before the shield, 5.8 cm (tick 3); a calf -0.6 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 3 cells, 1.8 cm, calf -5.6 cm
  [PASS] CB2 heater, run: a calf -0.6 cm through the cloth, as it was -5.6
  [PASS] CB1 heater, back: at most 2 cells of cloth before the shield, 3.8 cm (tick 78); a calf 1.3 cm through the cloth below it; the board gave 0.00 to 0.03 rad; as it was 5 cells, 1.7 cm, calf -5.9 cm
  [PASS] CB2 heater, back: a calf 1.3 cm through the cloth, as it was -5.9
  [PASS] CB1 heater, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -inf cm
  [PASS] CB2 heater, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 heater, sag: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -24.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.7 cm, calf -23.9 cm
  [PASS] CB2 heater, sag: a calf -24.4 cm through the cloth, as it was -23.9
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -8.9 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm
  [PASS] CB2 heater, roll_ahead: a calf -8.9 cm through the cloth, as it was 3.0
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 15.3 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm
  [PASS] CB2 heater, roll_back: a calf 15.3 cm through the cloth, as it was 18.2
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 0.8 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm
  [PASS] CB2 heater, roll_left: a calf 0.8 cm through the cloth, as it was 12.9
  [PASS] PLANT as it was: 5 cells before the shield in the sag, 8 in the roll
  [PASS] CB0 kite, mail: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 kite, mail, guard: at most 1 cells of cloth before the shield, 4.9 cm (tick 0); a calf -13.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 12 cells, 8.6 cm, calf -28.1 cm
  [PASS] CB2 kite, mail, guard: a calf -13.4 cm through the cloth, as it was -28.1
  [PASS] CB1 kite, mail, ease: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.4 cm, calf -20.2 cm
  [PASS] CB2 kite, mail, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 kite, mail, walk: at most 1 cells of cloth before the shield, 5.7 cm (tick 0); a calf -0.6 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 17 cells, 8.9 cm, calf -2.5 cm
  [PASS] CB2 kite, mail, walk: a calf -0.6 cm through the cloth, as it was -2.5
  [PASS] CB1 kite, mail, run: at most 1 cells of cloth before the shield, 6.7 cm (tick 4); a calf 2.1 cm through the cloth below it; the board gave 0.03 to 0.15 rad; as it was 62 cells, 9.2 cm, calf -5.6 cm
  [FAIL] CB2 kite, mail, run: a calf 2.1 cm through the cloth, as it was -5.6
  [PASS] CB1 kite, mail, back: at most 1 cells of cloth before the shield, 5.3 cm (tick 0); a calf -2.2 cm through the cloth below it; the board gave 0.00 to 0.13 rad; as it was 22 cells, 8.6 cm, calf -5.9 cm
  [PASS] CB2 kite, mail, back: a calf -2.2 cm through the cloth, as it was -5.9
  [PASS] CB1 kite, mail, crouch: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.2 cm, calf -inf cm
  [PASS] CB2 kite, mail, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 kite, mail, sag: at most 1 cells of cloth before the shield, 5.3 cm (tick 0); a calf -11.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 12 cells, 9.0 cm, calf -20.7 cm
  [PASS] CB2 kite, mail, sag: a calf -11.4 cm through the cloth, as it was -20.7
  [FAIL] CB1 kite, mail, roll_ahead: at most 145 cells of cloth before the shield, 14.8 cm (tick 17); a calf -2.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm
  [PASS] CB2 kite, mail, roll_ahead: a calf -2.7 cm through the cloth, as it was -7.7
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 17.3 cm through the cloth below it; the board gave 0.00 to 0.05 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 17.3 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 5.2 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [PASS] CB2 kite, mail, roll_left: a calf 5.2 cm through the cloth, as it was 3.6
  [PASS] CB0 round, short woman: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 round, short woman, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -18.3 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 0.5 cm, calf -21.6 cm
  [PASS] CB2 round, short woman, guard: a calf -18.3 cm through the cloth, as it was -21.6
  [PASS] CB1 round, short woman, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -15.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -16.6 cm
  [PASS] CB2 round, short woman, ease: a calf -15.7 cm through the cloth, as it was -16.6
  [PASS] CB1 round, short woman, walk: at most 1 cells of cloth before the shield, 5.1 cm (tick 0); a calf -8.1 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 3 cells, 1.2 cm, calf 4.5 cm
  [PASS] CB2 round, short woman, walk: a calf -8.1 cm through the cloth, as it was 4.5
  [PASS] CB1 round, short woman, run: at most 1 cells of cloth before the shield, 6.3 cm (tick 2); a calf 0.2 cm through the cloth below it; the board gave 0.05 to 0.16 rad; as it was 2 cells, 0.8 cm, calf -3.9 cm
  [PASS] CB2 round, short woman, run: a calf 0.2 cm through the cloth, as it was -3.9
  [PASS] CB1 round, short woman, back: at most 1 cells of cloth before the shield, 3.3 cm (tick 8); a calf 6.5 cm through the cloth below it; the board gave 0.00 to 0.09 rad; as it was 4 cells, 1.5 cm, calf 2.4 cm
  [FAIL] CB2 round, short woman, back: a calf 6.5 cm through the cloth, as it was 2.4
  [PASS] CB1 round, short woman, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 5.2 cm, calf -inf cm
  [PASS] CB2 round, short woman, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 round, short woman, sag: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -17.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 4 cells, 1.3 cm, calf -21.4 cm
  [PASS] CB2 round, short woman, sag: a calf -17.4 cm through the cloth, as it was -21.4
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 12.3 cm through the cloth below it; the board gave 0.00 to 0.08 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 12.3 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 6.6 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 217 cells, 22.1 cm, calf 10.0 cm
  [PASS] CB2 round, short woman, roll_back: a calf 6.6 cm through the cloth, as it was 10.0
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
CLOAK_UNDER_BOARD_SUMMARY: passed=50 failed=14
```

**test_gear_on_back [--fixed-fps 60]** @ 91a5118e (rc=-2, 0 s)
```
no such suite on this commit
```
