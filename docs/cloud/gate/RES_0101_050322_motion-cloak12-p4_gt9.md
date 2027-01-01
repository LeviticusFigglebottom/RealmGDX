# Result 0101_050322_motion-cloak12-p4_gt9 (part, 3 to come, by GT9)
- branch: claude/prod-motion-board-p4 @ 91a5118e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 0 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 05:07 UTC: test_cloak_rider, test_cloak_under_board, test_every_script_loads, test_gear_on_back, test_roll_cloak, test_shoulder_closed.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_rider [--fixed-fps 60] | 91a5118e | pass | 42 | 3.4 | 0 |
| test_every_script_loads | 91a5118e | pass | 128 | 3.5 | 0 |
| test_roll_cloak [--fixed-fps 60] | 91a5118e | pass | 42 | 3.6 | 0 |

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
