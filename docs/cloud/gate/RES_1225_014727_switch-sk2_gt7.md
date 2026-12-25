# RES 1225_014727_switch-sk2_gt7
- **FINAL**, GT7, 2026-12-25 03:55 UTC. claude/pc-country-on 4f0f99885. **Taken by GT7, 02:07 UTC: test_bout_and_guard, test_first_morning, test_region_safety, test_z_first_hour.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 5 suites.

- `test_region_safety` R1 is a time (the loading card came up 873 ms into the hold) with two games beside; it runs once more alone.
- `test_first_morning`, `test_bout_and_guard`, `test_z_first_hour` green on 4f0f99885.

## Red
- `test_region_safety` rc 1, 391 s, 0 SCRIPT ERROR, peak 4492 MB, 2 beside at start
    - FAIL R1 the loading card came up 873 ms into the 15772 ms hold and is gone once he is set down
    - REGION SAFETY: FAILED (83 passed, 1 failed)
- `test_region_safety` rc 0, 266 s, 0 SCRIPT ERROR, peak 4631 MB, alone **green this time**

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_bout_and_guard | 4f0f99885 | pass | 159 | 3.9 | yes |
| test_first_morning | 4f0f99885 | pass | 185 | 4.0 | yes |
| test_z_first_hour | 4f0f99885 | pass | 175 | 4.0 | yes |
