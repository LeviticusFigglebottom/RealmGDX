# Result 0101_104610_motion-croup3-p4_gt8 (FINAL, 11:02 UTC, by GT8)
- branch: claude/prod-motion-croup-p4@053d3d8a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_cloak_rider | PASS | 0 | 43 | 0 | 0 |
| test_cloak_statures | PASS | 0 | 87 | 0 | 0 |
| test_cloak_under_board | **FAIL** | 1 | 379 | 0 | 0 |
| test_gear_on_back | PASS | 0 | 60 | 0 | 0 |
| test_roll_cloak | PASS | 0 | 64 | 0 | 0 |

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

**test_cloak_statures** (rc=0, 87 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] CS0 grown: a near body, and a cloak on it (28 voxels tall)
  [PASS] CS5 grown, walking, planted: 2.87 voxels
  [PASS] CS4 grown, standing: 1.6 degrees between two links at most, hanging at 6 5 5; planted 21.4
  [PASS] CS4 grown, walking: 4.0 degrees between two links at most, hanging at 8 12 14; planted 40.1
  [PASS] CS4 grown, running: 14.0 degrees between two links at most, hanging at 28 37 51; planted 54.4
  [PASS] CS4 grown, sitting: 12.6 degrees between two links at most, hanging at 10 10 2; planted 12.5
  [PASS] CS4 grown, walking, planted: 40.1
  [PASS] CS0 woman: a near body, and a cloak on it (26 voxels tall)
  [PASS] CS5 woman, walking, planted: 2.02 voxels
  [PASS] CS4 woman, standing: 2.9 degrees between two links at most, hanging at 6 5 8; planted 24.2
  [PASS] CS4 woman, walking: 3.5 degrees between two links at most, hanging at 8 12 11; planted 36.6
  [PASS] CS4 woman, running: 13.0 degrees between two links at most, hanging at 26 39 49; planted 56.1
  [PASS] CS4 woman, sitting: 13.3 degrees between two links at most, hanging at 11 11 2; planted 12.8
  [PASS] CS4 woman, walking, planted: 36.6
  [PASS] CS0 boy: a near body, and a cloak on it (22 voxels tall)
  [PASS] CS5 boy, walking, planted: 3.01 voxels
  [PASS] CS4 boy, standing: 8.8 degrees between two links at most, hanging at 8 8 2; planted 15.4
  [PASS] CS4 boy, walking: 10.5 degrees between two links at most, hanging at 10 10 2; planted 43.0
  [PASS] CS4 boy, running: 12.3 degrees between two links at most, hanging at 29 41 51; planted 55.8
  [PASS] CS4 boy, sitting: 11.7 degrees between two links at most, hanging at 11 11 0; planted 13.1
  [PASS] CS4 boy, walking, planted: 43.0
  [PASS] CS0 girl: a near body, and a cloak on it (22 voxels tall)
  [PASS] CS5 girl, walking, planted: 3.00 voxels
  [PASS] CS4 girl, standing: 8.8 degrees between two links at most, hanging at 8 8 2; planted 15.4
  [PASS] CS4 girl, walking: 10.5 degrees between two links at most, hanging at 10 10 2; planted 42.9
  [PASS] CS4 girl, running: 12.3 degrees between two links at most, hanging at 29 41 51; planted 55.9
  [PASS] CS4 girl, sitting: 11.7 degrees between two links at most, hanging at 11 11 0; planted 13.1
  [PASS] CS4 girl, walking, planted: 42.9
  [PASS] CS0 girl2: a near body, and a cloak on it (20 voxels tall)
  [PASS] CS5 girl2, walking, planted: 2.35 voxels
  [PASS] CS4 girl2, standing: 13.7 degrees between two links at most, hanging at 12 11 3; planted 15.7
  [PASS] CS4 girl2, walking: 11.8 degrees between two links at most, hanging at 9 10 3; planted 41.7
  [PASS] CS4 girl2, running: 13.2 degrees between two links at most, hanging at 10 11 3; planted 54.9
  [PASS] CS4 girl2, sitting: 12.4 degrees between two links at most, hanging at 12 12 1; planted 14.9
  [PASS] CS4 girl2, walking, planted: 41.7
  [PASS] CS0 dress: a near body, and a cloak on it (28 voxels tall)
  [PASS] CS5 dress, walking, planted: 2.29 voxels
  [PASS] CS4 dress, standing: 3.0 degrees between two links at most, hanging at 6 5 8; planted 23.6
  [PASS] CS4 dress, walking: 3.6 degrees between two links at most, hanging at 8 12 11; planted 37.0
  [PASS] CS4 dress, running: 14.0 degrees between two links at most, hanging at 28 37 51; planted 55.1
  [PASS] CS4 dress, sitting: 13.0 degrees between two links at most, hanging at 11 11 2; planted 12.6
  [PASS] CS4 dress, walking, planted: 37.0
  [PASS] CS0 robe: a near body, and a cloak on it (28 voxels tall)
  [PASS] CS5 robe, walking, planted: 2.29 voxels
  [PASS] CS4 robe, standing: 3.0 degrees between two links at most, hanging at 6 5 8; planted 23.6
  [PASS] CS4 robe, walking: 3.6 degrees between two links at most, hanging at 8 12 11; planted 37.0
  [PASS] CS4 robe, running: 14.0 degrees between two links at most, hanging at 28 37 51; planted 55.1
  [PASS] CS4 robe, sitting: 13.0 degrees between two links at most, hanging at 11 11 2; planted 12.6
  [PASS] CS4 robe, walking, planted: 37.0
  [PASS] CS0 old: a near body, and a cloak on it (25 voxels tall)
  [PASS] CS5 old, walking, planted: 2.60 voxels
  [PASS] CS4 old, standing: 2.7 degrees between two links at most, hanging at 7 5 8; planted 22.7
  [PASS] CS4 old, walking: 2.5 degrees between two links at most, hanging at 9 11 12; planted 40.6
  [PASS] CS4 old, running: 12.8 degrees between two links at most, hanging at 28 41 47; planted 55.0
  [PASS] CS4 old, sitting: 13.1 degrees between two links at most, hanging at 11 11 2; planted 12.2
  [PASS] CS4 old, walking, planted: 40.6
  [PASS] CS1 grown, standing: out 0.002 at the hips, 0.004 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 grown, standing: the drawn legs and clothes come through the cloak by -0.61 voxels
  [PASS] CS2 grown, standing: short of a leg by -202.2 mm
  [PASS] CS1 grown, walking: out 0.064 at the hips, 0.105 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 grown, walking: the drawn legs and clothes come through the cloak by -0.28 voxels
  [PASS] CS2 grown, walking: short of a leg by -114.6 mm
  [PASS] CS1 woman, standing: out 0.002 at the hips, 0.003 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.6/0.3, 0.5: 0.3/0.3, 0.6: 0.5/-144.0, 0.7: -0.8/1.1, 0.8: 0.6/-1.0, 0.9: -0.2/-0.6, 1.0: 0.6/2.3, 1.1: 0.7/2.1, 1.2: 0.8/-144.0, 1.3: 0.9/-144.0, 1.4: 1.1/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 woman (long skirt), standing: the drawn legs and clothes come through the cloak by -0.78 voxels
  [PASS] CS2 woman, standing: short of a leg by -196.1 mm
  [PASS] CS1 woman, walking: out 0.051 at the hips, 0.084 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.8/1.0, 0.5: 1.5/0.9, 0.6: 2.3/1.7, 0.7: 3.5/2.8, 0.8: 4.3/3.6, 0.9: 5.5/2.3, 1.0: 6.4/2.3, 1.1: 5.3/2.1, 1.2: 0.8/-144.0, 1.3: 0.9/-144.0, 1.4: 1.1/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 woman (long skirt), walking: the drawn legs and clothes come through the cloak by -0.14 voxels
  [PASS] CS2 woman, walking: short of a leg by -88.1 mm
  [PASS] CS1 boy, standing: out 0.002 at the hips, 0.003 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/0.2, 0.4: 0.4/0.3, 0.5: -0.3/-144.0, 0.6: 0.8/1.0, 0.7: 0.8/-0.3, 0.8: 0.8/0.4, 0.9: 1.1/-144.0, 1.0: 1.2/-144.0, 1.1: 1.3/-144.0, 1.2: 1.4/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 boy, standing: the drawn legs and clothes come through the cloak by -0.54 voxels
  [PASS] CS2 boy, standing: short of a leg by -171.6 mm
  [PASS] CS1 boy, walking: out 0.075 at the hips, 0.124 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 1.0/1.1, 0.5: 2.0/1.7, 0.6: 3.2/2.6, 0.7: 4.8/4.2, 0.8: 5.2/3.1, 0.9: 3.2/-144.0, 1.0: 1.2/-144.0, 1.1: 1.3/-144.0, 1.2: 1.4/-144.0, 1.3: 1.3/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 boy, walking: the drawn legs and clothes come through the cloak by -0.35 voxels
  [PASS] CS2 boy, walking: short of a leg by -27.4 mm
  [PASS] CS1 girl, standing: out 0.002 at the hips, 0.003 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.3/0.2, 0.4: 0.3/0.3, 0.5: 0.3/-144.0, 0.6: 0.7/1.0, 0.7: 0.3/-0.3, 0.8: 0.7/0.4, 0.9: 0.9/-144.0, 1.0: 1.1/-144.0, 1.1: 1.3/-144.0, 1.2: 1.5/-144.0, 1.3: 1.6/-144.0, 1.4: 1.8/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 girl (long skirt), standing: the drawn legs and clothes come through the cloak by -0.70 voxels
  [PASS] CS2 girl, standing: short of a leg by -171.4 mm
  [PASS] CS1 girl, walking: out 0.075 at the hips, 0.124 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.5/-144.0, 0.4: 0.9/1.1, 0.5: 2.0/1.6, 0.6: 3.2/2.6, 0.7: 4.8/4.2, 0.8: 5.2/2.7, 0.9: 3.2/-144.0, 1.0: 1.1/-144.0, 1.1: 1.3/-144.0, 1.2: 1.5/-144.0, 1.3: 1.6/-144.0, 1.4: 1.8/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 girl (long skirt), walking: the drawn legs and clothes come through the cloak by -0.39 voxels
  [PASS] CS2 girl, walking: short of a leg by -27.3 mm
  [PASS] CS1 girl2, standing: out 0.006 at the hips, 0.000 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/0.3, 0.4: -0.0/-144.0, 0.5: 0.5/1.0, 0.6: 0.7/-0.3, 0.7: 0.7/0.1, 0.8: 1.1/-144.0, 0.9: 1.3/-144.0, 1.0: 1.4/-144.0, 1.1: 1.4/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 girl2, standing: the drawn legs and clothes come through the cloak by -0.69 voxels
  [PASS] CS2 girl2, standing: short of a leg by -87.5 mm
  [PASS] CS1 girl2, walking: out 0.078 at the hips, 0.129 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/0.8, 0.4: 1.9/1.5, 0.5: 2.9/2.2, 0.6: 4.4/3.7, 0.7: 4.4/2.1, 0.8: 1.1/-144.0, 0.9: 1.3/-144.0, 1.0: 1.4/-144.0, 1.1: 1.4/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 girl2, walking: the drawn legs and clothes come through the cloak by -0.01 voxels
  [PASS] CS2 girl2, walking: short of a leg by -22.2 mm
  [PASS] CS1 dress, standing: out 0.002 at the hips, 0.003 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.6/-144.0, 0.5: 0.6/0.3, 0.6: 0.0/-144.0, 0.7: 0.2/1.1, 0.8: 0.6/1.0, 0.9: 0.7/-0.5, 1.0: -0.0/2.2, 1.1: 0.7/2.4, 1.2: 0.7/-144.0, 1.3: 0.9/-144.0, 1.4: 1.0/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 dress (long skirt), standing: the drawn legs and clothes come through the cloak by -0.78 voxels
  [PASS] CS2 dress, standing: short of a leg by -206.5 mm
  [PASS] CS1 dress, walking: out 0.053 at the hips, 0.088 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.6/-144.0, 0.5: 1.3/1.1, 0.6: 2.0/1.8, 0.7: 3.1/2.7, 0.8: 4.1/3.1, 0.9: 4.9/4.0, 1.0: 6.6/2.2, 1.1: 6.9/2.4, 1.2: 5.1/-144.0, 1.3: 0.9/-144.0, 1.4: 1.0/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 dress (long skirt), walking: the drawn legs and clothes come through the cloak by -0.12 voxels
  [PASS] CS2 dress, walking: short of a leg by -96.3 mm
  [PASS] CS1 robe, standing: out 0.002 at the hips, 0.003 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.6/-144.0, 0.5: 0.6/0.3, 0.6: 0.0/-144.0, 0.7: 0.4/1.1, 0.8: 0.7/1.0, 0.9: 0.7/-0.5, 1.0: 0.2/2.2, 1.1: 0.7/2.4, 1.2: 0.7/-144.0, 1.3: 0.9/-144.0, 1.4: 1.0/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 robe (long skirt), standing: the drawn legs and clothes come through the cloak by -0.78 voxels
  [PASS] CS2 robe, standing: short of a leg by -206.5 mm
  [PASS] CS1 robe, walking: out 0.053 at the hips, 0.088 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.6/-144.0, 0.5: 1.3/1.1, 0.6: 2.0/1.8, 0.7: 3.1/2.7, 0.8: 4.1/3.1, 0.9: 4.9/4.0, 1.0: 6.6/2.2, 1.1: 6.9/2.4, 1.2: 5.1/-144.0, 1.3: 0.9/-144.0, 1.4: 1.0/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 robe (long skirt), walking: the drawn legs and clothes come through the cloak by -0.12 voxels
  [PASS] CS2 robe, walking: short of a leg by -96.2 mm
  [PASS] CS1 old, standing: out 0.002 at the hips, 0.004 at the hem, of his height (the grown man 0.002, 0.004); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 0.7/0.3, 0.5: 0.7/-144.0, 0.6: 0.5/1.0, 0.7: 0.7/0.9, 0.8: 0.7/-0.6, 0.9: 0.8/0.9, 1.0: 0.8/2.2, 1.1: 1.0/-144.0, 1.2: 1.2/-144.0, 1.3: 1.3/-144.0, 1.4: 1.3/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.8/-144.0, 0.4: 0.7/-144.0, 0.5: 0.5/0.4, 0.6: 0.8/0.4, 0.7: 0.9/-144.0, 0.8: 0.5/1.1, 0.9: 0.8/-1.0, 1.0: 0.7/1.1, 1.1: 0.9/2.3, 1.2: 1.0/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 old, standing: the drawn legs and clothes come through the cloak by -0.60 voxels
  [PASS] CS2 old, standing: short of a leg by -190.9 mm
  [PASS] CS1 old, walking: out 0.060 at the hips, 0.100 at the hem, of his height (the grown man 0.064, 0.105); m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.6/-144.0, 0.4: 1.2/1.0, 0.5: 1.7/1.5, 0.6: 2.6/2.2, 0.7: 3.7/2.5, 0.8: 4.6/4.0, 0.9: 6.1/3.8, 1.0: 6.0/2.1, 1.1: 3.4/-144.0, 1.2: 1.2/-144.0, 1.3: 1.3/-144.0, 1.4: 1.3/-144.0; the grown man: m below the hinge: voxels behind it as drawn/as reckoned  0.3: 0.9/-144.0, 0.4: 0.7/-144.0, 0.5: 1.3/1.2, 0.6: 2.0/1.8, 0.7: 2.9/2.7, 0.8: 4.1/2.9, 0.9: 4.9/3.8, 1.0: 6.4/4.6, 1.1: 6.9/2.3, 1.2: 5.2/-144.0, 1.3: 1.2/-144.0, 1.4: 1.4/-144.0
  [PASS] CS5 old, walking: the drawn legs and clothes come through the cloak by -0.18 voxels
  [PASS] CS2 old, walking: short of a leg by -95.8 mm
  [PASS] CS6 a shield and a bow on his back: legs and clothes come through by -0.57 voxels standing, -0.10 walking
  [PASS] CS6 a shield and a bow on his back, planted: legs and clothes come through by -0.59 voxels standing, 0.13 walking
  [PASS] CS3 boy planted: [(0.126515, 0.149349, -0.37159), (0.164336, 0.236062, -0.279609)]
  [PASS] CS3 girl planted: [(0.126719, 0.149709, -0.371591), (0.164495, 0.236149, -0.279605)]
  [PASS] CS3 girl2 planted: [(0.158559, 0.2025, -0.385117), (0.193261, 0.261645, -0.291588)]
