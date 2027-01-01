# RES 0101_140648_weapons-light3-p4_gt7
- **in work, 2 to go**, GT7, 2027-01-01 14:22 UTC. claude/prod-weapons-waster-p4 382ac072e. **Taken by GT7, 14:14 UTC: test_overhaul_p2_perf_and_viewmodel, test_sk_marks_rules, test_viewmodel_coverage, test_rig, test_every_script_loads, test_hand_grip, test_weapon_fit.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_overhaul_p2_perf_and_viewmodel` rc 2, 34 s, 0 SCRIPT ERROR, peak 3584 MB, 1 beside at start
    - FAIL [dll.realm_voxel_bin_mirror_identical]
    - FAIL [shader.takes_light_as_the_body]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_sk_marks_rules | 382ac072e | pass | 34 | 3.6 | 0 |
| test_viewmodel_coverage | 382ac072e | pass | 46 | 3.6 | 0 |
| test_rig | 382ac072e | pass | 52 | 3.6 | 0 |
| test_every_script_loads | 382ac072e | pass | 123 | 3.6 | 0 |
