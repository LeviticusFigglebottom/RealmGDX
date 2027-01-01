# RES 0101_125431_weapons-swordb-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 15:44 UTC. claude/prod-weapons-sword-p4, **run on the branch's newest commit 11540d3b1** instead of 01053e0cb. **Taken by GT7, 15:18 UTC: test_post_feet, test_gear_grids.**
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- **test_gear_grids** (tools/gear_grids/tests, pytest): 30 passed in 55 s on 11540d3b1.
- **test_viewmodel_coverage, test_town_home_visits, test_prop_solids:** green on 11540d3b1 with GT10 already (RES_0101_130146), not run again.
- **test_drill_yard:** no suite of this name in the tree.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_post_feet | 11540d3b1 | pass | 117 | 3.6 | 0 |
