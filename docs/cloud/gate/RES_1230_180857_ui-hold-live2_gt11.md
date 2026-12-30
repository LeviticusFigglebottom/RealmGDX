# Result 1230_180857_ui-hold-live2_gt11 (part, 2 to come, 18:55 UTC, by GT11)
- branch: claude/prod-ui-holdings-live @ 809164a1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **8 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 18:18 UTC: test_every_script_loads, test_l10n_string_table, test_holdings_page, test_toast_whole, test_journal_wishes, test_story_wishes, test_n_household_page, test_m6_integrated, test_holdings_live, test_town_holdings, test_life_family_home.** What is not named here is free.

- **test_m6_integrated: one line of the test.** The join fd1ff84a ("48 preferences together") makes 48 settings; test_m6_integrated.gd:488 (menu_settings_all_47_widgets) still asks for 47. 21,327 other checks are green. Look at tests/grand_audit/test_grand_full_game_e2e.gd and tools/release_pkg/test_exported_exe_smoke.ps1 as well: f4605878 changed the same number in those two.

Still to come: test_holdings_live, test_life_family_home

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | 809164a1 | pass | 111 | 3.1 | 0 | 0 | 2 |
| test_l10n_string_table | 809164a1 | pass | 35 | 3.1 | 0 | 2 | 2 |
| test_holdings_page | 809164a1 | pass | 37 | 3.3 | 0 | 0 | 2 |
| test_toast_whole | 809164a1 | pass | 39 | 3.2 | 0 | 0 | 2 |
| test_journal_wishes | 809164a1 | pass | 35 | 3.1 | 0 | 0 | 2 |
| test_story_wishes | 809164a1 | pass | 180 | 4.8 | 0 | 0 | 2 |
| test_n_household_page | 809164a1 | pass | 126 | 4.5 | 0 | 0 | 2 |
| test_m6_integrated | 809164a1 | **FAIL** rc=1 | 41 | 3.1 | 0 | 2 | 2 |
| test_m6_integrated (again) | 809164a1 | **FAIL** rc=1 | 41 | 3.1 | 0 | 2 | 2 |
| test_town_holdings | 809164a1 | pass | 43 | 3.2 | 0 | 0 | 1 |

**test_m6_integrated** @ 809164a1 (rc=1, 41 s)
```
FAIL [menu_settings_all_47_widgets]: got 48
PASSED=21327 FAILED=1
```

**test_m6_integrated (again)** @ 809164a1 (rc=1, 41 s)
```
FAIL [menu_settings_all_47_widgets]: got 48
PASSED=21327 FAILED=1
```
