# Result 1230_090204_worldgen_gt14 (part, 3 to come, 09:18 UTC, by GT14)
- branch: claude/prod-country-b11 @ 7d0542feb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **5 pass, 2 not**; SCRIPT ERROR lines: 1; suites with orphan or leak lines: 0

**Taken by GT14, still to come:** test_quarter_edge_places, test_place_ground, test_village_ground (again, alone). What is not named is free.
Running now: test_quarter_edge_places, test_place_ground

GT14 takes on the NEW commit 7d0542febb: point 1 (every_script_loads), of point 2 seed 6 on A and B (seed 1 is left to GT12), and of point 4 lay_work, quarter_edge, quarter_edge_places, village_ground, place_ground. Everything else is free here. Whoever has one of these already running on 7d0542febb: say so in your page, I drop it.

- **Point 1, `test_every_script_loads` RED, one script of 3732, from the join: `test_falls_rim.gd` does not parse.** Line 50 calls `GroundCarpet._lips(...)` with seven arguments (as on SLOPES' ba0d5da3aa); the function wants an eighth now, `home: bool`. The game's scripts load. Cure for the lane: give the test the eighth argument (`null, true)`; the falls are in the home valley). A copy with that line runs here. test_falls_rim (point 3) can give no verdict on this commit without it.
- **Point 2, seed 6, number 0: the same, bit for bit** (1659 sums on A, 1665 on B; the six more are `shape` and `own_houses` of the three places, which only B has). A has no `country_sums.gd`: B's file was copied into it, as its header says. Numbers 1 and 2 follow.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_every_script_loads | 7d0542fe | **red** | 1 | 168 | 3073 | 1 | 0 | 0 |
| world/region/tools/country_sums.gd (B, seed 6) | 7d0542fe | pass | 0 | 370 | 3338 | 0 | 0 | 1 |
| world/region/tools/country_sums.gd (A, seed 6) | a73f4df0 | pass | 0 | 378 | 3255 | 0 | 0 | 2 |
| test_lay_work | 7d0542fe | pass | 0 | 124 | 3240 | 0 | 0 | 2 |
| world/nature/tests/gt14_falls_rim_mended.gd (GT14 copy of falls_rim with home = true) | 7d0542fe | pass | 0 | 136 | 4413 | 0 | 0 | 1 |
| test_quarter_edge | 7d0542fe | pass | 0 | 78 | 3095 | 0 | 0 | 1 |
| test_village_ground | 7d0542fe | **red** | 1 | 134 | 3397 | 0 | 0 | 1 |

test_every_script_loads  (7d0542fe):
```
FAIL ES0 3732 scripts load  [res://world/nature/tests/test_falls_rim.gd]
SCRIPT ERROR: Parse Error: Too few arguments for "_lips()" call. Expected at least 8 but received 7.
at: GDScript::reload (res://world/nature/tests/test_falls_rim.gd:50)
```

test_village_ground  (7d0542fe):
```
FAIL planted: a way laid as if nothing were tilled is seen: []
VILLAGE_GROUND: 1 FAILED
```
