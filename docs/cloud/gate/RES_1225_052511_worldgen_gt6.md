# Result 1225_052511_worldgen_gt6 (part, 3 to come, by GT6)
- branch: claude/prod-worldgen-kept @ 7b17fec7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

taken by GT6: suites test_country_kept, test_region_switch_released, test_save_released_formats, test_owned_places, test_wild_country_places, test_wild_country_nests, 05:27 UTC. **What is not named here is free.**

**test_country_kept: nothing of the country has moved. The one red row is how two systems write a half, 60 of 66 lines are green.** All other lines are green for seeds 1, 2 and 3, opened and opened again. Red six times is the same row, "all N things of the country he knows are where they were": the river, 15 to 17 roads, 2 to 4 waysides.
- The expected file was written on Windows. `_way` in `country_known_lib.gd` hashes `"%.2f %.2f;"` of every point, and a wayside's name holds `%.1f`. Many points lie on an exact half (x.xx5, or 304.25): Windows writes a half away from zero (304.3), Linux to the even digit (304.2).
- **Proved with the build that made the saves:** 0e188984 itself, run here on Linux on seeds 1 and 2, gives the same river hashes as today's tree (1fcc55b6…, 015cd989…) and the same waysides under the other name (`wayside:grave:304.3:-13.9` and `304.2:-13.9`). From its raw points I get all 43 road hashes of the Linux run by rounding halves to even, **and all 43 of the owner's expected file by rounding them away from zero**. All 1,869 other numbers (houses, doors, sites, places) are equal to the hundredth.
- On Windows the row should be green (I cannot run that here); on every Linux runner it stays red. Cure in the test alone: write the points as `snappedf(p.x, 0.01)` or as whole centimetres (`roundi(p.x * 100.0)`), the way `_v2` does, and the wayside's name likewise; then make the three `_expect.json` anew, or let the row compare the numbers instead of hash and name.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_kept | 7b17fec7 | **FAIL** rc=1 | 303 | 4.8 | 0 |
| test_region_switch_released | 7b17fec7 | pass | 287 | 4.9 | 0 |
| test_save_released_formats | 7b17fec7 | pass | 44 | 3.1 | 0 |
| gt6_known (known_dump) | 0e188984 | pass | 108 | 4.1 | 0 |
| gt6_known (known_dump) | 7b17fec7 | pass | 136 | 4.5 | 0 |

**test_country_kept** @ 7b17fec7 (rc=1, 303 s)
```
FAIL seed 1, opened: all 278 things of the country he knows are where they were, 2 are new [{ "river": 1, "road": 15, "wayside": 2 }, { "river": [[245, "1fcc55b62dca"], [245.0, "b6eda0d3485f"]], "road:east_caravan_highroad": [[49, "8a420d945ce6"], [49.0, "c86f6ad2ad42"]], "road:east_farmland_lane": [[33, "657a47a13cf1"], [33.0, "1b3410f228b0"]], "road:road_10": [[30, "8ac4de0be408"], [30.0, "7209dd4883a1"]] }]
FAIL seed 1, saved by today's game and opened again: all 278 things of the country he knows are where they were, 2 are new [{ "river": 1, "road": 15, "wayside": 2 }, { "river": [[245, "1fcc55b62dca"], [245.0, "b6eda0d3485f"]], "road:east_caravan_highroad": [[49, "8a420d945ce6"], [49.0, "c86f6ad2ad42"]], "road:east_farmland_lane": [[33, "657a47a13cf1"], [33.0, "1b3410f228b0"]], "road:road_10": [[30, "8ac4de0be408"], [30.0, "7209dd4883a1"]] }]
FAIL seed 2, opened: all 247 things of the country he knows are where they were, 4 are new [{ "river": 1, "road": 15, "wayside": 4 }, { "river": [[245, "015cd9896c45"], [245.0, "f7ff736c7aa3"]], "road:east_caravan_highroad": [[49, "8a420d945ce6"], [49.0, "c86f6ad2ad42"]], "road:east_farmland_lane": [[33, "657a47a13cf1"], [33.0, "1b3410f228b0"]], "road:road_1": [[131, "f2deda70ce97"], [131.0, "54255e5c4910"]] }]
FAIL seed 2, saved by today's game and opened again: all 247 things of the country he knows are where they were, 4 are new [{ "river": 1, "road": 15, "wayside": 4 }, { "river": [[245, "015cd9896c45"], [245.0, "f7ff736c7aa3"]], "road:east_caravan_highroad": [[49, "8a420d945ce6"], [49.0, "c86f6ad2ad42"]], "road:east_farmland_lane": [[33, "657a47a13cf1"], [33.0, "1b3410f228b0"]], "road:road_1": [[131, "f2deda70ce97"], [131.0, "54255e5c4910"]] }]
FAIL seed 3, opened: all 395 things of the country he knows are where they were, 2 are new [{ "river": 1, "road": 17, "wayside": 2 }, { "river": [[253, "8cebf76eb3bb"], [253.0, "e146ea9a7049"]], "road:east_caravan_highroad": [[49, "8a420d945ce6"], [49.0, "c86f6ad2ad42"]], "road:east_farmland_lane": [[33, "657a47a13cf1"], [33.0, "1b3410f228b0"]], "road:road_1": [[134, "ed98d857748a"], [134.0, "e3ba4b1e82d9"]] }]
FAIL seed 3, saved by today's game and opened again: all 395 things of the country he knows are where they were, 2 are new [{ "river": 1, "road": 17, "wayside": 2 }, { "river": [[253, "8cebf76eb3bb"], [253.0, "e146ea9a7049"]], "road:east_caravan_highroad": [[49, "8a420d945ce6"], [49.0, "c86f6ad2ad42"]], "road:east_farmland_lane": [[33, "657a47a13cf1"], [33.0, "1b3410f228b0"]], "road:road_1": [[134, "ed98d857748a"], [134.0, "e3ba4b1e82d9"]] }]
COUNTRY_KEPT: FAIL 6
```
