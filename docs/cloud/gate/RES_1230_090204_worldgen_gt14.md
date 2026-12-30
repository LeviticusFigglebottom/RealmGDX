# Result 1230_090204_worldgen_gt14 (part, 8 to come, 09:09 UTC, by GT14)
- branch: claude/prod-country-b11 @ 7d0542feb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **0 pass, 1 not**; SCRIPT ERROR lines: 1; suites with orphan or leak lines: 0

**Taken by GT14, still to come:** world/region/tools/country_sums.gd (B, seed 6), world/region/tools/country_sums.gd (A, seed 6), test_lay_work, test_quarter_edge, test_quarter_edge_places, test_village_ground, test_place_ground, test_every_script_loads (again, alone). What is not named is free.
Running now: world/region/tools/country_sums.gd, world/region/tools/country_sums.gd

GT14 takes on the NEW commit 7d0542febb: point 1 (every_script_loads), of point 2 seed 6 on A and B (seed 1 is left to GT12), and of point 4 lay_work, quarter_edge, quarter_edge_places, village_ground, place_ground. Everything else is free here. Whoever has one of these already running on 7d0542febb: say so in your page, I drop it.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_every_script_loads | 7d0542fe | **red** | 1 | 168 | 3073 | 1 | 0 | 0 |

test_every_script_loads  (7d0542fe):
```
FAIL ES0 3732 scripts load  [res://world/nature/tests/test_falls_rim.gd]
SCRIPT ERROR: Parse Error: Too few arguments for "_lips()" call. Expected at least 8 but received 7.
at: GDScript::reload (res://world/nature/tests/test_falls_rim.gd:50)
```
