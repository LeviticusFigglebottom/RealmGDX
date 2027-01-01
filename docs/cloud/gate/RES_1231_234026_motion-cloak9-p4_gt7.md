# RES 1231_234026_motion-cloak9-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 06:48 UTC. claude/prod-motion-board-p4 5aae8f20a. **Taken by GT7, 23:41 UTC: test_roll_cloak, test_cloak_under_board, test_cloak_rider, test_cloak_falls, test_cloak_statures, test_shoulder_closed, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Lines asked for

`test_roll_cloak`, every line:
```
       ahead: { &"over": -0.11344242811203, &"at": 0.28333333333333, &"under": 0.00366670593619, &"seen": 34, &"late": 0.01666666666667, &"hangs": 0.12 }
       back: { &"over": -0.08181226968765, &"at": 0.2, &"under": 0.00017576247454, &"seen": 34, &"late": 0.01666666666667, &"hangs": 0.10333333333333 }
       left: { &"over": -0.04369806051254, &"at": 0.28333333333333, &"under": 0.00017576247454, &"seen": 34, &"late": 0.01666666666667, &"hangs": 0.02 }
       ahead as it was: { &"over": 0.73627810239792, &"at": 0.15, &"under": -0.75187011480331, &"seen": 34, &"late": 0.0, &"hangs": 0.13666666666667 }
       back as it was: { &"over": 0.72155468225479, &"at": 0.33333333333333, &"under": -0.75858422040939, &"seen": 34, &"late": 0.0, &"hangs": 0.12 }
       left as it was: { &"over": 0.74320749998093, &"at": 0.15, &"under": -0.76878472089767, &"seen": 34, &"late": 0.0, &"hangs": 0.03666666666667 }
  [PASS] RC1 ahead: the hem at most -0.11 m over the highest of him (at 0.28 s), 0.00 m over the floor at the lowest, 34 ticks
  [PASS] RC2 ahead: it goes round him 0.02 s after he goes over, and hangs 0.12 s after the roll
  [PASS] RC1 back: the hem at most -0.08 m over the highest of him (at 0.20 s), 0.00 m over the floor at the lowest, 34 ticks
  [PASS] RC2 back: it goes round him 0.02 s after he goes over, and hangs 0.10 s after the roll
  [PASS] RC1 left: the hem at most -0.04 m over the highest of him (at 0.28 s), 0.00 m over the floor at the lowest, 34 ticks
  [PASS] RC2 left: it goes round him 0.02 s after he goes over, and hangs 0.02 s after the roll
  [PASS] PLANT as it was, going back: 0.72 m over him
  [PASS] RC3 no breath: his hips go down 0.28 m by 0.08 s, half a second on -0.012 m, no roll
ROLL_CLOAK_SUMMARY: passed=8 failed=0
```

