# RES 0101_140648_weapons-light3-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 14:24 UTC. claude/prod-weapons-waster-p4 382ac072e. **Taken by GT7, 14:14 UTC: test_overhaul_p2_perf_and_viewmodel, test_sk_marks_rules, test_viewmodel_coverage, test_rig, test_every_script_loads, test_hand_grip, test_weapon_fit.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_overhaul_p2_perf_and_viewmodel, two rows:**
- `shader.takes_light_as_the_body` counts how often the text "rig_light.gdshaderinc" stands in each shader and wants one. viewmodel_depth.gdshader has it twice: in the include (line 168) and in the comment at `skin_sun` (line 63, "(rig_light.gdshaderinc, v_skin)"). The include itself stands once. Change the comment, or let the row count `#include "res://shaders/include/rig_light.gdshaderinc"`.
- `dll.realm_voxel_bin_mirror_identical` is the old row: game_bin's Windows files are older than game/bin's, as on batch 11 (see RES_0101_121809).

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
| test_hand_grip | 382ac072e | pass | 60 | 3.6 | 0 |
| test_weapon_fit | 382ac072e | pass | 52 | 3.6 | 0 |
