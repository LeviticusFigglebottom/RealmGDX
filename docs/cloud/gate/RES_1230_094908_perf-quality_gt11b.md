# Result 1230_094908_perf-quality_gt11b (part, 10 to come, 09:52 UTC, by GT11's second session)
- branch: claude/prod-perf-quality @ 3a80c1f2bd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **4 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 09:49 UTC: the suites named here; what nobody has named is free.

Still to come: test_l10n_pseudo_screens, test_leaving_asks, test_m6_integrated, test_overhaul_p1_ui_detox, test_overhaul_p2_perf_and_viewmodel, test_pad_reach_all_screens, test_player_words, test_press_every_button, test_quality_chosen, test_text_fit_largest

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_config_validator_and_calendar_hud | 3a80c1f2bd | pass | 38 | 3.1 | 0 | 1 | 2 |
| test_controls_remap_page | 3a80c1f2bd | pass | 103 | 3.1 | 0 | 0 | 2 |
| test_every_script_loads | 3a80c1f2bd | pass | 110 | 3.1 | 0 | 0 | 2 |
| test_list_guard | 3a80c1f2bd | no such suite on this commit |  |  |  |  |  |
| test_l10n_string_table | 3a80c1f2bd | pass | 32 | 3.1 | 0 | 2 | 2 |
