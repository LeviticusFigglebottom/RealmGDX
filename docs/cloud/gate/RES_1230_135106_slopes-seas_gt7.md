# RES 1230_135106_slopes-seas_gt7
- **FINAL**, GT7, 2026-12-30 16:04 UTC. claude/prod-slopes-seas 33856ec33. **Taken by GT7, 13:51 UTC: test_every_script_loads, test_great_water, test_great_water_word, test_region_plan, test_region_pages, test_shore_landings, test_country_kept, test_wide_country.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- `test_great_water`, stopped at 14:05 UTC and **no verdict**: 1230_140158 asks for it, `test_great_water_word` and `test_region_plan` on the newer 07c25abcc, which I run next. Red rows it had shown by then on 33856ec33:
    - FAIL frozen medium seed 1: 317 landings, all of them walkable from the water and on into the land (4 not, 0 of them shut in above)
    - FAIL frozen medium seed 1: 5 places, no town, road, site or house in the water (1)
    - FAIL frozen medium seed 1: the plan is sound ["hamlet \'hamlet_5\': node \'hamlet_5\' does not exist", "hamlet \'hamlet_5\' is not reachable from the hub by road", "the highroad from gate \'gate_west\' stops at \'hamlet_4\', not on the valley\'s edge"]
- `test_great_water_word`, `test_every_script_loads`: green on 33856ec33.
- `test_region_pages`: two rows red.
  - "the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8": the steepest climb over 2 m is 11.6, 4.3, **14.3, 18.4**, 5.4 and **18.0** m where 6 is allowed, so seeds 2, 5, 6 and 8 are too steep. The row is an old acquaintance: seeds 5, 6 and 8 stand at the same three numbers in an earlier result; seed 2 stood at 7.1 there and is **11.6** now.
  - Belorgard's shipped field cache: it is not shipped for this commit ("shipped -"); that waits for the bake, as known.
- `test_shore_landings` (167 s) and `test_country_kept` (582 s): green.

## Red
- `test_great_water` rc -15, 354 s, 0 SCRIPT ERROR, peak 3294 MB, 1 beside at start
    - FAIL frozen medium seed 1: 317 landings, all of them walkable from the water and on into the land (4 not, 0 of them shut in above)
    - FAIL frozen medium seed 1: 5 places, no town, road, site or house in the water (1)
    - FAIL frozen medium seed 1: the plan is sound ["hamlet \'hamlet_5\': node \'hamlet_5\' does not exist", "hamlet \'hamlet_5\' is not reachable from the hub by road", "the highroad from gate \'gate_west\' stops at \'hamlet_4\', not on the valley\'s edge"]
- `test_region_pages` rc 1, 367 s, 0 SCRIPT ERROR, peak 4855 MB, 1 beside at start
    - FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (ce2afdbb763b4f6e; shipped -; read this run: on false, off false, user:voxel_field_007882eac281945e7f1f1ee7.bin and user:voxel_field_007882eac281945e7f1f1ee7.bin)
    - FAIL the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb [11.6, 4.3, 14.3, 18.4, 5.4, 18.0] m; shoulders that end sheer are found (7.4 m)
    - REGION PAGES: 2 FAILED

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 33856ec33 | pass | 121 | 3.1 | 0 |
| test_great_water_word | 33856ec33 | pass | 249 | 4.7 | 0 |
| test_shore_landings | 33856ec33 | pass | 167 | 3.2 | 0 |
| test_country_kept | 33856ec33 | pass | 582 | 5.1 | 0 |
