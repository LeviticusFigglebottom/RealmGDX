# Result 1230_145319_slopes-seas4_gt11 (final, 15:31 UTC, by GT11)
- branch: claude/prod-slopes-seas @ 02375dd1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 14:54 UTC: test_great_water.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_great_water | 02375dd1 | **FAIL** rc=1 | 1090 | 3.2 | 0 | 0 | 0 |
| test_great_water (again, alone) | 02375dd1 | **killed, probably for memory: no verdict** | 1040 | 3.2 | 0 | 0 | 0 |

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

**test_great_water (again, alone)** @ 02375dd1 (rc=-9, 1040 s)
```
FAIL frozen medium seed 1: 227 landings, all of them walkable from the water and on into the land (4 not, 1 of them shut in above)
FAIL frozen medium seed 1: 5 places, no town, road, site or house in the water (4)
FAIL temperate medium seed 1: 5 places, no town, road, site or house in the water (3)
FAIL temperate large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
FAIL hot medium seed 1: 5 places, no town, road, site or house in the water (4)
FAIL hot large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
```