`test_cloak_under_board`, every line:
```
  [PASS] CB0 heater: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 heater, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -11.4 cm through the cloth below it; as it was 4 cells, 0.8 cm, calf -27.9 cm
  [PASS] CB2 heater, guard: a calf -11.4 cm through the cloth, as it was -27.9
  [PASS] CB1 heater, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -20.6 cm through the cloth below it; as it was 0 cells, 0.0 cm, calf -20.1 cm
  [PASS] CB2 heater, ease: a calf -20.6 cm through the cloth, as it was -20.1
  [PASS] CB1 heater, walk: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf 6.3 cm through the cloth below it; as it was 5 cells, 1.6 cm, calf -2.5 cm
  [FAIL] CB2 heater, walk: a calf 6.3 cm through the cloth, as it was -2.5
  [PASS] CB1 heater, run: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf 7.6 cm through the cloth below it; as it was 3 cells, 1.7 cm, calf -5.5 cm
  [FAIL] CB2 heater, run: a calf 7.6 cm through the cloth, as it was -5.5
  [PASS] CB1 heater, back: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf 1.7 cm through the cloth below it; as it was 5 cells, 1.7 cm, calf -6.0 cm
  [PASS] CB2 heater, back: a calf 1.7 cm through the cloth, as it was -6.0
  [PASS] CB1 heater, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; as it was 0 cells, 0.0 cm, calf -inf cm
  [PASS] CB2 heater, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 heater, sag: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -10.9 cm through the cloth below it; as it was 5 cells, 1.7 cm, calf -24.9 cm
  [PASS] CB2 heater, sag: a calf -10.9 cm through the cloth, as it was -24.9
  [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -5.4 cm through the cloth below it; as it was 8 cells, 9.7 cm, calf 2.7 cm
  [PASS] CB2 heater, roll_ahead: a calf -5.4 cm through the cloth, as it was 2.7
  [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 18.1 cm through the cloth below it; as it was 41 cells, 14.7 cm, calf 19.1 cm
  [PASS] CB2 heater, roll_back: a calf 18.1 cm through the cloth, as it was 19.1
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 3.2 cm through the cloth below it; as it was 22 cells, 7.3 cm, calf 12.2 cm
  [PASS] CB2 heater, roll_left: a calf 3.2 cm through the cloth, as it was 12.2
  [PASS] PLANT as it was: 5 cells before the shield in the sag, 8 in the roll
  [PASS] CB0 kite, mail: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 kite, mail, guard: at most 1 cells of cloth before the shield, 4.9 cm (tick 0); a calf -11.6 cm through the cloth below it; as it was 12 cells, 8.6 cm, calf -28.1 cm
  [PASS] CB2 kite, mail, guard: a calf -11.6 cm through the cloth, as it was -28.1
  [PASS] CB1 kite, mail, ease: at most 1 cells of cloth before the shield, 4.5 cm (tick 0); a calf -20.6 cm through the cloth below it; as it was 1 cells, 4.4 cm, calf -20.1 cm
  [PASS] CB2 kite, mail, ease: a calf -20.6 cm through the cloth, as it was -20.1
  [PASS] CB1 kite, mail, walk: at most 1 cells of cloth before the shield, 5.2 cm (tick 0); a calf 6.2 cm through the cloth below it; as it was 17 cells, 8.9 cm, calf -2.5 cm
  [FAIL] CB2 kite, mail, walk: a calf 6.2 cm through the cloth, as it was -2.5
  [PASS] CB1 kite, mail, run: at most 1 cells of cloth before the shield, 5.5 cm (tick 0); a calf 7.6 cm through the cloth below it; as it was 62 cells, 9.2 cm, calf -5.5 cm
  [FAIL] CB2 kite, mail, run: a calf 7.6 cm through the cloth, as it was -5.5
  [PASS] CB1 kite, mail, back: at most 1 cells of cloth before the shield, 4.8 cm (tick 0); a calf 1.7 cm through the cloth below it; as it was 22 cells, 8.6 cm, calf -6.0 cm
  [PASS] CB2 kite, mail, back: a calf 1.7 cm through the cloth, as it was -6.0
  [PASS] CB1 kite, mail, crouch: at most 1 cells of cloth before the shield, 4.2 cm (tick 0); a calf -inf cm through the cloth below it; as it was 1 cells, 4.2 cm, calf -inf cm
  [PASS] CB2 kite, mail, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 kite, mail, sag: at most 1 cells of cloth before the shield, 5.3 cm (tick 0); a calf -10.4 cm through the cloth below it; as it was 12 cells, 9.0 cm, calf -20.7 cm
  [PASS] CB2 kite, mail, sag: a calf -10.4 cm through the cloth, as it was -20.7
  [FAIL] CB1 kite, mail, roll_ahead: at most 144 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.4 cm through the cloth below it; as it was 161 cells, 12.8 cm, calf -6.5 cm
  [PASS] CB2 kite, mail, roll_ahead: a calf -5.4 cm through the cloth, as it was -6.5
  [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 18.1 cm through the cloth below it; as it was 158 cells, 19.1 cm, calf 8.1 cm
  [FAIL] CB2 kite, mail, roll_back: a calf 18.1 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.3 cm through the cloth below it; as it was 140 cells, 13.8 cm, calf 3.6 cm
  [PASS] CB2 kite, mail, roll_left: a calf 3.3 cm through the cloth, as it was 3.6
  [PASS] CB0 round, short woman: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 round, short woman, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -13.5 cm through the cloth below it; as it was 1 cells, 0.5 cm, calf -21.1 cm
  [PASS] CB2 round, short woman, guard: a calf -13.5 cm through the cloth, as it was -21.1
  [PASS] CB1 round, short woman, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -17.4 cm through the cloth below it; as it was 0 cells, 0.0 cm, calf -16.6 cm
  [PASS] CB2 round, short woman, ease: a calf -17.4 cm through the cloth, as it was -16.6
  [PASS] CB1 round, short woman, walk: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf 14.1 cm through the cloth below it; as it was 3 cells, 1.2 cm, calf 4.5 cm
  [FAIL] CB2 round, short woman, walk: a calf 14.1 cm through the cloth, as it was 4.5
  [PASS] CB1 round, short woman, run: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf 8.4 cm through the cloth below it; as it was 2 cells, 0.8 cm, calf -3.9 cm
  [FAIL] CB2 round, short woman, run: a calf 8.4 cm through the cloth, as it was -3.9
  [PASS] CB1 round, short woman, back: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf 9.7 cm through the cloth below it; as it was 4 cells, 1.5 cm, calf 2.9 cm
  [FAIL] CB2 round, short woman, back: a calf 9.7 cm through the cloth, as it was 2.9
  [PASS] CB1 round, short woman, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; as it was 1 cells, 5.2 cm, calf -inf cm
  [PASS] CB2 round, short woman, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 round, short woman, sag: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -11.6 cm through the cloth below it; as it was 4 cells, 1.3 cm, calf -21.9 cm
  [PASS] CB2 round, short woman, sag: a calf -11.6 cm through the cloth, as it was -21.9
  [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 18.1 cm through the cloth below it; as it was 229 cells, 18.5 cm, calf -6.8 cm
  [FAIL] CB2 round, short woman, roll_ahead: a calf 18.1 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 7.3 cm through the cloth below it; as it was 217 cells, 22.1 cm, calf 8.9 cm
  [PASS] CB2 round, short woman, roll_back: a calf 7.3 cm through the cloth, as it was 8.9
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.2 cm through the cloth below it; as it was 5 cells, 1.9 cm, calf 8.0 cm
  [FAIL] CB2 round, short woman, roll_left: a calf 27.2 cm through the cloth, as it was 8.0
CLOAK_UNDER_BOARD_SUMMARY: passed=45 failed=19
```

