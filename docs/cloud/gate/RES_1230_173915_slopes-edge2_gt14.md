# Result 1230_173915_slopes-edge2_gt14 (complete, 17:58 UTC, by GT14)
- branch: claude/prod-slopes-falls @ a36c35601; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **0 pass, 2 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 1

- **`test_falls_rim` RED: FR4 (still water ends in the air at 13 places; as many as with the planted cut) and FR5 (the planted row: every fourth stone, or all half a metre up, is not told apart).** FR1, FR2, FR3 are green.
- **`test_falls_footing` RED**, see its FAIL lines. Both not repeated: nothing in them is chance.
- The FAIL-LIST lines are the tests' own print, whole below.

test_falls_rim, all lines:
```
region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (500, 180): iron, street round forge_yard, 28 buildings, clanfolk, fen
region settlement hamlet_3 "Belofell" at (140, -560): fish, cross round well_square, 27 buildings, clanfolk, mixed_forest
     the line 532 places; share dressed and things to the metre: as laid 0.99 2.40, every second 0.93 1.20, one half 0.49 1.14
ok   FR1 527 of 532 places on the line between turf and bare rock have something over them, 2.4 things to the metre
ok   FR1 planted: nothing laid, every second thing, one half of the line: each is told
ok   FR2 ground 3 keeps its 1 things and has none of the 318 new ones
ok   FR3 0 of the new ones off the ground; planted, a metre higher: 318
FAIL-LIST -199.75 #########################......................#####################################
FAIL-LIST -199.25 ##########################.....................#####################################
FAIL-LIST -198.75 ##########################.....................#####################################
FAIL-LIST -198.25 ##########################....................######################################
FAIL-LIST -197.75 ##########################....................######################################
FAIL-LIST -197.25 ##########################....................######################################
FAIL-LIST -196.75 ##########################....................######################################
FAIL-LIST -196.25 ##########################....................######################################
FAIL-LIST -195.75 ##########################.....................#####################################
FAIL-LIST -195.25 ##########################.....................#####################################
FAIL-LIST -194.75 #########################.....................######################################
FAIL-LIST -194.25 #########################.....................######################################
FAIL-LIST -193.75 ##########################....................######################################
FAIL-LIST -193.25 ##########################....................######################################
FAIL-LIST -192.75 ##########################....................######################################
FAIL-LIST -192.25 ##########################....................######################################
FAIL-LIST -191.75 ##########################.....................#####################################
FAIL-LIST -191.25 #########################......................#####################################
FAIL-LIST -190.75 #########################.....................######################################
FAIL-LIST -190.25 #########################......................#####################################
FAIL-LIST -189.75 #########################......................#####################################
FAIL-LIST -189.25 #########################.....................######################################
FAIL-LIST -188.75 #########################.....................######################################
FAIL-LIST -188.25 #########################......................#####################################
FAIL-LIST -187.75 #########################......................#####################################
FAIL-LIST -187.25 #########################......................#####################################
FAIL-LIST -186.75 #########################......................#####################################
FAIL-LIST -186.25 ##########################....................######################################
FAIL-LIST -185.75 ##########################....................######################################
FAIL-LIST -185.25 #########################.....................######################################
FAIL-LIST -184.75 #########################.....................######################################
FAIL-LIST -184.25 #########################......................#####################################
FAIL-LIST -183.75 #########################......................#####################################
FAIL-LIST -183.25 #########################......................#####################################
FAIL-LIST -182.75 #########################......................#####################################
FAIL-LIST -182.25 #########################......................#####################################
FAIL-LIST -181.75 #########################......................#####################################
FAIL-LIST -181.25 #########################......................#####################################
FAIL-LIST -180.75 #########################......................#####################################
FAIL-LIST -180.25 #######################.......................######################################
FAIL-LIST -179.75 ######################........................######################################
FAIL-LIST -179.25 #####################..........................#####################################
FAIL-LIST -178.75 ####################...........................#####################################
FAIL-LIST -178.25 ####################...........................#####################################
FAIL-LIST -177.75 ###################............................#####################################
FAIL-LIST -177.25 ###################............................#####################################
FAIL-LIST -176.75 ##################............................0#####################################
FAIL-LIST -176.25 ################.........###................########################################
FAIL-LIST -175.75 #############12............................###044200000##00#########################
FAIL-LIST -175.25 ##########13579............................###59982222104991########################
FAIL-LIST -174.75 #########03579999999..99999459999999....99851#69999999989995121#####################
FAIL-LIST -174.25 #########14689999999..99999259999999....999981699999999999997530####################
FAIL-LIST -173.75 ########0357999999......999589............999799.....99999999742####################
FAIL-LIST -173.25 ########2468999999......999999............999999.....999999998530###################
FAIL-LIST -172.75 #######13579999999......999999............999999......99999999641###################
FAIL-LIST -172.25 ######02468999999.......999999............999999......999999997520##################
FAIL-LIST -171.75 #####2479999999..........99999............999999........99999986420#################
FAIL-LIST -171.25 ###14799999999..99.........999......999999999999.........99999975531################
FAIL-LIST -170.75 ##03699999999999....99....9999..99......99999999..99..999999999987520###############
FAIL-LIST -170.25 ##25899999999999....9999..9999999999....99999999999999.99999999999741###############
FAIL FR4 the still water ends in the air at 13 places [(-87.25, -0.116652, -199.25), (-76.75, -0.11836, -198.25), (-76.75, -0.115005, -194.75), (-76.75, -0.134121, -194.75), (-87.25, -0.101919, -193.75), (-76.75, -0.15, -190.75), (-76.75, -0.15, -190.75), (-76.75, -0.159778, -189.25), (-76.75, -0.182469, -189.25), (-76.75, -0.126017, -188.75), (-87.25, -0.127387, -186.25), (-76.75, -0.170152, -186.25)]
ok   FR4 planted, the water cut three metres from the river's line: 13 places
ok   FR5 1108 stones: 0.90 of the 5360 cells of the seam have one near, 0 off the ground, 0 under the sheet
FAIL FR5 planted: every fourth stone, and all half a metre up: each is told
test_falls_rim: 2 FAILED
```

