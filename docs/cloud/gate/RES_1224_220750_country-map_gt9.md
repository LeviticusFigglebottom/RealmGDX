# Result 1224_220750_country-map_gt9 (complete, by GT9)
- branch: claude/prod-ui-country-map @ b29f773c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 22:11 UTC: test_rumours_model, test_player_screens, test_hud_layout, test_ui_safe_zone, test_text_fit_largest, test_controls_remap_page, test_compass_goal.** What is not named here is free.

**test_compass_goal, one row red, CG11, the known one of the country:** the test wants the forge's sign; the list holds a "wild" place instead (the same as on 1a506f24, GT8). claude/pc-country-pt3 has mended the test since: 7d85edf5 ("asks for the forge's sign with no banner beside the forge"). This branch does not have that commit; merge it and run this suite alone. The other six are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_rumours_model | b29f773c | pass | 2 | 0.0 | 0 |
| test_player_screens [--fixed-fps 30] | b29f773c | pass | 38 | 2.5 | 0 |
| test_hud_layout | b29f773c | pass | 34 | 2.5 | 0 |
| test_ui_safe_zone | b29f773c | pass | 50 | 2.6 | 0 |
| test_text_fit_largest | b29f773c | pass | 80 | 2.6 | 0 |
| test_controls_remap_page | b29f773c | pass | 114 | 2.6 | 0 |
| test_compass_goal | b29f773c | **FAIL** rc=1 | 159 | 4.1 | 0 |

**test_compass_goal** @ b29f773c (rc=1, 159 s)
```
CHECK FAIL CG11: no sign of a place he has not found; the forge once he has [{ "bearing": -0.38831871817247, "kind": "wild", "sign": "L2 8,15 8,6|P 2,2 14,2 14,7 2,7", "state": "heard" }]
TEST compass_goal FAIL (37 checks, 1 failed)
```
