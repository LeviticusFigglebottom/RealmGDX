# RES 1230_141758_slopes-seas3_gt7
- **FINAL**, GT7, 2026-12-30 15:57 UTC. claude/prod-slopes-seas 87e4b1161. **Taken by GT7, 14:18 UTC: test_great_water, test_region_plan, test_wide_country.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- `test_region_plan` (74 s) and `test_wide_country` (46 of 46, 185 s): green on 87e4b1161.
- **`test_great_water` run to its end (1379 s): six rows red, in five of the countries.** "the plan is sound" is green everywhere now; on 07c25abcc it was red for frozen medium 1, frozen small 3 and temperate medium 1 (that run was stopped, so there may have been more).

  | country | landings one cannot walk (of) | places in the water (of 5) |
  |---|---|---|
  | frozen medium, seed 1 | **4** of 227, 1 of them shut in above | **4** |
  | temperate medium, seed 1 | green | **3** |
  | temperate large, seed 2 | **1** of 86 | green |
  | hot medium, seed 1 | green | **4** |
  | hot large, seed 2 | **1** of 86 | green |

  Mind the third column: for frozen medium 1 and temperate medium 1 it said **1** on 07c25abcc and says 4 and 3 now. So the plan was made sound while more towns, roads or houses came to stand in the water.

## Red
- `test_great_water` rc 1, 1379 s, 0 SCRIPT ERROR, peak 3318 MB, 1 beside at start
    - FAIL frozen medium seed 1: 227 landings, all of them walkable from the water and on into the land (4 not, 1 of them shut in above)
    - FAIL frozen medium seed 1: 5 places, no town, road, site or house in the water (4)
    - FAIL temperate medium seed 1: 5 places, no town, road, site or house in the water (3)
    - FAIL temperate large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
    - FAIL hot medium seed 1: 5 places, no town, road, site or house in the water (4)
    - FAIL hot large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
    - SUMMARY 6 FAILED

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_region_plan | 87e4b1161 | pass | 74 | 3.1 | yes |
| test_wide_country | 87e4b1161 | pass | 185 | 3.2 | 0 |
