# Result 1230_101752_perf-presets3_gt6 (complete, by GT6)
- branch: claude/prod-perf-presets @ ef5d8117; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 5

taken by GT6: suites test_every_script_loads, test_graphics_auto, test_quality_chosen, test_bench_ride, test_m6_integrated, test_config_validator_and_calendar_hud, test_l10n_string_table, test_controls_remap_page, 10:18 UTC. **What is not named here is free.**

- **test_m6_integrated**, one row: menu_settings_all_47_widgets "got 57". Prefs and everything else are green, no SCRIPT ERROR any more. The suite is green on a73f4df054 (another runner), so the ten widgets came with this branch: either the count in the test has to follow the new page, or some are built twice. Not looked into.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | ef5d8117 | pass | 138 | 3.2 | 0 |
| test_graphics_auto | ef5d8117 | pass | 42 | 3.2 | 0 |
| test_quality_chosen | ef5d8117 | pass | 44 | 3.2 | 0 |
| test_bench_ride | ef5d8117 | pass | 40 | 3.2 | 0 |
| test_m6_integrated | ef5d8117 | **FAIL** rc=1 | 46 | 3.3 | 0 |
| test_config_validator_and_calendar_hud | ef5d8117 | pass | 48 | 3.2 | 0 |
| test_l10n_string_table | ef5d8117 | pass | 46 | 3.2 | 0 |
| test_controls_remap_page | ef5d8117 | pass | 108 | 3.3 | 0 |

**test_m6_integrated** @ ef5d8117 (rc=1, 46 s)
```
FAIL [menu_settings_all_47_widgets]: got 57
PASSED=21313 FAILED=1
```
