# RES 1229_213549_perf-rest_gt7
- **in work, 1 to go**, GT7, 2026-12-29 21:55 UTC. claude/prod-perf-r29 0ae06a04e. **Taken by GT7, 21:38 UTC: test_unseen_rest, test_figure_bones, test_companion_pose, test_crowd_leaves, test_voxel_rig, test_rig, test_road_life_model, test_road_life_journey, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_voxel_rig` does not exist on 0ae06a04e: not run.
- `test_rig` "stairs" is old: the same words on 86ae59887d and fed5ee5cde (RES_1229_153850_ui-r29a_gt6). The cure is on claude/prod-motion-r29 (d487f9c61), green there; this branch does not have it yet.

## Red
- `test_rig` rc 1, 68 s, 0 SCRIPT ERROR, peak 3316 MB, 1 beside at start
    - FAIL stairs
    - FAILED stairs: walked up six 4-voxel stairs (y 0.509, want 1.500)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_figure_bones | 0ae06a04e | pass | 54 | 3.3 | 0 |
| test_companion_pose | 0ae06a04e | pass | 42 | 3.2 | 0 |
| test_unseen_rest | 0ae06a04e | pass | 112 | 3.3 | 0 |
| test_crowd_leaves | 0ae06a04e | pass | 74 | 3.3 | 0 |
| test_road_life_model | 0ae06a04e | pass | 82 | 3.3 | 0 |
| test_every_script_loads | 0ae06a04e | pass | 147 | 3.3 | 0 |
