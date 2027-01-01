# Result 0101_001438_motion-cloak10-p4_gt9 (part, 4 to come, by GT9)
- branch: claude/prod-motion-board-p4 @ 8977da1c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 00:18 UTC: test_cloak_under_board, test_cloak_rider, test_cloak_falls, test_roll_cloak, test_cloak_statures, test_every_script_loads.** What is not named here is free.

**test_cloak_rider: this commit's change does not reach the rider here.** The four CR4 figures (hem 0.410, 0.357, 0.289, 0.257 m into her croup) are the same to the millimetre as on cloak4 (GT8) and cloak9 (GT7), before "a rider's lies on her croup". The comparison is empty as well: "as it was" saw 0 ticks at halt, trot and canter, and at the gallop gives the new figures again (0.550 m against 0.551), so CR6 and PLANT compare the cloak with itself. The figure library was the one of this commit's own sources (by their hash). No script error.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_rider [--fixed-fps 60] | 8977da1c | **FAIL** rc=1 | 40 | 3.5 | 0 |
| test_cloak_falls [--fixed-fps 60] | 8977da1c | **FAIL** rc=1 | 52 | 3.6 | 0 |

**test_cloak_rider [--fixed-fps 60]** @ 8977da1c (rc=1, 40 s)
```
  [FAIL] CR6 gallop: it bends to and fro by 0.15 rad; as it was 0.15
  [FAIL] CR3 gallop: the hem 0.55 m out, 0.40 at the trot; its upper half 0.55 and 0.36 rad
  [FAIL] CR4 halt: the hem 0.410 m into her croup at most
  [FAIL] CR4 trot: the hem 0.357 m into her croup at most
  [FAIL] CR4 canter: the hem 0.289 m into her croup at most
  [FAIL] CR4 gallop: the hem 0.257 m into her croup at most
  [FAIL] PLANT as it was it neither streams nor lies on her
```

