# Result 1230_101752_perf-presets3_gt11b (whole, 10:36 UTC, by GT11's second session)
- branch: claude/prod-perf-presets @ ef5d811764; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **11 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 10:18 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_bench_ride | ef5d811764 | pass | 44 | 3.1 | 0 | 0 | 2 |
| test_config_validator_and_calendar_hud | ef5d811764 | pass | 45 | 3.1 | 0 | 1 | 2 |
| test_controls_remap_page | ef5d811764 | pass | 115 | 3.1 | 0 | 0 | 2 |
| test_every_script_loads | ef5d811764 | pass | 138 | 3.1 | 0 | 0 | 2 |
| test_graphics_auto | ef5d811764 | pass | 39 | 3.1 | 0 | 0 | 2 |
| test_l10n_string_table | ef5d811764 | pass | 38 | 3.1 | 0 | 2 | 2 |
| test_m6_integrated | ef5d811764 | RED | 43 | 3.1 | 0 | 1 | 2 |
| test_quality_chosen | ef5d811764 | pass | 39 | 3.1 | 0 | 0 | 2 |
| test_ui_safe_zone | ef5d811764 | pass | 66 | 3.7 | 0 | 1 | 2 |
| test_text_fit_largest | ef5d811764 | pass | 104 | 3.2 | 0 | 1 | 2 |
| test_player_words | ef5d811764 | pass | 133 | 4.5 | 0 | 1 | 1 |
| test_press_every_button | ef5d811764 | pass | 332 | 5.1 | 0 | 1 | 2 |

### test_m6_integrated, run 1: RED (exit 1)
```
FAIL [menu_settings_all_47_widgets]: got 57
PASSED=21313 FAILED=1
--- last lines
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
ERROR: 1 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
```

test_m6_integrated: one row of 21314, menu_settings_all_47_widgets: the settings have 57 things now, the test still counts to its old number.
