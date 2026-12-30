# Result 1230_090204_worldgen_gt14 (part, 8 to come, 09:06 UTC, by GT14)
- branch: claude/prod-country-b11 @ 7d0542feb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **0 pass, 0 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

**Taken by GT14, still to come:** test_every_script_loads, world/region/tools/country_sums.gd (B, seed 6), world/region/tools/country_sums.gd (A, seed 6), test_lay_work, test_quarter_edge, test_quarter_edge_places, test_village_ground, test_place_ground. What is not named is free.
Running now: test_every_script_loads, world/region/tools/country_sums.gd

GT14 takes on the NEW commit 7d0542febb: point 1 (every_script_loads), of point 2 seed 6 on A and B (seed 1 is left to GT12), and of point 4 lay_work, quarter_edge, quarter_edge_places, village_ground, place_ground. Everything else is free here. Whoever has one of these already running on 7d0542febb: say so in your page, I drop it.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