test_falls_footing, all lines:
```
region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (500, 180): iron, street round forge_yard, 28 buildings, clanfolk, fen
region settlement hamlet_3 "Belofell" at (140, -560): fish, cross round well_square, 27 buildings, clanfolk, mixed_forest
FAIL-LIST (-69.0, 11.21971, -174.5) [(0.08, 0.12, 0.0) floor false, hangs 0.1 s, way [], air steps 0, touches ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg] [(0.08, 0.12, -0.01) floor false, hangs 0.1 s, way [], air steps 0, touches ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg] [(0.06, 0.13, -0.03) floor false, hangs 0.5 s, way [], air steps 0, touches FallsRockBody 94 deg FallsRockBody 94 deg FallsRockBody 94 deg FallsRockBody 94 deg FallsRockBody 94 deg FallsRockBody 94 deg] [(0.06, 0.13, -0.03) floor false, hangs 0.5 s, way [], air steps 0, touches FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg FallsRockB
FAIL-LIST (-66.5, 2.377387, -163.75) [(0.11, 0.17, 0.07) floor false, hangs 0.4 s, way [], air steps 1, touches ValleyTerrainCollision 58 deg ValleyTerrainCollision 58 deg ValleyTerrainCollision 58 deg ValleyTerrainCollision 58 deg ValleyTerrainCollision 58 deg ValleyTerrainCollision 58 deg] [(0.12, 0.4, -0.32) floor false, hangs 0.3 s, way [], air steps 0, touches FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg] [(0.12, 0.4, -0.32) floor false, hangs 0.2 s, way [], air steps 0, touches FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg] [(0.12, 0.4, -0.32) floor false, hangs 0.2 s, way [], air steps 0, touches FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg FallsRockBody 90 deg] [
     held at (-69.0, 11.21971, -174.5)
     held at (-66.5, 2.377387, -163.75)
FAIL-LIST (-60.25, 7.230211, -152.25) [(0.66, 0.35, 0.0) floor false, hangs 0.0 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(0.66, 0.41, -0.16) floor false, hangs 0.0 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg] [(-0.12, 0.18, -0.16) floor false, hangs 0.0 s, way [(-60.36877, 7.440243, -152.4118), (-60.36877, 7.440243, -152.1118)], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(-0.16, 0.15, -0.16) floor false, hangs 0.0 s, way [(-60.40938, 7.411316, -152.4094), (-60.40938, 7.411316, -152.1094)], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(-0.16, 0.16, 0.3) floor false, hangs 0.2 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(-0.16, 0.1, 0.62) floor false, hangs 0.2 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg] [(-0.01, 0
FAIL-LIST (-60.0, 7.376039, -152.25) [(0.41, 0.74, 0.0) floor false, hangs 0.3 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(-0.15, 0.46, 0.4) floor false, hangs 0.0 s, way [(-60.29773, 7.875788, -151.7023)], air steps 0, touches] [(-0.33, 0.3, -0.1) floor false, hangs 0.0 s, way [(-60.41874, 7.680481, -152.1346)], air steps 0, touches] [(-0.41, 0.04, 0.09) floor false, hangs 0.1 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg] [(-0.41, 0.05, 0.3) floor false, hangs 0.0 s, way [(-60.40937, 7.451997, -151.9503), (-60.40937, 7.451997, -151.6503)], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(-0.41, 0.04, 0.41) floor false, hangs 0.1 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg] [(0.0, 0.61, 0.66) floor false, hangs 0.3 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 9
FAIL-LIST (-59.75, 7.499414, -152.25) [(0.16, 0.62, 0.0) floor false, hangs 0.3 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(0.06, 0.38, -0.08) floor false, hangs 0.1 s, way [], air steps 0, touches] [(-0.6, 0.27, -0.16) floor false, hangs 0.4 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(-0.66, -0.08, 0.09) floor false, hangs 0.1 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg] [(-0.66, -0.11, 0.3) floor false, hangs 0.1 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg] [(-0.66, -0.09, 0.41) floor false, hangs 0.1 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg] [(0.0, 0.6, 0.66) floor false, hangs 0.3 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(0.16, 0.68, 0.66) floor false, hangs 0.3 s, way [], air steps 0, touches @StaticBody3D@994
FAIL FF1 2 of 62801 places round the falls hold a man [(-69.0, 11.21971, -174.5), (-66.5, 2.377387, -163.75)] (35 looked into); planted, a pit: 9 of 9
ok   FF1 planted, he does not work himself free: 12 of them hold him [(-95.0, 14.40825, -177.5), (-95.5, 13.92101, -176.5), (-69.0, 11.21971, -174.5), (-67.0, 11.98498, -173.0), (-66.75, 11.62189, -172.25), (-101.5, 12.69362, -169.5), (-98.5, 7.813282, -168.0), (-98.75, 7.154958, -167.25), (-93.5, 0.00013, -167.0), (-95.5, -0.377082, -165.75), (-95.5, -0.70944, -165.25), (-66.5, 2.377387, -163.75)]
ok   FF2 5013 of 5030 places at the pool get up to the stream; planted, no jump: 0
ok   FF3 2319 places on the rock itself; planted, its body gone: 0
test_falls_footing: 1 FAILED
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_falls_rim | a36c3560 | **red** | 1 | 120 | 4416 | 0 | 0 | 1 |
| test_falls_footing | a36c3560 | **red** | 1 | 759 | 5039 | 0 | 1 | 1 |

test_falls_rim  (a36c3560):
```
FAIL-LIST -199.75 #########################......................#####################################
FAIL-LIST -199.25 ##########################.....................#####################################
FAIL-LIST -198.75 ##########################.....................#####################################
FAIL-LIST -198.25 ##########################....................######################################
FAIL-LIST -197.75 ##########################....................######################################
FAIL-LIST -197.25 ##########################....................######################################
FAIL-LIST -196.75 ##########################....................######################################
FAIL-LIST -196.25 ##########################....................######################################
FAIL-LIST -195.75 ##########################.....................#####################################
FAIL-LIST -195.25 ##########################.....................#####################################
FAIL-LIST -194.75 #########################.....................######################################
FAIL-LIST -194.25 #########################.....................######################################
FAIL-LIST -193.75 ##########################....................######################################
FAIL-LIST -193.25 ##########################....................######################################
```

test_falls_footing  (a36c3560):
```
FAIL-LIST (-69.0, 11.21971, -174.5) [(0.08, 0.12, 0.0) floor false, hangs 0.1 s, way [], air steps 0, touches ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg ValleyTerrainCollision 61 deg] [(0.08, 0.12, -0.01) floor false, hangs 0.1 s, way [], air steps 0, touches ValleyTerrainCollision 61 deg ValleyTerrainCollision 
FAIL-LIST (-66.5, 2.377387, -163.75) [(0.11, 0.17, 0.07) floor false, hangs 0.4 s, way [], air steps 1, touches ValleyTerrainCollision 58 deg ValleyTerrainCollision 58 deg ValleyTerrainCollision 58 deg ValleyTerrainCollision 58 deg ValleyTerrainCollision 58 deg ValleyTerrainCollision 58 deg] [(0.12, 0.4, -0.32) floor false, hangs 0.3 s, way [], air steps 0, touches FallsRockBody 90 deg FallsRockBody 90 deg FallsRockB
FAIL-LIST (-60.25, 7.230211, -152.25) [(0.66, 0.35, 0.0) floor false, hangs 0.0 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(0.66, 0.41, -0.16) floor false, hangs 0.0 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg] [(-0.12, 0.18, -0.16) floor false, hangs 0.0 s, way [(-60.36877, 7.440243, -152.4118), (-60.36877, 7.440243, -152.1118)], air steps 0, touches @StaticBo
FAIL-LIST (-60.0, 7.376039, -152.25) [(0.41, 0.74, 0.0) floor false, hangs 0.3 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(-0.15, 0.46, 0.4) floor false, hangs 0.0 s, way [(-60.29773, 7.875788, -151.7023)], air steps 0, touches] [(-0.33, 0.3, -0.1) floor false, hangs 0.0 s, way [(-60.41874, 7.680481, -152.1346)], air steps 0, touches] [(-0.41, 0.04, 0.09) floor false, hangs 
FAIL-LIST (-59.75, 7.499414, -152.25) [(0.16, 0.62, 0.0) floor false, hangs 0.3 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(0.06, 0.38, -0.08) floor false, hangs 0.1 s, way [], air steps 0, touches] [(-0.6, 0.27, -0.16) floor false, hangs 0.4 s, way [], air steps 0, touches @StaticBody3D@9945 90 deg @StaticBody3D@9945 90 deg] [(-0.66, -0.08, 0.09) floor false, hangs 0.1 s, w
FAIL FF1 2 of 62801 places round the falls hold a man [(-69.0, 11.21971, -174.5), (-66.5, 2.377387, -163.75)] (35 looked into); planted, a pit: 9 of 9
test_falls_footing: 1 FAILED
```