`test_cloak_rider`, every line:
```
       halt: { &"laid": true, &"top": 0.10904439538717, &"breaks": 0.00027934530384, &"hem": 0.02429997411867, &"swing": 0.00027167797089, &"seen": 120, &"jump": 0.00000911392272, &"into": 0.41020545959473, &"v": 0.0, &"where": "his hips 1.75 over the ground, the hem 0.22 behind her middle at 1.13; links [0.10904439538717, 0.10909525305033, 0.10909448564053]", &"flutter": 0.00044959413935 }
       trot: { &"laid": true, &"top": 0.36325361753503, &"breaks": 0.35929006785154, &"hem": 0.40156357437372, &"swing": 0.04278853535652, &"seen": 120, &"jump": 0.00770801305771, &"into": 0.35737738609314, &"v": 6.4, &"where": "his hips 1.67 over the ground, the hem 0.57 behind her middle at 1.18; links [0.36264988780022, 0.52225172519684, 0.68218374252319]", &"flutter": 0.11076286435127 }
       canter: { &"laid": true, &"top": 0.46918187116583, &"breaks": 0.37635508999228, &"hem": 0.48980706334114, &"swing": 0.05544608831406, &"seen": 120, &"jump": 0.01026257872581, &"into": 0.28856620788574, &"v": 8.2, &"where": "his hips 1.68 over the ground, the hem 0.65 behind her middle at 1.25; links [0.4781993329525, 0.63595503568649, 0.79305732250214]", &"flutter": 0.14189428091049 }
       gallop: { &"laid": true, &"top": 0.54988921880722, &"breaks": 0.3844566680491, &"hem": 0.55082370489836, &"swing": 0.04093593358994, &"seen": 120, &"jump": 0.00895148515701, &"into": 0.25723383426666, &"v": 10.8, &"where": "his hips 1.67 over the ground, the hem 0.70 behind her middle at 1.28; links [0.54977196455002, 0.70975863933563, 0.86975169181824]", &"flutter": 0.14595097303391 }
       halt as it was: { &"laid": false, &"top": 0.0, &"breaks": 0.0, &"hem": 0.0, &"swing": -inf, &"seen": 0, &"jump": 0.0, &"into": 0.0, &"v": 0.0, &"where": "", &"flutter": -inf }
       trot as it was: { &"laid": false, &"top": 0.0, &"breaks": 0.0, &"hem": 0.0, &"swing": -inf, &"seen": 0, &"jump": 0.0, &"into": 0.0, &"v": 6.4, &"where": "", &"flutter": -inf }
       canter as it was: { &"laid": false, &"top": 0.0, &"breaks": 0.0, &"hem": 0.0, &"swing": -inf, &"seen": 0, &"jump": 0.0, &"into": 0.0, &"v": 8.2, &"where": "", &"flutter": -inf }
       gallop as it was: { &"laid": false, &"top": 0.0, &"breaks": 0.0, &"hem": 0.0, &"swing": -inf, &"seen": 0, &"jump": 0.0, &"into": 0.0, &"v": 10.8, &"where": "", &"flutter": -inf }
  [PASS] CR0 the cloak was laid in 120 and 120 ticks
  [PASS] CR1 halt: its upper half 0.11 rad from the plumb line
  [PASS] CR1 trot: its upper half 0.36 rad from the plumb line
  [PASS] CR2 trot: the hem swings 0.043 m, at most 0.008 m in a tick
  [PASS] CR5 trot: from its first link to its last it bends by 0.36 rad; as it was 0.00
  [FAIL] CR6 gallop: it bends to and fro by 0.15 rad; as it was -inf
  [FAIL] CR3 gallop: the hem 0.55 m out, 0.40 at the trot; its upper half 0.55 and 0.36 rad
  [FAIL] CR4 halt: the hem 0.410 m into her croup at most
  [FAIL] CR4 trot: the hem 0.357 m into her croup at most
  [FAIL] CR4 canter: the hem 0.289 m into her croup at most
  [FAIL] CR4 gallop: the hem 0.257 m into her croup at most
  [PASS] PLANT as it was it neither streams nor lies on her
CLOAK_RIDER_SUMMARY: passed=6 failed=6
```

