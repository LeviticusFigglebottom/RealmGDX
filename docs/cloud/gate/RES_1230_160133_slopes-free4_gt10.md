# Result 1230_160133_slopes-free4_gt10 (complete, by GT10)
- branch: claude/prod-slopes-falls @ 867459ee; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 3 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 16:07 UTC: test_work_free, test_falls_footing, test_plant_bodies, test_slip_out, test_ledge.** What is not named here is free. 

- **Green:** test_slip_out, test_ledge.
- **test_plant_bodies, three rows, the same to the letter in two runs:** PB1 serac and serac_tall (0.15 and 0.22 m past what is drawn), PB6 hoodoo from side 0, PB6 planted. The planted row is known (GT7, 29 December); is hoodoo yours?
- **test_work_free, six rows:** WF1 he gets out of 4 of 9 notches, a townsman of 7 of 9; WF2 the cleft with the lip at 7 m; WF3 in crypt, barrow and sewer the walk came against a wall 0 times, so these three rows measured nothing.
- **test_falls_footing FF1:** 2 of 62,800 places hold a man, (-69.0, 11.2, -174.5) and (-66.5, 2.4, -163.75).
- test_work_free was repeated: the same lines to the letter. test_falls_footing was not: these reds are geometry, not chance.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_work_free [--fixed-fps 60] | 867459ee | **FAIL** rc=1 | 670 | 5.1 | 0 |
| test_falls_footing | 867459ee | **FAIL** rc=1 | 732 | 5.2 | 0 |
| test_plant_bodies [--fixed-fps 60] | 867459ee | **FAIL** rc=1 | 678 | 3.2 | 0 |
| test_slip_out [--fixed-fps 60] | 867459ee | pass | 227 | 3.2 | 0 |
| test_ledge | 867459ee | pass | 84 | 3.4 | 0 |
| test_plant_bodies (once more) [--fixed-fps 60] | 867459ee | **FAIL** rc=1 | 766 | 3.2 | 0 |
| test_work_free (once more) [--fixed-fps 60] | 867459ee | **FAIL** rc=1 | 752 | 5.2 | 0 |

**test_work_free [--fixed-fps 60]** @ 867459ee (rc=1, 670 s)
```
FAIL WF1 a player gets out of 4 of 9 notches [8.89585113525391, 0.31512469053268, 1.63654470443726, 8.50235939025879, 0.31532192230225, 0.71605324745178, 8.49465560913086, 0.31523513793945, 0.71631997823715]; planted, without it 6 of them hold him
FAIL WF1 a townsman gets out of 7 of 9 notches [8.89585113525391, 8.48994827270508, 1.63654470443726, 8.50235939025879, 8.48995399475098, 0.71605324745178, 8.49465560913086, 8.48994445800781, 0.71501737833023]; planted, without it 3 of them hold him
FAIL WF2 a townsman stays in the cleft whose lip is 7 m up [11.0926647186279, 11.6760787963867, 0.71621042490005], highest [6.47423553466797, 7.43079376220703, 0.0]; without it [11.0926647186279, 11.6760787963867, 0.71621042490005]
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
test_work_free: 6 FAILED
```

