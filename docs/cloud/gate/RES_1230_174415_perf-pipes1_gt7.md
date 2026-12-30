# RES 1230_174415_perf-pipes1_gt7
- **FINAL**, GT7, 2026-12-30 17:56 UTC. claude/prod-perf-pipes 2ab638672. **Taken by GT7, 17:46 UTC: test_msaa_told, test_quality_chosen, test_first_look, test_overhaul_p2_perf_and_viewmodel, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_overhaul_p2_perf_and_viewmodel`, 165 of 166: the one red row `dll.realm_voxel_bin_mirror_identical` is known on every branch and not this one's: it compares the Windows library in game/bin with its older committed copy in game_bin (RES_1230_094908_perf-quality_gt11b).

## Red
- `test_overhaul_p2_perf_and_viewmodel` rc 1, 36 s, 0 SCRIPT ERROR, peak 3172 MB, 1 beside at start
    - FAIL [dll.realm_voxel_bin_mirror_identical]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_msaa_told | 2ab638672 | pass | 36 | 3.2 | 0 |
| test_quality_chosen | 2ab638672 | pass | 38 | 3.2 | 0 |
| test_first_look | 2ab638672 | pass | 141 | 4.8 | 0 |
| test_every_script_loads | 2ab638672 | pass | 112 | 3.2 | 0 |
