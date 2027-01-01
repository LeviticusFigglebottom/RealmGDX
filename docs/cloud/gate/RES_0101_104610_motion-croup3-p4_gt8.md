# Result 0101_104610_motion-croup3-p4_gt8 (part, 4 to come, 10:54 UTC, by GT8)
- branch: claude/prod-motion-croup-p4@053d3d8a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_cloak_rider | PASS | 0 | 43 | 0 | 0 |

**test_cloak_rider** (rc=0, 43 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

       halt: { &"laid": true, &"top": 0.15538066377242, &"breaks": 1.21362347801526, &"hem": 0.60328305996954, &"swing": 0.00936610996723, &"seen": 120, &"jump": 0.00015354156494, &"into": 0.0, &"over": 0.02000079154968, &"v": 0.0, &"where": "", &"flutter": 0.03141796588898 }
       walk: { &"laid": true, &"top": 0.20090735654036, &"breaks": 1.11973862051964, &"hem": 0.62326799606284, &"swing": 0.01438170671463, &"seen": 120, &"jump": 0.00235849618912, &"into": 0.0, &"over": 0.02018926143646, &"v": 1.69999999999999, &"where": "", &"flutter": 0.06395959854126 }
       trot: { &"laid": true, &"top": 0.37171155015628, &"breaks": 0.71729735458891, &"hem": 0.63351076281009, &"swing": 0.05501634627581, &"seen": 120, &"jump": 0.00762936100364, &"into": 0.0, &"over": 0.02000162601471, &"v": 6.4, &"where": "", &"flutter": 0.57939755916595 }
       canter: { &"laid": true, &"top": 0.46076337794463, &"breaks": 0.74703099032243, &"hem": 0.69725512480363, &"swing": 0.06033444404602, &"seen": 120, &"jump": 0.00877305492759, &"into": 0.0, &"over": 0.07735297679901, &"v": 8.2, &"where": "", &"flutter": 0.45506608486176 }
       gallop: { &"laid": true, &"top": 0.97319414764643, &"breaks": 0.44606129514674, &"hem": 0.86529843558868, &"swing": 0.03370630741119, &"seen": 120, &"jump": 0.00765386223793, &"into": 0.0, &"over": 0.40636942386627, &"v": 10.8, &"where": "", &"flutter": 0.56326735019684 }
       halt as it was: { &"laid": true, &"top": 0.48678405707081, &"breaks": 0.29840412139893, &"hem": 0.36189737903575, &"swing": 0.01776805520058, &"seen": 120, &"jump": 0.00060473382473, &"into": 0.28147103786468, &"over": -0.2713470697403, &"v": 0.0, &"where": "his hips 1.87 over the ground, the hem 0.52 behind her middle at 1.33; links [0.48204171657562, 0.48207008838654, 0.18208898603916]", &"flutter": 0.00658971071243 }
       walk as it was: { &"laid": true, &"top": 0.50977263922493, &"breaks": 0.29903474872311, &"hem": 0.38187993864218, &"swing": 0.01742719113827, &"seen": 120, &"jump": 0.00172705948353, &"into": 0.27540316581726, &"over": -0.26500024795532, &"v": 1.69999999999999, &"where": "his hips 1.86 over the ground, the hem 0.53 behind her middle at 1.32; links [0.49624910950661, 0.4981235563755, 0.20002256333828]", &"flutter": 0.00396901369095 }
       trot as it was: { &"laid": true, &"top": 0.60670576741298, &"breaks": 0.29519804691275, &"hem": 0.4652580074966, &"swing": 0.05878730118275, &"seen": 120, &"jump": 0.00754949077964, &"into": 0.23567130565643, &"over": -0.09496273994446, &"v": 6.4, &"where": "his hips 1.84 over the ground, the hem 0.58 behind her middle at 1.35; links [0.58900994062424, 0.59598338603973, 0.30293601751328]", &"flutter": 0.01945003867149 }
       canter as it was: { &"laid": true, &"top": 0.53800067901611, &"breaks": 0.29562767619888, &"hem": 0.40738694891334, &"swing": 0.04765591025352, &"seen": 120, &"jump": 0.00739174336195, &"into": 0.28418185710907, &"over": -0.1837028503418, &"v": 8.2, &"where": "his hips 1.87 over the ground, the hem 0.51 behind her middle at 1.35; links [0.51940882205963, 0.51940882205963, 0.21940882503986]", &"flutter": 0.01558399200439 }
       gallop as it was: { &"laid": true, &"top": 0.96624743839105, &"breaks": 0.20648028726379, &"hem": 0.74647870461146, &"swing": 0.02566200494766, &"seen": 120, &"jump": 0.01695764064789, &"into": 0.03020980358124, &"over": 0.11548945903778, &"v": 10.8, &"where": "his hips 1.91 over the ground, the hem 0.45 behind her middle at 1.63; links [0.95964485406876, 0.95964485406876, 0.74917787313461]", &"flutter": 0.07874961197376 }
  [PASS] CR0 the cloak was laid in 120 and 120 ticks
  [PASS] CR1 halt: its upper half 0.16 rad from the plumb line
  [PASS] CR1 trot: its upper half 0.37 rad from the plumb line
  [PASS] CR2 trot: the hem swings 0.055 m, at most 0.008 m in a tick
  [PASS] CR5 trot: from its first link to its last it bends by 0.72 rad; as it was 0.30
  [PASS] CR6 gallop: it bends to and fro by 0.56 rad; as it was 0.08
  [PASS] CR3 gallop: the hem 0.87 m out, 0.63 at the trot; its upper half 0.97 and 0.37 rad
  [PASS] CR4 halt: the hem 0.000 m into her croup at most
  [PASS] CR4 trot: the hem 0.000 m into her croup at most
  [PASS] CR4 canter: the hem 0.000 m into her croup at most
  [PASS] CR4 gallop: the hem 0.000 m into her croup at most
  [PASS] CR7 halt: the hem 0.020 m over her croup at most
  [PASS] CR7 walk: the hem 0.020 m over her croup at most
  [PASS] CR7 trot: the hem 0.020 m over her croup at most
  [PASS] PLANT as it was it neither streams nor lies on her
CLOAK_RIDER_SUMMARY: passed=15 failed=0
```

**Taken by GT8, 10:47 UTC: test_cloak_rider, test_cloak_under_board, test_roll_cloak, test_cloak_statures, test_gear_on_back.** What is not named here is free.

