# RES 1230_135106_slopes-seas_gt7
- **in work, 4 to go**, GT7, 2026-12-30 14:13 UTC. claude/prod-slopes-seas 33856ec33. **Taken by GT7, 13:51 UTC: test_every_script_loads, test_great_water, test_great_water_word, test_region_plan, test_region_pages, test_shore_landings, test_country_kept, test_wide_country.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_great_water`, stopped at 14:05 UTC and **no verdict**: 1230_140158 asks for it, `test_great_water_word` and `test_region_plan` on the newer 07c25abcc, which I run next. Red rows it had shown by then on 33856ec33:
    - FAIL frozen medium seed 1: 317 landings, all of them walkable from the water and on into the land (4 not, 0 of them shut in above)
    - FAIL frozen medium seed 1: 5 places, no town, road, site or house in the water (1)
    - FAIL frozen medium seed 1: the plan is sound ["hamlet \'hamlet_5\': node \'hamlet_5\' does not exist", "hamlet \'hamlet_5\' is not reachable from the hub by road", "the highroad from gate \'gate_west\' stops at \'hamlet_4\', not on the valley\'s edge"]

## Red
- `test_great_water` rc -15, 354 s, 0 SCRIPT ERROR, peak 3294 MB, 1 beside at start
    - FAIL frozen medium seed 1: 317 landings, all of them walkable from the water and on into the land (4 not, 0 of them shut in above)
    - FAIL frozen medium seed 1: 5 places, no town, road, site or house in the water (1)
    - FAIL frozen medium seed 1: the plan is sound ["hamlet \'hamlet_5\': node \'hamlet_5\' does not exist", "hamlet \'hamlet_5\' is not reachable from the hub by road", "the highroad from gate \'gate_west\' stops at \'hamlet_4\', not on the valley\'s edge"]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 33856ec33 | pass | 121 | 3.1 | 0 |
| test_great_water_word | 33856ec33 | pass | 249 | 4.7 | 0 |
