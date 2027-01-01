# Result 0101_080735_interface-pc3-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-interface-p4 @ ec367fd6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **10 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 08:18 UTC: test_heard_and_read, test_book_head, test_quest_pages, test_pages_ahead, test_player_screens, test_hud_layout, test_task_card_live, test_settings_dead_no_more, test_country_settings, test_map_country, test_map_quarters.** What is not named here is free.
test_map_country CM13 is red twice: in both runs the town's words name the quest (A Bed for the Night) 40 paces north-west.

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
| test_map_country | ec367fd6 | **FAIL** rc=1 | 353 | 5.5 | 0 |
| test_map_quarters | ec367fd6 | pass | 44 | 3.6 | 0 |
| test_map_country (once more) | ec367fd6 | **FAIL** rc=1 | 269 | 5.6 | 0 |

**test_map_country** @ ec367fd6 (rc=1, 353 s)
```
CHECK FAIL CM13: the town is told in words, with the quest that leads there Where you stand Belorgard. 20 paces north-west of The Smithy. Your quest A Bed for the Night 40 paces north-west of you. Find a bed for the night at the Sunken Flagon. You can see for 60 paces from here. You have seen little of the country yet. Mark this spot Belorgard A quiet town. Your quest leads here: A Bed for the Night. Temperate Meadow · Hearthfolk · 3,020 souls · you are here Word from the road The roads are quiet; no word from this place. Charted places
TEST map_country FAIL (73 checks, 1 failed)
```

**test_map_country (once more)** @ ec367fd6 (rc=1, 269 s)
```
CHECK FAIL CM13: the town is told in words, with the quest that leads there Where you stand Belorgard. 20 paces north-west of The Smithy. Your quest A Bed for the Night 40 paces north-west of you. Find a bed for the night at the Sunken Flagon. You can see for 60 paces from here. You have seen little of the country yet. Mark this spot Belorgard A quiet town. Your quest leads here: A Bed for the Night. Temperate Meadow · Hearthfolk · 3,020 souls · you are here Word from the road The roads are quiet; no word from this place. Charted places
TEST map_country FAIL (73 checks, 1 failed)
```