CLOAK STATURES: 109 of 109
```

**test_cloak_under_board** (rc=1, 379 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] CB0 heater: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 heater, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 4 cells, 0.8 cm, calf -27.7 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, guard: a calf -inf cm through the cloth, as it was -27.7
  [PASS] CB1 heater, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -20.2 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 heater, walk: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -6.2 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 5 cells, 1.6 cm, calf -2.5 cm; of the gown 0 cells at most, 0.0 on the mean (were 3, 0.3)
  [PASS] CB2 heater, walk: a calf -6.2 cm through the cloth, as it was -2.5
  [PASS] CB1 heater, run: at most 1 cells of cloth before the shield, 6.7 cm (tick 5); a calf -3.7 cm through the cloth below it; the board gave 0.05 to 0.12 rad; as it was 3 cells, 1.7 cm, calf -5.5 cm; of the gown 2 cells at most, 0.2 on the mean (were 1, 0.0)
  [PASS] CB2 heater, run: a calf -3.7 cm through the cloth, as it was -5.5
  [PASS] CB1 heater, back: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -16.7 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 5 cells, 1.7 cm, calf -5.9 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, back: a calf -16.7 cm through the cloth, as it was -5.9
  [PASS] CB1 heater, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -inf cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 heater, sag: at most 1 cells of cloth before the shield, 3.2 cm (tick 6); a calf -27.1 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 5 cells, 1.7 cm, calf -24.9 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 heater, sag: a calf -27.1 cm through the cloth, as it was -24.9
  [FAIL] CB1 heater, roll_ahead: at most 201 cells of cloth before the shield, 16.3 cm (tick 16); a calf -13.1 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 8 cells, 9.7 cm, calf 3.0 cm; of the gown 6 cells at most, 0.3 on the mean (were 10, 0.6)
  [PASS] CB2 heater, roll_ahead: a calf -13.1 cm through the cloth, as it was 3.0
  [FAIL] CB1 heater, roll_back: at most 43 cells of cloth before the shield, 11.1 cm (tick 31); a calf 12.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 39 cells, 14.7 cm, calf 18.2 cm; of the gown 17 cells at most, 0.6 on the mean (were 19, 0.7)
  [PASS] CB2 heater, roll_back: a calf 12.2 cm through the cloth, as it was 18.2
  [FAIL] CB1 heater, roll_left: at most 23 cells of cloth before the shield, 7.7 cm (tick 17); a calf -4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 22 cells, 7.3 cm, calf 12.9 cm; of the gown 20 cells at most, 0.6 on the mean (were 17, 1.0)
  [PASS] CB2 heater, roll_left: a calf -4.9 cm through the cloth, as it was 12.9
  [PASS] PLANT as it was: 5 cells before the shield in the sag, 8 in the roll
  [PASS] CB0 kite, mail: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 kite, mail, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -34.2 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 12 cells, 8.6 cm, calf -28.1 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, guard: a calf -34.2 cm through the cloth, as it was -28.1
  [PASS] CB1 kite, mail, ease: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -19.4 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.4 cm, calf -20.2 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, ease: a calf -19.4 cm through the cloth, as it was -20.2
  [PASS] CB1 kite, mail, walk: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -6.9 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 17 cells, 8.9 cm, calf -2.6 cm; of the gown 0 cells at most, 0.0 on the mean (were 6, 0.6)
  [PASS] CB2 kite, mail, walk: a calf -6.9 cm through the cloth, as it was -2.6
  [PASS] CB1 kite, mail, run: at most 1 cells of cloth before the shield, 6.7 cm (tick 16); a calf 2.0 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 62 cells, 9.2 cm, calf -5.5 cm; of the gown 6 cells at most, 0.4 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, run: a calf 2.0 cm through the cloth, as it was -5.5
  [PASS] CB1 kite, mail, back: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -10.4 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 22 cells, 8.6 cm, calf -5.9 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, back: a calf -10.4 cm through the cloth, as it was -5.9
  [PASS] CB1 kite, mail, crouch: at most 1 cells of cloth before the shield, 4.3 cm (tick 0); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 4.2 cm, calf -inf cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 kite, mail, sag: at most 2 cells of cloth before the shield, 5.4 cm (tick 16); a calf -27.1 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 12 cells, 9.0 cm, calf -20.7 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 kite, mail, sag: a calf -27.1 cm through the cloth, as it was -20.7
  [FAIL] CB1 kite, mail, roll_ahead: at most 143 cells of cloth before the shield, 14.8 cm (tick 17); a calf -14.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 161 cells, 12.8 cm, calf -7.7 cm; of the gown 7 cells at most, 0.2 on the mean (were 13, 0.5)
  [PASS] CB2 kite, mail, roll_ahead: a calf -14.8 cm through the cloth, as it was -7.7
  [FAIL] CB1 kite, mail, roll_back: at most 126 cells of cloth before the shield, 17.9 cm (tick 14); a calf 9.3 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 158 cells, 19.1 cm, calf 8.1 cm; of the gown 20 cells at most, 0.6 on the mean (were 19, 0.5)
  [PASS] CB2 kite, mail, roll_back: a calf 9.3 cm through the cloth, as it was 8.1
  [FAIL] CB1 kite, mail, roll_left: at most 152 cells of cloth before the shield, 14.6 cm (tick 18); a calf -2.8 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 140 cells, 13.8 cm, calf 3.6 cm; of the gown 18 cells at most, 0.6 on the mean (were 16, 0.6)
  [PASS] CB2 kite, mail, roll_left: a calf -2.8 cm through the cloth, as it was 3.6
  [PASS] CB0 round, short woman: a near body, a cloak, the shield at 'shield_back'
  [PASS] CB1 round, short woman, guard: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -40.7 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 1 cells, 0.5 cm, calf -21.1 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 round, short woman, guard: a calf -40.7 cm through the cloth, as it was -21.1
  [PASS] CB1 round, short woman, ease: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -15.7 cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 0 cells, 0.0 cm, calf -16.6 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 round, short woman, ease: a calf -15.7 cm through the cloth, as it was -16.6
  [PASS] CB1 round, short woman, walk: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -12.6 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 4 cells, 1.2 cm, calf 4.5 cm; of the gown 0 cells at most, 0.0 on the mean (were 11, 1.6)
  [PASS] CB2 round, short woman, walk: a calf -12.6 cm through the cloth, as it was 4.5
  [PASS] CB1 round, short woman, run: at most 1 cells of cloth before the shield, 6.4 cm (tick 9); a calf 0.4 cm through the cloth below it; the board gave 0.07 to 0.16 rad; as it was 2 cells, 0.8 cm, calf -3.1 cm; of the gown 6 cells at most, 0.4 on the mean (were 2, 0.1)
  [PASS] CB2 round, short woman, run: a calf 0.4 cm through the cloth, as it was -3.1
  [PASS] CB1 round, short woman, back: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -23.8 cm through the cloth below it; the board gave 0.16 to 0.16 rad; as it was 4 cells, 1.5 cm, calf 2.4 cm; of the gown 0 cells at most, 0.0 on the mean (were 5, 0.3)
  [PASS] CB2 round, short woman, back: a calf -23.8 cm through the cloth, as it was 2.4
  [PASS] CB1 round, short woman, crouch: at most 0 cells of cloth before the shield, 0.0 cm (tick -1); a calf -inf cm through the cloth below it; the board gave 0.00 to 0.00 rad; as it was 1 cells, 5.1 cm, calf -inf cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 round, short woman, crouch: a calf -inf cm through the cloth, as it was -inf
  [PASS] CB1 round, short woman, sag: at most 1 cells of cloth before the shield, 3.2 cm (tick 10); a calf -23.6 cm through the cloth below it; the board gave 0.06 to 0.16 rad; as it was 4 cells, 1.3 cm, calf -21.9 cm; of the gown 0 cells at most, 0.0 on the mean (were 0, 0.0)
  [PASS] CB2 round, short woman, sag: a calf -23.6 cm through the cloth, as it was -21.9
  [FAIL] CB1 round, short woman, roll_ahead: at most 234 cells of cloth before the shield, 21.4 cm (tick 17); a calf 11.2 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 229 cells, 18.5 cm, calf -6.8 cm; of the gown 11 cells at most, 0.7 on the mean (were 7, 0.1)
  [FAIL] CB2 round, short woman, roll_ahead: a calf 11.2 cm through the cloth, as it was -6.8
  [FAIL] CB1 round, short woman, roll_back: at most 258 cells of cloth before the shield, 28.2 cm (tick 15); a calf 4.9 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 217 cells, 22.1 cm, calf 8.9 cm; of the gown 21 cells at most, 0.6 on the mean (were 13, 0.3)
  [PASS] CB2 round, short woman, roll_back: a calf 4.9 cm through the cloth, as it was 8.9
  [FAIL] CB1 round, short woman, roll_left: at most 7 cells of cloth before the shield, 11.1 cm (tick 18); a calf 27.5 cm through the cloth below it; the board gave 0.00 to 0.16 rad; as it was 5 cells, 1.9 cm, calf 8.4 cm; of the gown 17 cells at most, 1.0 on the mean (were 8, 0.3)
  [FAIL] CB2 round, short woman, roll_left: a calf 27.5 cm through the cloth, as it was 8.4
CLOAK_UNDER_BOARD_SUMMARY: passed=53 failed=11
```

