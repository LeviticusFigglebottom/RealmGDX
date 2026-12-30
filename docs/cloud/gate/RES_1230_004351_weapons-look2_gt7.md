# RES 1230_004351_weapons-look2_gt7
- **in work, 1 to go**, GT7, 2026-12-30 06:17 UTC. claude/prod-weapons-r29 9e9ed5384. **Taken by GT7, 06:04 UTC: test_every_script_loads, test_combat_feedback_vfx, test_combat_impact_feel, test_blood, test_impact_feel, test_drop_words, test_weapon_fit, test_combat_feel_integrated, test_overhaul_p6b_live_combat, test_overhaul_p2_perf_and_viewmodel.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **7 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- With the open suites of the same lane's older requests 1229_234057_weapons-steel (8bb0df89f) and 1229_235736_weapons-sparks (4512f289e): this commit holds both.
- `test_impact_feel` does not exist on 9e9ed5384; `test_combat_impact_feel` is likely meant and is in the list.
- `test_overhaul_p2_perf_and_viewmodel`: one row, `dll.realm_voxel_bin_mirror_identical`: known, it compares the Windows library with its mirrored copy and is not this lane's (told several times on the hub).

## Red
- `test_overhaul_p2_perf_and_viewmodel` rc 1, 38 s, 0 SCRIPT ERROR, peak 3185 MB, 1 beside at start
    - FAIL [dll.realm_voxel_bin_mirror_identical]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_combat_feedback_vfx | 9e9ed5384 | pass | 2 | 0.0 | 0 |
| test_combat_impact_feel | 9e9ed5384 | pass | 38 | 3.2 | 0 |
| test_every_script_loads | 9e9ed5384 | pass | 114 | 3.2 | 0 |
| test_blood | 9e9ed5384 | pass | 40 | 3.2 | 0 |
| test_weapon_fit | 9e9ed5384 | pass | 56 | 3.2 | 0 |
| test_drop_words | 9e9ed5384 | pass | 108 | 4.3 | 0 |
| test_combat_feel_integrated | 9e9ed5384 | pass | 38 | 3.2 | yes |
