# Result 0101_044042_interface-ontip1-p4_gt9 (part, 7 to come, by GT9)
- branch: claude/prod-interface-on-tip @ f0f850e7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 7 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT9, 04:46 UTC: test_every_script_loads, test_goal_plate, test_hud_layout, test_hurt_and_fight, test_mouse_business, test_press_every_button, test_prompt_fits, test_site_readings, test_task_card_live, test_toast_whole, test_trade_window.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | f0f850e7 | pass | 140 | 3.6 | 0 |
| test_goal_plate | f0f850e7 | **FAIL** rc=99 | 44 | 3.6 | 1 |
| test_hud_layout | f0f850e7 | pass | 44 | 3.6 | 0 |
| test_toast_whole | f0f850e7 | pass | 44 | 3.6 | 0 |

**test_goal_plate** @ f0f850e7 (rc=99, 44 s)
```
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array[String]')
```
