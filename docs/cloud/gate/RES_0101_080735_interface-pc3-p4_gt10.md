# Result 0101_080735_interface-pc3-p4_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-interface-p4 @ ec367fd6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **10 suites green, 0 red at the first run, 1 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 08:18 UTC: test_heard_and_read, test_book_head, test_quest_pages, test_pages_ahead, test_player_screens, test_hud_layout, test_task_card_live, test_settings_dead_no_more, test_country_settings, test_map_country, test_map_quarters.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_heard_and_read | ec367fd6 | pass | 130 | 4.8 | 0 |
| test_book_head | ec367fd6 | pass | 159 | 4.9 | 0 |
| test_quest_pages | ec367fd6 | pass | 42 | 3.2 | 0 |
| test_pages_ahead | ec367fd6 | pass | 155 | 4.7 | 0 |
| test_player_screens [--fixed-fps 30] | ec367fd6 | pass | 50 | 3.7 | 0 |
| test_hud_layout | ec367fd6 | pass | 46 | 3.7 | 0 |
| test_task_card_live | ec367fd6 | pass | 128 | 4.9 | 0 |
| test_settings_dead_no_more | ec367fd6 | pass | 44 | 3.7 | 0 |
| test_country_settings | ec367fd6 | pass | 251 | 3.9 | 0 |
| test_map_quarters | ec367fd6 | pass | 44 | 3.6 | 0 |

