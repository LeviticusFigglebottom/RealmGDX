# Result 1230_180857_ui-hold-live2_gt11 (final, 19:26 UTC, by GT11)
- branch: claude/prod-ui-holdings-live @ 809164a1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **9 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 18:18 UTC: test_every_script_loads, test_l10n_string_table, test_holdings_page, test_toast_whole, test_journal_wishes, test_story_wishes, test_n_household_page, test_m6_integrated, test_holdings_live, test_town_holdings, test_life_family_home.** What is not named here is free.

- **test_m6_integrated: one line of the test.** The join fd1ff84a ("48 preferences together") makes 48 settings; test_m6_integrated.gd:488 (menu_settings_all_47_widgets) still asks for 47. 21,327 other checks are green. Look at tests/grand_audit/test_grand_full_game_e2e.gd and tools/release_pkg/test_exported_exe_smoke.ps1 as well: f4605878 changed the same number in those two.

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
| test_holdings_live | 809164a1 | **FAIL** rc=1 | 214 | 5.0 | 0 | 0 | 0 |
| test_life_family_home | 809164a1 | pass | 256 | 4.9 | 0 | 1 | 1 |
| test_holdings_live (again) | 809164a1 | **FAIL** rc=1 | 279 | 4.8 | 0 | 0 | 1 |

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

**test_holdings_live** @ 809164a1 (rc=1, 214 s)
```
  [FAIL] HL9 laid aside by its button it is gone, after a load too  -- [true, [{ "id": "house", "title": "A house of your own", "price": 200, "who": "Jory of Alilstead", "told_tick": 52132800, "where": "Eastgate Cottage", "sid": "valley", "pos": (30.84, 2.94, -11.59), "lacks": "", "had": false }, { "id": "holding", "title": "A holding, with rent to it", "price": 240, "who": "Ivo of Variador", "told_tick": 52129920, "where": "by the assize stone in the square", "sid": "valley", "pos": (4.78, 3.25, -12.04), "lacks": "", "had": false }]]
```

**test_holdings_live (again)** @ 809164a1 (rc=1, 279 s)
```
  [FAIL] HL9 laid aside by its button it is gone, after a load too  -- [true, [{ "id": "house", "title": "A house of your own", "price": 200, "who": "Jory of Alilstead", "told_tick": 52134240, "where": "Eastgate Cottage", "sid": "valley", "pos": (30.84, 2.94, -11.59), "lacks": "", "had": false }, { "id": "holding", "title": "A holding, with rent to it", "price": 240, "who": "Ivo of Variador", "told_tick": 52131360, "where": "by the assize stone in the square", "sid": "valley", "pos": (4.78, 3.25, -12.04), "lacks": "", "had": false }]]
```
