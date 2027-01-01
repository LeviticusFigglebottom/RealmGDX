# Result 0101_044042_interface-ontip1-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-on-tip @ f0f850e7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **10 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 1

**Taken by GT9, 04:46 UTC: test_every_script_loads, test_goal_plate, test_hud_layout, test_hurt_and_fight, test_mouse_business, test_press_every_button, test_prompt_fits, test_site_readings, test_task_card_live, test_toast_whole, test_trade_window.** What is not named here is free.

**test_goal_plate: 10 of 10 checks green, red for one SCRIPT ERROR, and GP3 was not checked at all.** GP3 gathers the longest goals from `quests/data/orientation.json` by keys that begin with "objective"; since QUESTS' first line came into the joined tree the file has none (two steps, "yard" and "home", without one), the list is empty and line 132 reads `all[0]`. No fault of the plate seen, but the largest text is not measured with real goals any more. Cure: take the line's goals from where OrientationLine keeps its words now.

**All eleven are through: ten green, and test_goal_plate only for its own list (see above; the lane has mended it in 808ab223).**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | f0f850e7 | pass | 140 | 3.6 | 0 |
| test_goal_plate | f0f850e7 | **FAIL** rc=99 | 44 | 3.6 | 1 |
| test_hud_layout | f0f850e7 | pass | 44 | 3.6 | 0 |
| test_hurt_and_fight | f0f850e7 | pass | 110 | 4.9 | 0 |
| test_mouse_business | f0f850e7 | pass | 153 | 4.9 | 0 |
| test_press_every_button | f0f850e7 | pass | 319 | 6.0 | 0 |
| test_prompt_fits | f0f850e7 | pass | 118 | 4.9 | 0 |
| test_site_readings | f0f850e7 | pass | 114 | 4.9 | 0 |
| test_task_card_live | f0f850e7 | pass | 120 | 4.9 | 0 |
| test_toast_whole | f0f850e7 | pass | 44 | 3.6 | 0 |
| test_trade_window | f0f850e7 | pass | 50 | 3.7 | 0 |

**test_goal_plate** @ f0f850e7 (rc=99, 44 s)
```
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array[String]')
```
