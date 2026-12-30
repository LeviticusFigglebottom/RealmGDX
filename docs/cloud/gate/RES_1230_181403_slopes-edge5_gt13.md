# Result 1230_181403_slopes-edge5_gt13 (finished, 18:28 UTC, by GT13)
- branch: claude/prod-slopes-falls @ c33d56ab59; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 18:21 UTC: test_falls_rim, test_water.** What is not named here is free.
- **1 pass, 1 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0


test_falls_rim against edge3 (39da1fad92), row by row:
- **FR4 still red, the same 13 places** (x=-76.75 and x=-87.25), but shallower: 0.00 to 0.08 m under now, 0.10 to 0.18 before (the measure changed too, so not one to one). The planted cut at 3 m gives 13 as well, so every one of them lies inside the old three metres, or the new reach (5 m) adds none here: the plant does not tell this water from the old one.
- **FR6 (new row) red: 308 places**, first ones z=-211.875 to -211.125 at x=-87.375 and x=-76.625, the two banks. The planted "told only to 1.5 m from the river's line" gives the same 308: the world tells water nowhere beyond 1.5 m that the row would count right. From reading only, not measured: `query_water_y` asks `region.reach_water_y` first and then, above the falls, only `overworld.water_top_at`; the row's `_wet` also asks `RegionWater.reach_top` where the overworld is dry. Places drawn by the region's reach would then be told dry.
- **FR5's planted half red, the test's**: every fourth stone still covers 0.71 of the seam and the limit is 0.66; all stones 0.90. The half with a metre up is told (1108 of 1108), which was the other doubt in edge3. FR5 itself is green.
- FR1, FR2, FR3 green, as before.

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_falls_rim | c33d56ab59 | **red** | 175 | 4.4 | 2 | 0 |
| test_water | c33d56ab59 | PASS | 131 | 3.8 | 2 | 0 |

### test_falls_rim
```
FAIL FR4 the still water ends in the air at 13 places [(-87.25, -0.02, -199.25), (-76.75, -0.02, -198.25), (-76.75, -0.02, -194.75), (-76.75, -0.03, -194.75), (-87.25, 0.0, -193.75), (-76.75, -0.05, -190.75), (-76.75, -0.05, -190.75), (-76.75, -0.06, -189.25), (-76.75, -0.08, -189.25), (-76.75, -0.03, -188.75), (-87.25, -0.03, -186.25), (-76.75, -0.07, -186.25)]
FAIL FR6 at 308 places the world tells another water than is drawn [(-87.375, -211.875), (-76.625, -211.875), (-87.375, -211.625), (-76.625, -211.625), (-87.375, -211.375), (-76.625, -211.375), (-87.375, -211.125), (-76.625, -211.125)]
FAIL-LIST -189.75 #########################......................##################################### / -189.25 #########################.....................###################################### / -188.75 #########################.....................###################################### / -188.25 #########################......................##################################### / -187.75 ##
FAIL-LIST -186.75 #########################......................##################################### / -186.25 ##########################....................###################################### / -185.75 ##########################....................###################################### / -185.25 #########################.....................###################################### / -184.75 ##
FAIL-LIST -183.75 #########################......................##################################### / -183.25 #########################......................##################################### / -182.75 #########################......................##################################### / -182.25 #########################......................##################################### / -181.75 ##
FAIL-LIST -180.75 ########################.......................##################################### / -180.25 #######################........................##################################### / -179.75 ######################.........................##################################### / -179.25 #####################...........................#################################### / -178.75 ##
FAIL-LIST -177.75 ##################...............................################################### / -177.25 #################...................................################################ / -176.75 ###############...............................0##################################### / -176.25 ###############...............................###################################### / -175.75 ##
FAIL-LIST -174.75 #########03579999999..99999459999999....99851#69999999989995121##################### / -174.25 #########14689999999..99999259999999....999981699999999999997530#################### / -173.75 ########0357999999......999589............999799.....99999999742#################### / -173.25 ########2468999999......999999............999999.....999999998530################### / -172.75 ##
FAIL FR5 planted: every fourth stone (0.71 of the seam), and all a metre up (1108 of 1108 off the ground): each is told; as laid 0.90
test_falls_rim: 3 FAILED
```
