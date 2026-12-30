# Result 1230_093540_perf-presets2_gt13 (part, 2 to come, 09:40 UTC, by GT13)
- branch: claude/prod-perf-presets @ 8b3be8b585; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 09:35 UTC: test_every_script_loads, test_graphics_auto, test_bench_ride, test_m6_integrated, test_l10n_string_table, test_config_validator_and_calendar_hud, test_overhaul_p2_perf_and_viewmodel, test_m6_integrated on a73f4df054, test_overhaul_p2_perf_and_viewmodel on a73f4df054.** What is not named here is free.
- **5 pass, 2 not, 2 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 3

Still to come: test_every_script_loads, test_overhaul_p2_perf_and_viewmodel on a73f4df054

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_graphics_auto | 8b3be8b585 | PASS | 41 | 3.1 | 1 | 0 |
| test_bench_ride | 8b3be8b585 | PASS | 41 | 3.1 | 1 | 0 |
| test_config_validator_and_calendar_hud | 8b3be8b585 | PASS | 41 | 3.1 | 2 | 0 |
| test_m6_integrated | 8b3be8b585 | **red** | 48 | 3.1 | 1 | 0 |
| test_l10n_string_table | 8b3be8b585 | PASS | 43 | 3.1 | 1 | 0 |
| test_overhaul_p2_perf_and_viewmodel | 8b3be8b585 | **red** | 42 | 3.1 | 2 | 0 |
| test_m6_integrated on a73f4df054 | a73f4df054 | PASS | 49 | 3.1 | 2 | 0 |

### test_m6_integrated
```
FAIL [prefs_8_groups]: got 9
FAIL [menu_settings_all_46_widgets]: got 57
PASSED=21352 FAILED=2
```

### test_overhaul_p2_perf_and_viewmodel
```
FAIL [dll.realm_voxel_bin_mirror_identical]
```
