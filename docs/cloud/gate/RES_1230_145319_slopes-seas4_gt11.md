# Result 1230_145319_slopes-seas4_gt11 (final, 15:32 UTC, by GT11)
- branch: claude/prod-slopes-seas @ 02375dd1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 14:54 UTC: test_great_water.** What is not named here is free.

**What stands in the water is one road a country, and nothing else:** the last piece of the road that leaves the country at the great water: road_85 in frozen medium 1 and temperate medium 1, road_87 in hot medium 1, four or three of its points at about (-240 to -263, 3692 to 3720), from 7.5 m before the water's edge to 22 m out beyond it (the row wants 8 m between a road and the edge). No town, site or house. The count of 4 and 3 is points of that one road.

The landings nobody can walk up are all told "too steep": a fjord (three in frozen medium 1; the fourth is the one shut in above) and a cliff at (-1117, 2496) in the two large ones. The same six rows as on 87e4b116 (GT7). Every red row uncut, with the lines before it:
```
     no way up: (-1077.0, 3216.0), fjord, 60 m in, too steep
     no way up: (-1104.0, 3264.0), fjord, 60 m in, too steep
     no way up: (-1077.0, 3264.0), fjord, 60 m in, too steep
FAIL frozen medium seed 1: 227 landings, all of them walkable from the water and on into the land (4 not, 1 of them shut in above)
     in the water: [["road_85", (-248.4375, 3692.188), 7.54705022834252], ["road_85", (-245.0, 3703.5), -2.31596490244077], ["road_85", (-242.125, 3713.062), -10.7635254106329], ["road_85", (-240.0, 3720.0), -16.9373989105225]]
FAIL frozen medium seed 1: 5 places, no town, road, site or house in the water (4)
     in the water: [["road_85", (-263.375, 3695.188), -0.23444606433636], ["road_85", (-261.375, 3709.625), -13.0901239526769], ["road_85", (-260.0, 3720.0), -22.4865277608236]]
FAIL temperate medium seed 1: 5 places, no town, road, site or house in the water (3)
     no way up: (-1117.0, 2496.0), cliff, 60 m in, too steep
FAIL temperate large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
     in the water: [["road_87", (-263.375, 3692.188), 2.5573220804798], ["road_87", (-262.0, 3703.5), -7.53920061389598], ["road_87", (-260.875, 3713.062), -16.1853811896095], ["road_87", (-260.0, 3720.0), -22.4865277608236]]
FAIL hot medium seed 1: 5 places, no town, road, site or house in the water (4)
     no way up: (-1117.0, 2496.0), cliff, 60 m in, too steep
FAIL hot large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
```

Not repeated: a plan, the same six rows as GT7 had on the commit before. (A repeat was begun and stopped by me.)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_great_water | 02375dd1 | **FAIL** rc=1 | 1090 | 3.2 | 0 | 0 | 0 |

**test_great_water** @ 02375dd1 (rc=1, 1090 s)
```
FAIL frozen medium seed 1: 227 landings, all of them walkable from the water and on into the land (4 not, 1 of them shut in above)
FAIL frozen medium seed 1: 5 places, no town, road, site or house in the water (4)
FAIL temperate medium seed 1: 5 places, no town, road, site or house in the water (3)
FAIL temperate large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
FAIL hot medium seed 1: 5 places, no town, road, site or house in the water (4)
FAIL hot large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
SUMMARY 6 FAILED
```
