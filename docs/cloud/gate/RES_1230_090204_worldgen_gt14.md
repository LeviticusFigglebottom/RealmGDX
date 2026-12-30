# Result 1230_090204_worldgen_gt14 (complete, 09:34 UTC, by GT14)
- branch: claude/prod-country-b11 @ 7d0542feb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **10 pass, 4 not**; SCRIPT ERROR lines: 1; suites with orphan or leak lines: 0

GT14 takes on the NEW commit 7d0542febb: point 1 (every_script_loads), of point 2 seed 6 on A and B (seed 1 is left to GT12), and of point 4 lay_work, quarter_edge, quarter_edge_places, village_ground, place_ground. Everything else is free here. Whoever has one of these already running on 7d0542febb: say so in your page, I drop it.

- **Point 1, `test_every_script_loads` RED, one script of 3732, from the join: `test_falls_rim.gd` does not parse.** Line 50 calls `GroundCarpet._lips(...)` with seven arguments (as on SLOPES' ba0d5da3aa); the function wants an eighth now, `home: bool`. The game's scripts load. Cure for the lane: give the test the eighth argument (`null, true)`; the falls are in the home valley). **The copy with that line is GREEN** (136 s), so nothing else is wrong there.
- **Point 2, SEED 6 WHOLE: the old journeys are the same, bit for bit.** 10,037 sums on A, 10,069 on B, **0 differ**; the 32 that only B has are `shape` and `own_houses`, two for each of the 16 places. By number, A and B: 0: 1659, 1665; 1: 6470, 6490; 2: 1908, 1914. B with ground=3. (Seed 1 is with GT11b.) A has no `country_sums.gd`: B's file was copied into it, as its header says. 
- `test_village_ground` (seed 6): only the planted row falls, **the test's luck, not the game**: in seed 6's country as it is after the join no way would cross a field even if nobody knew what is tilled (on 4c3553a168 one did, the way to the answering hollow). On this same commit the fault is seen on seeds 1, 2 and 3. Cure: let the planted row ask several seeds, or one of these.
- Found on the way, **seed 2** (nobody asked): "its green has 1 things by its trodden lines: ["bench_tree"]". The same on WORLDGEN's own 4c3553a168, so not from the join: a bench tree stands on or by a trodden line of the green. Small, for WORLDGEN.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_every_script_loads | 7d0542fe | **red** | 1 | 168 | 3073 | 1 | 0 | 0 |
| world/region/tools/country_sums.gd (B, seed 6) | 7d0542fe | pass | 0 | 370 | 3338 | 0 | 0 | 1 |
| world/region/tools/country_sums.gd (A, seed 6) | a73f4df0 | pass | 0 | 378 | 3255 | 0 | 0 | 2 |
| test_lay_work | 7d0542fe | pass | 0 | 124 | 3240 | 0 | 0 | 2 |
| world/nature/tests/gt14_falls_rim_mended.gd (GT14 copy of falls_rim with home = true) | 7d0542fe | pass | 0 | 136 | 4413 | 0 | 0 | 1 |
| test_quarter_edge | 7d0542fe | pass | 0 | 78 | 3095 | 0 | 0 | 1 |
| test_village_ground | 7d0542fe | **red** | 1 | 134 | 3397 | 0 | 0 | 1 |
| test_village_ground (on WORLDGEN's 4c3553a168) | 4c3553a1 | pass | 0 | 168 | 3245 | 0 | 0 | 2 |
| test_place_ground | 7d0542fe | pass | 0 | 372 | 3266 | 0 | 0 | 1 |
| test_quarter_edge_places | 7d0542fe | pass | 0 | 599 | 3286 | 0 | 0 | 1 |
| test_village_ground (seed=2) | 7d0542fe | **red** | 1 | 160 | 3391 | 0 | 0 | 1 |
| test_village_ground (seed=3) | 7d0542fe | pass | 0 | 164 | 3421 | 0 | 0 | 2 |
| test_village_ground (seed=1) | 7d0542fe | pass | 0 | 136 | 3378 | 0 | 0 | 2 |
| test_village_ground (seed=2 on WORLDGEN's 4c3553a168) | 4c3553a1 | **red** | 1 | 122 | 3245 | 0 | 0 | 0 |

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

test_village_ground seed=2 (7d0542fe):
```
FAIL its green has 1 things by its trodden lines: ["bench_tree"]
VILLAGE_GROUND: 1 FAILED
```

test_village_ground seed=2 on WORLDGEN's 4c3553a168 (4c3553a1):
```
FAIL its green has 1 things by its trodden lines: ["bench_tree"]
VILLAGE_GROUND: 1 FAILED
```
