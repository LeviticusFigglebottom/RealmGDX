# Result 1230_174334_slopes-dry2_gt11 (part, 1 to come, 17:55 UTC, by GT11)
- branch: claude/prod-slopes-seas @ 783fc69f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 17:45 UTC: test_great_water_dry.** What is not named here is free.

**The one real cliff: seed 12 frozen medium, 9.2 m at once at (2247, 2260), 58 m from the shore** (12.0 to 21.2). The other five steps are 1.0 to 1.6 m on banks that slope evenly. The unsound plan of seed 20 is told of the same country without a great water: road_2 lies in the water off a bridge.

A probe over five worlds. All its lines, whole:
```
PASS seed 6 frozen large: 31 places (2 a town or city), 40 sites, 156 roads, 461 houses, 0 of them in the water
PASS seed 6 frozen large: the plan is sound []
FAIL-LIST seed 6 frozen large: a step at (-3619.0, 1703.0): 31 m from the river, 999 from a road, 31 from the shore, pad 0.00; heights along it [-1.2, -0.8, -0.1, 0.7, 1.7, 2.9, 3.8, 4.5, 4.9]
FAIL seed 6 frozen large: 380 landings, none breaks off in a step [[(-3588.0, 1692.0), 33, 1.0]]
     80 s
PASS seed 12 frozen medium: 33 places (2 a town or city), 37 sites, 149 roads, 507 houses, 0 of them in the water
PASS seed 12 frozen medium: the plan is sound []
FAIL-LIST seed 12 frozen medium: a step at (2247.0, 2260.0): 58 m from the river, 999 from a road, 58 from the shore, pad 0.00; heights along it [12.2, 11.9, 12.0, 12.0, 21.2, 21.7, 22.3, 22.8, 23.3]
FAIL seed 12 frozen medium: 360 landings, none breaks off in a step [[(2268.0, 2314.0), 58, 9.2]]
     71 s
PASS seed 18 frozen small: 20 places (2 a town or city), 36 sites, 129 roads, 280 houses, 0 of them in the water
PASS seed 18 frozen small: the plan is sound []
FAIL-LIST seed 18 frozen small: a step at (-167.0, 2571.0): 2 m from the river, 999 from a road, 2 from the shore, pad 0.00; heights along it [-11.0, -10.7, -10.4, -10.0, -8.9, -8.0, -7.1, -6.2, -5.3]
FAIL seed 18 frozen small: 339 landings, none breaks off in a step [[(-174.0, 2577.0), 9, 1.1]]
     61 s
PASS seed 19 temperate small: 29 places (2 a town or city), 39 sites, 146 roads, 406 houses, 0 of them in the water
PASS seed 19 temperate small: the plan is sound []
FAIL-LIST seed 19 temperate small: a step at (1578.0, 2548.0): 11 m from the river, 999 from a road, 11 from the shore, pad 0.00; heights along it [-7.3, -6.5, -5.7, -4.7, -3.6, -2.3, -1.0, 0.5, 2.1]
FAIL-LIST seed 19 temperate small: a step at (1581.0, 2538.0): 2 m from the river, 999 from a road, 2 from the shore, pad 0.00; heights along it [-11.7, -11.2, -10.6, -9.9, -8.3, -6.6, -4.6, -2.4, -0.5]
FAIL-LIST seed 19 temperate small: a step at (1590.0, 2540.0): 20 m from the river, 999 from a road, 20 from the shore, pad 0.00; heights along it [-2.0, -1.3, -0.5, 0.4, 1.4, 2.5, 3.7, 5.0, 6.4]
FAIL seed 19 temperate small: 110 landings, none breaks off in a step [[(1551.0, 2560.0), 30, 1.1], [(1558.0, 2519.0), 30, 1.6], [(1600.0, 2511.0), 31, 1.0]]
     82 s
PASS seed 20 hot small: 29 places (2 a town or city), 38 sites, 143 roads, 380 houses, 0 of them in the water
FAIL-LIST seed 20 hot small: the same country without a great water: ["road \'road_2\'.points[1] (-480.0, -3600.0) is in the water off a bridge"]
FAIL seed 20 hot small: the plan is sound ["road \'road_2\'.points[1] (-480.0, -3600.0) is in the water off a bridge"]
PASS seed 20 hot small: 93 landings, none breaks off in a step []
     74 s
FAIL 5 worlds laid, 10 towns and cities in them
GREAT WATER DRY 6 FAILED
```

Still to come: test_great_water_dry_again

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_great_water_dry | 783fc69f | **FAIL** rc=1 | 416 | 3.2 | 0 | 0 | 1 |

**test_great_water_dry** @ 783fc69f (rc=1, 416 s)
```
FAIL-LIST seed 6 frozen large: a step at (-3619.0, 1703.0): 31 m from the river, 999 from a road, 31 from the shore, pad 0.00; heights along it [-1.2, -0.8, -0.1, 0.7, 1.7, 2.9, 3.8, 4.5, 4.9]
FAIL seed 6 frozen large: 380 landings, none breaks off in a step [[(-3588.0, 1692.0), 33, 1.0]]
FAIL-LIST seed 12 frozen medium: a step at (2247.0, 2260.0): 58 m from the river, 999 from a road, 58 from the shore, pad 0.00; heights along it [12.2, 11.9, 12.0, 12.0, 21.2, 21.7, 22.3, 22.8, 23.3]
FAIL seed 12 frozen medium: 360 landings, none breaks off in a step [[(2268.0, 2314.0), 58, 9.2]]
FAIL-LIST seed 18 frozen small: a step at (-167.0, 2571.0): 2 m from the river, 999 from a road, 2 from the shore, pad 0.00; heights along it [-11.0, -10.7, -10.4, -10.0, -8.9, -8.0, -7.1, -6.2, -5.3]
FAIL seed 18 frozen small: 339 landings, none breaks off in a step [[(-174.0, 2577.0), 9, 1.1]]
FAIL-LIST seed 19 temperate small: a step at (1578.0, 2548.0): 11 m from the river, 999 from a road, 11 from the shore, pad 0.00; heights along it [-7.3, -6.5, -5.7, -4.7, -3.6, -2.3, -1.0, 0.5, 2.1]
FAIL-LIST seed 19 temperate small: a step at (1581.0, 2538.0): 2 m from the river, 999 from a road, 2 from the shore, pad 0.00; heights along it [-11.7, -11.2, -10.6, -9.9, -8.3, -6.6, -4.6, -2.4, -0.5]
FAIL-LIST seed 19 temperate small: a step at (1590.0, 2540.0): 20 m from the river, 999 from a road, 20 from the shore, pad 0.00; heights along it [-2.0, -1.3, -0.5, 0.4, 1.4, 2.5, 3.7, 5.0, 6.4]
FAIL seed 19 temperate small: 110 landings, none breaks off in a step [[(1551.0, 2560.0), 30, 1.1], [(1558.0, 2519.0), 30, 1.6], [(1600.0, 2511.0), 31, 1.0]]
FAIL-LIST seed 20 hot small: the same country without a great water: ["road \'road_2\'.points[1] (-480.0, -3600.0) is in the water off a bridge"]
FAIL seed 20 hot small: the plan is sound ["road \'road_2\'.points[1] (-480.0, -3600.0) is in the water off a bridge"]
FAIL 5 worlds laid, 10 towns and cities in them
GREAT WATER DRY 6 FAILED
```