## Red
- `test_cloak_falls` rc 1, 48 s, 0 SCRIPT ERROR, peak 3481 MB, 2 beside at start
    - [FAIL] CF1 cloak, walk, phase 2: 28 mm in a frame, 0 times back; from 196 mm out it begins to fall after 0.07 s, hangs after 0.23 s, 24 mm out, and swings out again by 4 mm; it is 0.96 m long, pushed 0.95 m down, 0.25 out (0.26 rad), slant 0.04, links [0.26290172338486, 0.26895594596863, 0.26895594596863]
    - [FAIL] CF7 cloak, walk: it slants 17 degrees, its last link 2 more than its first; the hem swings 105 mm
    - [FAIL] CF8 cloak, from a walk: from 128 mm out it begins to fall after 0.07 s, hangs after 0.20 s, 7 mm out, and swings out again by 1 mm
    - [FAIL] CF1 mail+cloak, walk, phase 2: 28 mm in a frame, 0 times back; from 196 mm out it begins to fall after 0.07 s, hangs after 0.23 s, 24 mm out, and swings out again by 4 mm; it is 0.96 m long, pushed 0.95 m down, 0.25 out (0.26 rad), slant 0.04, links [0.26290172338486, 0.26895594596863, 0.26895594596863]
    - [FAIL] CF7 mail+cloak, walk: it slants 17 degrees, its last link 2 more than its first; the hem swings 105 mm
    - [FAIL] CF8 mail+cloak, from a walk: from 128 mm out it begins to fall after 0.07 s, hangs after 0.20 s, 7 mm out, and swings out again by 1 mm