test_cloak_rider [--fixed-fps 60] @ 8977da1c, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
       halt: { &"laid": true, &"top": 0.10904439538717, &"breaks": 0.00027934530384, &"hem": 0.02429997411867, &"swing": 0.00027167797089, &"seen": 120, &"jump": 0.00000911392272, &"into": 0.41020545959473, &"v": 0.0, &"where": "his hips 1.75 over the ground, the hem 0.22 behind her middle at 1.13; links [0.10904439538717, 0.10909525305033, 0.10909448564053]", &"flutter": 0.00044959413935 }
       trot: { &"laid": true, &"top": 0.36324034258723, &"breaks": 0.35929011801879, &"hem": 0.40155278096596, &"swing": 0.04278418421745, &"seen": 120, &"jump": 0.00770789384842, &"into": 0.35736427307129, &"v": 6.4, &"where": "his hips 1.67 over the ground, the hem 0.57 behind her middle at 1.18; links [0.36263585090637, 0.5222379565239, 0.68216991424561]", &"flutter": 0.11076271533966 }
       canter: { &"laid": true, &"top": 0.46917084033291, &"breaks": 0.37635527526339, &"hem": 0.48979879269997, &"swing": 0.05545860528946, &"seen": 120, &"jump": 0.0102641582489, &"into": 0.28851542472839, &"v": 8.2, &"where": "his hips 1.68 over the ground, the hem 0.65 behind her middle at 1.25; links [0.47819840908051, 0.63595139980316, 0.79305028915405]", &"flutter": 0.14190500974655 }
       gallop: { &"laid": true, &"top": 0.54988921880722, &"breaks": 0.38445667376121, &"hem": 0.55082370489836, &"swing": 0.04093593358994, &"seen": 120, &"jump": 0.00895148515701, &"into": 0.25726256370544, &"v": 10.8, &"where": "his hips 1.67 over the ground, the hem 0.70 behind her middle at 1.28; links [0.54939699172974, 0.70940804481506, 0.86939239501953]", &"flutter": 0.14595100283623 }
       halt as it was: { &"laid": false, &"top": 0.0, &"breaks": 0.0, &"hem": 0.0, &"swing": -inf, &"seen": 0, &"jump": 0.0, &"into": 0.0, &"v": 0.0, &"where": "", &"flutter": -inf }
       trot as it was: { &"laid": false, &"top": 0.0, &"breaks": 0.0, &"hem": 0.0, &"swing": -inf, &"seen": 0, &"jump": 0.0, &"into": 0.0, &"v": 6.4, &"where": "", &"flutter": -inf }
       canter as it was: { &"laid": false, &"top": 0.0, &"breaks": 0.0, &"hem": 0.0, &"swing": -inf, &"seen": 0, &"jump": 0.0, &"into": 0.0, &"v": 8.2, &"where": "", &"flutter": -inf }
       gallop as it was: { &"laid": true, &"top": 0.54964622408152, &"breaks": 0.38106802577774, &"hem": 0.54970035105944, &"swing": 0.04125583171844, &"seen": 120, &"jump": 0.00896960496902, &"into": 0.25741050243378, &"v": 10.8, &"where": "his hips 1.67 over the ground, the hem 0.71 behind her middle at 1.28; links [0.54994982481003, 0.70993679761887, 0.86993217468262]", &"flutter": 0.1457025706768 }
  [PASS] CR0 the cloak was laid in 120 and 120 ticks
  [PASS] CR1 halt: its upper half 0.11 rad from the plumb line
  [PASS] CR1 trot: its upper half 0.36 rad from the plumb line
  [PASS] CR2 trot: the hem swings 0.043 m, at most 0.008 m in a tick
  [PASS] CR5 trot: from its first link to its last it bends by 0.36 rad; as it was 0.00
  [FAIL] CR6 gallop: it bends to and fro by 0.15 rad; as it was 0.15
  [FAIL] CR3 gallop: the hem 0.55 m out, 0.40 at the trot; its upper half 0.55 and 0.36 rad
  [FAIL] CR4 halt: the hem 0.410 m into her croup at most
  [FAIL] CR4 trot: the hem 0.357 m into her croup at most
  [FAIL] CR4 canter: the hem 0.289 m into her croup at most
  [FAIL] CR4 gallop: the hem 0.257 m into her croup at most
  [FAIL] PLANT as it was it neither streams nor lies on her
CLOAK_RIDER_SUMMARY: passed=5 failed=7
```

**test_cloak_falls [--fixed-fps 60]** @ 8977da1c (rc=1, 52 s)
```
  [FAIL] CF1 cloak, walk, phase 2: 28 mm in a frame, 0 times back; from 196 mm out it begins to fall after 0.07 s, hangs after 0.23 s, 24 mm out, and swings out again by 4 mm; it is 0.96 m long, pushed 0.95 m down, 0.25 out (0.26 rad), slant 0.04, links [0.26290172338486, 0.26895594596863, 0.26895594596863]
  [FAIL] CF7 cloak, walk: it slants 17 degrees, its last link 2 more than its first; the hem swings 105 mm
  [FAIL] CF8 cloak, from a walk: from 128 mm out it begins to fall after 0.07 s, hangs after 0.20 s, 7 mm out, and swings out again by 1 mm
  [FAIL] CF1 mail+cloak, walk, phase 2: 28 mm in a frame, 0 times back; from 196 mm out it begins to fall after 0.07 s, hangs after 0.23 s, 24 mm out, and swings out again by 4 mm; it is 0.96 m long, pushed 0.95 m down, 0.25 out (0.26 rad), slant 0.04, links [0.26290172338486, 0.26895594596863, 0.26895594596863]
  [FAIL] CF7 mail+cloak, walk: it slants 17 degrees, its last link 2 more than its first; the hem swings 105 mm
  [FAIL] CF8 mail+cloak, from a walk: from 128 mm out it begins to fall after 0.07 s, hangs after 0.20 s, 7 mm out, and swings out again by 1 mm
```