**test_gear_on_back** (rc=0, 60 s)
```
```

**test_roll_cloak** (rc=0, 64 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

       ahead: { &"over": -0.11332762956619, &"at": 0.28333333333333, &"under": 0.00596964687109, &"seen": 34, &"late": 0.01666666666667, &"hangs": 0.10333333333333 }
       back: { &"over": -0.0819189620018, &"at": 0.2, &"under": 0.00017582207918, &"seen": 34, &"late": 0.01666666666667, &"hangs": 0.07 }
       left: { &"over": -0.04367696046829, &"at": 0.28333333333333, &"under": 0.00017576247454, &"seen": 34, &"late": 0.01666666666667, &"hangs": 0.10333333333333 }
       ahead as it was: { &"over": 0.73208896875381, &"at": 0.15, &"under": -0.7360604596138, &"seen": 34, &"late": 0.0, &"hangs": 0.12 }
       back as it was: { &"over": 0.71709303617477, &"at": 0.33333333333333, &"under": -0.75820632696152, &"seen": 34, &"late": 0.0, &"hangs": 0.10333333333333 }
       left as it was: { &"over": 0.73894952297211, &"at": 0.16666666666667, &"under": -0.76313741922379, &"seen": 34, &"late": 0.0, &"hangs": 0.02 }
  [PASS] RC1 ahead: the hem at most -0.11 m over the highest of him (at 0.28 s), 0.01 m over the floor at the lowest, 34 ticks
  [PASS] RC2 ahead: it goes round him 0.02 s after he goes over, and hangs 0.10 s after the roll
  [PASS] RC1 back: the hem at most -0.08 m over the highest of him (at 0.20 s), 0.00 m over the floor at the lowest, 34 ticks
  [PASS] RC2 back: it goes round him 0.02 s after he goes over, and hangs 0.07 s after the roll
  [PASS] RC1 left: the hem at most -0.04 m over the highest of him (at 0.28 s), 0.00 m over the floor at the lowest, 34 ticks
  [PASS] RC2 left: it goes round him 0.02 s after he goes over, and hangs 0.10 s after the roll
  [PASS] PLANT as it was, going back: 0.72 m over him
  [PASS] RC3 no breath: his hips go down 0.28 m by 0.08 s, half a second on -0.012 m, no roll
ROLL_CLOAK_SUMMARY: passed=8 failed=0
```

**Taken by GT8, 10:47 UTC: test_cloak_rider, test_cloak_under_board, test_roll_cloak, test_cloak_statures, test_gear_on_back.** What is not named here is free.

**GT8's five on 053d3d8a: cloak_rider, cloak_statures, roll_cloak and gear_on_back green; under_board 53 of 64.** Its 11 red rows are all rolls (nine CB1, two CB2), as the request foretold. Beside 0101_054401_motion-cloak13 (13 red here): `CB2 kite, mail, roll_back` (calf 16.1 cm, now 9.3) and `CB2 round, short woman, back` (7.5 cm) are green now, nothing is newly red, and no calf lies deeper than it did there (heater roll_back 14.8 to 12.2; kite roll_left 3.1 to -2.8; short woman roll_left still 27.5). The cloth before the shield has not changed (201 to 258 cells in the worst rolls). Under_board prints no CF7 row in this run.