- `test_cloak_under_board` rc 1, 171 s, 0 SCRIPT ERROR, peak 3509 MB, 2 beside at start
    - [FAIL] CB2 heater, walk: a calf 6.3 cm through the cloth, as it was -2.5
    - [FAIL] CB2 heater, run: a calf 7.6 cm through the cloth, as it was -5.5
    - [FAIL] CB1 heater, roll_ahead: at most 205 cells of cloth before the shield, 16.6 cm (tick 16); a calf -5.4 cm through the cloth below it; as it was 8 cells, 9.7 cm, calf 2.7 cm
    - [FAIL] CB1 heater, roll_back: at most 42 cells of cloth before the shield, 11.1 cm (tick 31); a calf 18.1 cm through the cloth below it; as it was 41 cells, 14.7 cm, calf 19.1 cm
    - [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf 3.2 cm through the cloth below it; as it was 22 cells, 7.3 cm, calf 12.2 cm
    - [FAIL] CB2 kite, mail, walk: a calf 6.2 cm through the cloth, as it was -2.5
    - [FAIL] CB2 kite, mail, run: a calf 7.6 cm through the cloth, as it was -5.5
    - [FAIL] CB1 kite, mail, roll_ahead: at most 144 cells of cloth before the shield, 14.8 cm (tick 17); a calf -5.4 cm through the cloth below it; as it was 161 cells, 12.8 cm, calf -6.5 cm
    - [FAIL] CB1 kite, mail, roll_back: at most 127 cells of cloth before the shield, 18.4 cm (tick 14); a calf 18.1 cm through the cloth below it; as it was 158 cells, 19.1 cm, calf 8.1 cm
    - [FAIL] CB2 kite, mail, roll_back: a calf 18.1 cm through the cloth, as it was 8.1
    - [FAIL] CB1 kite, mail, roll_left: at most 151 cells of cloth before the shield, 14.6 cm (tick 18); a calf 3.3 cm through the cloth below it; as it was 140 cells, 13.8 cm, calf 3.6 cm
    - [FAIL] CB2 round, short woman, walk: a calf 14.1 cm through the cloth, as it was 4.5
    - [FAIL] CB2 round, short woman, run: a calf 8.4 cm through the cloth, as it was -3.9
    - [FAIL] CB2 round, short woman, back: a calf 9.7 cm through the cloth, as it was 2.9
    - [FAIL] CB1 round, short woman, roll_ahead: at most 238 cells of cloth before the shield, 21.5 cm (tick 17); a calf 18.1 cm through the cloth below it; as it was 229 cells, 18.5 cm, calf -6.8 cm
    - [FAIL] CB2 round, short woman, roll_ahead: a calf 18.1 cm through the cloth, as it was -6.8
    - [FAIL] CB1 round, short woman, roll_back: at most 262 cells of cloth before the shield, 28.1 cm (tick 15); a calf 7.3 cm through the cloth below it; as it was 217 cells, 22.1 cm, calf 8.9 cm
    - [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.2 cm through the cloth below it; as it was 5 cells, 1.9 cm, calf 8.0 cm
    - [FAIL] CB2 round, short woman, roll_left: a calf 27.2 cm through the cloth, as it was 8.0
- `test_cloak_rider` rc 1, 34 s, 0 SCRIPT ERROR, peak 3400 MB, 2 beside at start
    - [FAIL] CR6 gallop: it bends to and fro by 0.15 rad; as it was -inf
    - [FAIL] CR3 gallop: the hem 0.55 m out, 0.40 at the trot; its upper half 0.55 and 0.36 rad
    - [FAIL] CR4 halt: the hem 0.410 m into her croup at most
    - [FAIL] CR4 trot: the hem 0.357 m into her croup at most
    - [FAIL] CR4 canter: the hem 0.289 m into her croup at most
    - [FAIL] CR4 gallop: the hem 0.257 m into her croup at most

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_roll_cloak | 5aae8f20a | pass | 40 | 3.5 | 0 |
| test_cloak_statures | 5aae8f20a | pass | 70 | 3.6 | 0 |
| test_every_script_loads | 5aae8f20a | pass | 111 | 3.4 | 0 |
| test_shoulder_closed | 5aae8f20a | pass | 337 | 3.6 | 0 |
