# Result 1230_163601_slopes-free5_gt11b (whole, 18:27 UTC, by GT11's second session)
- branch: claude/prod-slopes-falls @ d2952a25bf; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **2 pass, 3 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 16:36 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_ledge | d2952a25bf | pass | 78 | 3.3 | 0 | 0 | 2 |
| test_falls_footing | d2952a25bf | RED | 732 | 5.0 | 0 | 1 | 2 |
| test_plant_bodies | d2952a25bf | RED | 663 | 3.1 | 0 | 0 | 2 |
| test_slip_out | d2952a25bf | pass | 244 | 3.0 | 0 | 0 | 2 |
| test_work_free | d2952a25bf | RED | 718 | 4.9 | 0 | 1 | 2 |
| test_work_free (run 2, beside 1) | d2952a25bf | killed (memory?) | 368 | 4.7 | 0 | 0 | 1 |

### test_falls_footing, run 1: RED (exit 1)
```
FAIL-LIST (-69.0, 11.21971, -174.5) [(0.08, 0.12, 0.0) on floor false, hangs 0.1 s, way []] [(0.08, 0.12, -0.01) on floor false, hangs 0.1 s, way []] [(0.06, 0.13, -0.03) on floor false, hangs 0.5 s, way []] [(0.06, 0.13, -0.03) on floor false, hangs 0.5 s, way []] [(0.08, 0.12, 0.0) on floor false, hangs 0.1 s, way []] [(0.08, 0.12, -0.01) on floor false, hangs 0.1 s, way []] [(0.13, 0.21, 0.01) 
FAIL-LIST (-66.5, 2.377387, -163.75) [(0.11, 0.17, 0.07) on floor false, hangs 0.4 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.3 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.2 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.2 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.2 s, way []] [(0.12, 0.4, -0.32) on floor false, hangs 0.2 s, way []] [(0.04, 0.15, 0.04) o
FAIL-LIST (-60.25, 7.230211, -152.25) [(0.66, 0.35, 0.0) on floor false, hangs 0.0 s, way []] [(0.66, 0.41, -0.16) on floor false, hangs 0.0 s, way []] [(-0.12, 0.18, -0.16) on floor false, hangs 0.0 s, way [(-60.36877, 7.440243, -152.4118), (-60.36877, 7.440243, -152.1118)]] [(-0.16, 0.15, -0.16) on floor false, hangs 0.0 s, way [(-60.40938, 7.411316, -152.4094), (-60.40938, 7.411316, -152.1094)]
FAIL-LIST (-60.0, 7.376039, -152.25) [(0.41, 0.74, 0.0) on floor false, hangs 0.3 s, way []] [(-0.15, 0.46, 0.4) on floor false, hangs 0.0 s, way [(-60.29773, 7.875788, -151.7023)]] [(-0.33, 0.3, -0.1) on floor false, hangs 0.0 s, way [(-60.41874, 7.680481, -152.1346)]] [(-0.41, 0.04, 0.09) on floor false, hangs 0.1 s, way []] [(-0.41, 0.05, 0.3) on floor false, hangs 0.0 s, way [(-60.40937, 7.451
FAIL-LIST (-59.75, 7.499414, -152.25) [(0.16, 0.62, 0.0) on floor false, hangs 0.3 s, way []] [(0.06, 0.38, -0.08) on floor false, hangs 0.1 s, way []] [(-0.6, 0.27, -0.16) on floor false, hangs 0.4 s, way []] [(-0.66, -0.08, 0.09) on floor false, hangs 0.1 s, way []] [(-0.66, -0.11, 0.3) on floor false, hangs 0.1 s, way []] [(-0.66, -0.09, 0.41) on floor false, hangs 0.1 s, way []] [(0.0, 0.6, 0.
FAIL FF1 2 of 62800 places round the falls hold a man [(-69.0, 11.21971, -174.5), (-66.5, 2.377387, -163.75)] (35 looked into); planted, a pit: 9 of 9
test_falls_footing: 1 FAILED
--- last lines
ok   FF3 2310 places on the rock itself; planted, its body gone: 0
test_falls_footing: 1 FAILED
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### test_plant_bodies, run 1: RED (exit 1)
```
FAIL PB1 no body reaches more than 0.15 m past what is drawn solid: ["serac 0.15", "serac_tall 0.22"]
FAIL PB6 of 192 walks at them none ends held fast: ["hoodoo from side 0"] (only with a jump: [])
PLANT BODIES FAIL, 2 fails
--- last lines
ok   PB7 of 96 walks at a prickly pear, each turned another way, 0 end held fast
ok   PB7 planted: without the finer margin 5 do
ok   PB6 planted: one shut in is seen to be held (-1)
PLANT BODIES FAIL, 2 fails
```

### test_work_free, run 1: RED (exit 1)
```
FAIL WF1 a player gets out of 5 of 9 notches [8.89585113525391, 0.31512469053268, 1.48151314258575, 8.50235939025879, 0.31532192230225, 1.79932272434235, 8.49465560913086, 0.31523513793945, 0.71631997823715]; planted, without it 6 of them hold him
FAIL-LIST a player notch 0 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.13 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 1 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.13 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 2 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.13 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 2 way 2: (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.32 way 0 v (0.0, -15.0, -2.5)
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
test_work_free: 4 FAILED
--- last lines
ok   WF3 the falls' cliff: 90 times against its walls, nobody climbs one by it []
test_work_free: 4 FAILED
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### test_work_free, run 2: killed (memory?) (exit -9)
```
FAIL WF1 a player gets out of 5 of 9 notches [8.89585113525391, 0.31512469053268, 1.48151314258575, 8.50235939025879, 0.31532192230225, 1.79932272434235, 8.49465560913086, 0.31523513793945, 0.71631997823715]; planted, without it 6 of them hold him
FAIL-LIST a player notch 0 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.13 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 1 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.13 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 2 way 1: (0.26, -0.16, 0.0) floor 14 wall 0 hangs 0.13 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a player notch 2 way 2: (0.0, -0.78, -0.71) floor 2 wall 1 hangs 0.32 way 0 v (0.0, -15.0, -2.5)
FAIL WF3 crypt: 0 times against its walls, nobody climbs one by it []
FAIL WF3 barrow: 0 times against its walls, nobody climbs one by it []
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
--- last lines
FAIL WF3 sewer: 0 times against its walls, nobody climbs one by it []
region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (500, 180): iron, street round forge_yard, 28 buildings, clanfolk, fen
region settlement hamlet_3 "Belofell" at (140, -560): fish, cross round well_square, 27 buildings, clanfolk, mixed_forest
```
