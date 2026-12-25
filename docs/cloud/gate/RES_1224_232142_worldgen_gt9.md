# Result 1224_232142_worldgen_gt9 (complete, by GT9)
- branch: claude/prod-worldgen-places @ e836d2c9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 23:24 UTC: test_region_pages, test_region_far, test_biome_flora, test_wild_country_data.** (1224_232314 is the same list on the same sha.) What is not named here is free.

**test_biome_flora, two pins red (A):** Belorgard's scatter is e49e11a9e773e9be/11126 (ba7fc91e1d7def84/11126 expected) and the woods planted are 958a15b216946b3b/6196 (707b5885e203055b/6198): two plants fewer and some of another kind or place. The number of the scatter is the same. If the places' ground was meant to move Belorgard, the pins want renewing; if not, something reaches the home page that should not. All of F is green. Not run on the parents.

**test_region_pages, three rows red:** (1) Belorgard's shipped field cache is missing (named f045fe86c11df43c2067bafd; the caches want baking on this tree, no fault of the code); (2) the rise at the bounds has sheer steps in two countries: steepest 2 m climbs 4.6, 4.8, **14.3**, 5.1, 5.4 and **18.0** m for seeds 2, 4, 5, 6, 7 and 8, so seeds 5 and 8 stand out; (3) the bounds: 0 of 352 places close by a rise, the steepest 8.8 m at (822, 992) in fungal_forest. Not run on the parents.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_pages | e836d2c9 | **FAIL** rc=1 | 409 | 4.1 | 0 |
| test_region_far | e836d2c9 | pass | 359 | 5.4 | 0 |
| test_biome_flora | e836d2c9 | **FAIL** rc=1 | 521 | 3.6 | 0 |
| test_wild_country_data | e836d2c9 | pass | 169 | 2.7 | 0 |

**test_region_pages** @ e836d2c9 (rc=1, 409 s)
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (48e13032a6f957a1; shipped -; read this run: on false, off false, user:voxel_field_f045fe86c11df43c2067bafd.bin and user:voxel_field_f045fe86c11df43c2067bafd.bin)
FAIL the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb [4.6, 4.8, 14.3, 5.1, 5.4, 18.0] m; shoulders that end sheer are found (20.2 m)
FAIL the bounds are closed by a rise: at 0 of 352 places round them (148 more lie in a pass, gorge or side valley) the ground never gets too steep to walk between the mountains' foot and the unseen wall; away from the corners the foot stands 27 m inside the bounds on average and up to 74 m; mean climb from the foot to the wall 75 m; steepest 2 m climbs 8.8 m at (822.0, 992.0) in fungal_forest (a slope, not a wall of blocks)
REGION PAGES: 3 FAILED
```

**test_biome_flora** @ e836d2c9 (rc=1, 521 s)
```
FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
FAIL A the woods the game plants in Belorgard unchanged (958a15b216946b3b/6196, expected 707b5885e203055b/6198)
FAILS 2
```
