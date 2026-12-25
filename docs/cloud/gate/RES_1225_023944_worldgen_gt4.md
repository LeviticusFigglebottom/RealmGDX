# Result 1225_023944_worldgen_gt4 (part, 03:07 UTC, 1 to come)
- branch: claude/prod-worldgen-places; run on 0b59c99d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 5 pass, 1 not green; SCRIPT ERROR 0

**test_region_pages: only the row the lane expects, the shipped field cache (nobody has baked since the ground changed).**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_region_plan | - | PASS | 77 | 2.7 | 0 | - | 0b59c99d |
| test_every_script_loads | - | PASS | 136 | 2.5 | 0 | - | 0b59c99d |
| test_settlement_placement | - | PASS | 176 | 2.8 | 0 | - | 0b59c99d |
| test_region_sites | - | PASS | 224 | 3.5 | 0 | - | 0b59c99d |
| test_settlement_looks | - | PASS | 119 | 2.8 | 0 | - | 0b59c99d |
| test_region_pages | - | RED (exit 1) | 442 | 4.0 | 0 | - | 0b59c99d |

test_region_pages, the failing lines:
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (48e13032a6f957a1; shipped -; read this run: on false, off false, user:voxel_field_f045fe86c11df43c2067bafd.bin and user:voxel_field_f045fe86c11df43c2067bafd.bin)
FAIL the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb [4.6, 4.8, 5.6, 5.1, 5.4, 18.0] m; shoulders that end sheer are found (12.3 m)
FAIL the bounds are closed by a rise: at 0 of 352 places round them (148 more lie in a pass, gorge or side valley) the ground never gets too steep to walk between the mountains' foot and the unseen wall; away from the corners the foot stands 27 m inside the bounds on average and up to 74 m; mean climb from the foot to the wall 75 m; steepest 2 m climbs 8.8 m at (822.0, 992.0) in fungal_forest (a slope, not a wall of blocks)
```

To come: test_wild_country_places