**test_falls_footing** @ 867459ee (rc=1, 732 s)
```
FAIL-LIST (-69.0, 11.21971, -174.5) [(0.13, 0.22, 0.01) on floor false, hangs 0.0 s, way [(-67.90929, 11.45692, -175.4737)]] [(0.08, 0.12, -0.01) on floor false, hangs 0.1 s, way []] [(0.06, 0.13, -0.03) on floor false, hangs 0.5 s, way []] [(0.06, 0.13, -0.03) on floor false, hangs 0.4 s, way []] [(0.07, 0.14, -0.02) on floor false, hangs 0.5 s, way []] [(0.08, 0.13, 0.0) on floor false, hangs 0.5 s, way []] [(-0.43, 0.34, -0.32) on floor false, hangs 0.4 s, way []] [(-0.43, 0.36, -0.32) on floor false, hangs 0.4 s, way []]
FAIL-LIST (-66.5, 2.377387, -163.75) [(0.11, 0.17, 0.07) on floor false, hangs 0.4 s, way []] [(0.23, 0.34, 0.03) on floor false, hangs 0.0 s, way [(-65.20657, 2.547387, -164.245)]] [(0.23, 0.34, 0.03) on floor false, hangs 0.0 s, way [(-65.20657, 2.547387, -164.245)]] [(0.23, 0.34, 0.03) on floor false, hangs 0.0 s, way [(-65.20657, 2.547387, -164.245)]] [(0.23, 0.34, 0.03) on floor false, hangs 0.0 s, way [(-65.20657, 2.547387, -164.245)]] [(0.23, 0.34, 0.03) on floor false, hangs 0.0 s, way [(-65.20657, 2.547387, -164.245)]] [(0.04, 0.15, 0.04) on floor false, hangs 0.3 s, way []] [(0.23, 0.34, 0.03) on floor false, hangs 0.0 s, way [(-65.20657, 2.547387, -164.245)]]
FAIL-LIST (-60.25, 7.230211, -152.25) [(0.24, 0.5, 0.0) on floor false, hangs 0.2 s, way []] [(0.04, 0.72, 0.46) on floor false, hangs 0.0 s, way [(-60.29773, 7.981102, -151.7023)]] [(-0.12, 0.31, -0.14) on floor false, hangs 0.0 s, way [(-60.36877, 7.540738, -152.1118)]] [(-0.16, 0.28, -0.14) on floor false, hangs 0.0 s, way [(-60.40928, 7.512572, -152.1093)]] [(-0.16, 0.27, 0.35) on floor false, hangs 0.0 s, way [(-60.41175, 7.50898, -151.6506)]] [(-0.16, 0.1, 0.64) on floor false, hangs 0.1 s, way []] [(-0.12, 0.13, 0.66) on floor false, hangs 0.1 s, way []] [(0.04, 0.7, 0.04) on floor false, hangs 0.0 s, way [(-60.29783, 7.956858, -152.2978)]]
FAIL-LIST (-60.0, 7.376039, -152.25) [(0.41, 0.74, 0.0) on floor false, hangs 0.4 s, way []] [(-0.18, 0.57, 0.43) on floor false, hangs 0.0 s, way [(-60.29783, 7.975793, -151.7022)]] [(-0.31, 0.21, -0.14) on floor false, hangs 0.0 s, way [(-60.41874, 7.590876, -152.1346)]] [(-0.41, 0.05, 0.09) on floor false, hangs 0.1 s, way []] [(-0.41, 0.12, 0.3) on floor false, hangs 0.0 s, way [(-60.41175, 7.500885, -151.6503)]] [(-0.41, 0.04, 0.41) on floor false, hangs 0.1 s, way []] [(-0.3, -0.02, 0.66) on floor false, hangs 0.0 s, way []] [(-0.17, 0.54, 0.08) on floor false, hangs 0.0 s, way [(-60.29783, 7.953852, -152.2978)]]
FAIL-LIST (-59.75, 7.499414, -152.25) [(0.16, 0.62, 0.0) on floor false, hangs 0.4 s, way []] [(0.06, 0.38, -0.08) on floor false, hangs 0.1 s, way []] [(-0.6, 0.27, -0.16) on floor false, hangs 0.3 s, way []] [(-0.66, -0.08, 0.09) on floor false, hangs 0.1 s, way []] [(-0.66, -0.11, 0.3) on floor false, hangs 0.1 s, way []] [(-0.66, -0.09, 0.41) on floor false, hangs 0.1 s, way []] [(-0.6, 0.23, 0.66) on floor false, hangs 0.1 s, way []] [(-0.39, 0.41, 0.11) on floor false, hangs 0.0 s, way [(-60.29783, 7.953228, -152.2978)]]
FAIL FF1 2 of 62800 places round the falls hold a man [(-69.0, 11.21971, -174.5), (-66.5, 2.377387, -163.75)] (35 looked into); planted, a pit: 9 of 9
test_falls_footing: 1 FAILED
```

**test_plant_bodies [--fixed-fps 60]** @ 867459ee (rc=1, 678 s)
```
FAIL PB1 no body reaches more than 0.15 m past what is drawn solid: ["serac 0.15", "serac_tall 0.22"]
FAIL PB6 of 192 walks at them none ends held fast: ["hoodoo from side 0"] (only with a jump: [])
FAIL PB6 planted: one shut in is seen to be held (5)
PLANT BODIES FAIL, 3 fails
```

**test_plant_bodies (once more) [--fixed-fps 60]** @ 867459ee (rc=1, 766 s)
```
FAIL PB1 no body reaches more than 0.15 m past what is drawn solid: ["serac 0.15", "serac_tall 0.22"]
FAIL PB6 of 192 walks at them none ends held fast: ["hoodoo from side 0"] (only with a jump: [])
FAIL PB6 planted: one shut in is seen to be held (5)
PLANT BODIES FAIL, 3 fails
```

**test_work_free (once more) [--fixed-fps 60]** @ 867459ee (rc=1, 752 s)
```
FAIL WF1 a player gets out of 4 of 9 notches [8.89585113525391, 0.31512469053268, 1.63654470443726, 8.50235939025879, 0.31532192230225, 0.71605324745178, 8.49465560913086, 0.31523513793945, 0.71631997823715]; planted, without it 6 of them hold him
FAIL WF1 a townsman gets out of 7 of 9 notches [8.89585113525391, 8.48994827270508, 1.63654470443726, 8.50235939025879, 8.48995399475098, 0.71605324745178, 8.49465560913086, 8.48994445800781, 0.71501737833023]; planted, without it 3 of them hold him
FAIL WF2 a townsman stays in the cleft whose lip is 7 m up [11.0926647186279, 11.6760787963867, 0.71621042490005], highest [6.47423553466797, 7.43079376220703, 0.0]; without it [11.0926647186279, 11.6760787963867, 0.71621042490005]
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
test_work_free: 6 FAILED
```
