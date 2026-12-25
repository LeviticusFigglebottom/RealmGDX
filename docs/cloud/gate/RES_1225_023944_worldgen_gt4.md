# Result 1225_023944_worldgen_gt4 (final)
- branch: claude/prod-worldgen-places; run on 0b59c99d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 6 pass, 1 not green; SCRIPT ERROR 0

**test_region_pages: three rows red, not only the expected one** (an earlier line here said so, wrongly):
1. the shipped field cache, as the lane expects: nobody has baked since the ground changed.
2. **the rise at the bounds still has a sheer step in seed 8: 18.0 m over 2 m.** Seed 5, 14.3 m on e836d2c9 (GT9, 1224_232142), is mended here: 5.6. The other four stay under 6.
3. the bounds of the seed tested: every place closes, but the steepest 2 m climb is 8.8 m at (822, 992) in fungal_forest, the same place and number as on e836d2c9.
So 2 and 3 are older than this branch's work on the places; they came into the country with the climb at the bounds.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_region_plan | - | PASS | 77 | 2.7 | 0 | - | 0b59c99d |
| test_every_script_loads | - | PASS | 136 | 2.5 | 0 | - | 0b59c99d |
| test_settlement_placement | - | PASS | 176 | 2.8 | 0 | - | 0b59c99d |
| test_region_sites | - | PASS | 224 | 3.5 | 0 | - | 0b59c99d |
| test_settlement_looks | - | PASS | 119 | 2.8 | 0 | - | 0b59c99d |
| test_region_pages | - | RED (exit 1) | 442 | 4.0 | 0 | - | 0b59c99d |
| test_wild_country_places | - | PASS | 537 | 4.3 | 0 | 1415 | 0b59c99d |

test_region_pages, the failing lines:
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (48e13032a6f957a1; shipped -; read this run: on false, off false, user:voxel_field_f045fe86c11df43c2067bafd.bin and user:voxel_field_f045fe86c11df43c2067bafd.bin)
FAIL the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb [4.6, 4.8, 5.6, 5.1, 5.4, 18.0] m; shoulders that end sheer are found (12.3 m)
FAIL the bounds are closed by a rise: at 0 of 352 places round them (148 more lie in a pass, gorge or side valley) the ground never gets too steep to walk between the mountains' foot and the unseen wall; away from the corners the foot stands 27 m inside the bounds on average and up to 74 m; mean climb from the foot to the wall 75 m; steepest 2 m climbs 8.8 m at (822.0, 992.0) in fungal_forest (a slope, not a wall of blocks)
```
