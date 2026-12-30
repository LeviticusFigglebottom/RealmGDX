# RES 1230_140158_slopes-seas2_gt7
- **FINAL**, GT7, 2026-12-30 16:14 UTC. claude/prod-slopes-seas 07c25abcc. **Taken by GT7, 14:04 UTC: test_great_water, test_great_water_word, test_region_plan.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- `test_great_water_word`, `test_region_plan`: green on 07c25abcc. `test_great_water`: stopped at 14:19 UTC, **no verdict**, for the newer 87e4b1161 (1230_141758), which I run now. Red rows shown by then:
    - FAIL frozen medium seed 1: 317 landings, all of them walkable from the water and on into the land (4 not, 0 of them shut in above)
    - FAIL frozen medium seed 1: 5 places, no town, road, site or house in the water (1)
    - FAIL frozen medium seed 1: the plan is sound ["hamlet \'hamlet_5\': node \'hamlet_5\' does not exist", "hamlet \'hamlet_5\' is not reachable from the hub by road", "the highroad from gate \'gate_west\' stops at \'hamlet_4\', not on the valley\'s edge"]
    - FAIL frozen small seed 3: the plan is sound ["the highroad from gate \'gate_east\' stops at \'hamlet_4\', not on the valley\'s edge"]
    - FAIL temperate medium seed 1: 92 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
    - FAIL temperate medium seed 1: 5 places, no town, road, site or house in the water (1)
    - FAIL temperate medium seed 1: the plan is sound ["hamlet \'hamlet_5\': node \'hamlet_5\' does not exist", "hamlet \'hamlet_5\' is not reachable from the hub by road", "the highroad from gate \'gate_west\' stops at \'hamlet_4\', not on the valley\'s edge"]

## Red
- `test_great_water` rc -15, 800 s, 0 SCRIPT ERROR, peak 3315 MB, 1 beside at start
    - FAIL frozen medium seed 1: 317 landings, all of them walkable from the water and on into the land (4 not, 0 of them shut in above)
    - FAIL frozen medium seed 1: 5 places, no town, road, site or house in the water (1)
    - FAIL frozen medium seed 1: the plan is sound ["hamlet \'hamlet_5\': node \'hamlet_5\' does not exist", "hamlet \'hamlet_5\' is not reachable from the hub by road", "the highroad from gate \'gate_west\' stops at \'hamlet_4\', not on the valley\'s edge"]
    - FAIL frozen small seed 3: the plan is sound ["the highroad from gate \'gate_east\' stops at \'hamlet_4\', not on the valley\'s edge"]
    - FAIL temperate medium seed 1: 92 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
    - FAIL temperate medium seed 1: 5 places, no town, road, site or house in the water (1)
    - FAIL temperate medium seed 1: the plan is sound ["hamlet \'hamlet_5\': node \'hamlet_5\' does not exist", "hamlet \'hamlet_5\' is not reachable from the hub by road", "the highroad from gate \'gate_west\' stops at \'hamlet_4\', not on the valley\'s edge"]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_great_water_word | 07c25abcc | pass | 231 | 4.9 | 0 |
| test_region_plan | 07c25abcc | pass | 68 | 3.1 | yes |
