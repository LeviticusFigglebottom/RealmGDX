# RES 1229_213549_perf-rest_gt7
- **in work, 7 to go**, GT7, 2026-12-29 21:45 UTC. claude/prod-perf-r29 0ae06a04e. **Taken by GT7, 21:38 UTC: test_unseen_rest, test_figure_bones, test_companion_pose, test_crowd_leaves, test_voxel_rig, test_rig, test_road_life_model, test_road_life_journey, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_voxel_rig` does not exist on 0ae06a04e: not run.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_figure_bones | 0ae06a04e | pass | 54 | 3.3 | 0 |
