# Result idle_0101_2b-cures_gt4 (part, 18:12 UTC, 6 to come)
- branch: claude/cloud-gt4-2b-cures; run on cures; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 6 pass, 0 not green; SCRIPT ERROR 0

**MQ's 2b (b10f8c60) with the three cures on it, as two commits (63c80351bd); being played now.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_story_engine | - | PASS | 55 | 3.3 | 0 | - | cures |
| test_story_bots | - | PASS | 91 | 3.5 | 0 | - | cures |
| test_story_theme_words | - | PASS | 55 | 3.3 | 0 | - | cures |
| test_hamlet_board | - | PASS | 1109 | 6.1 | 0 | - | cures |
| test_hamlet_book | - | PASS | 298 | 3.6 | 0 | - | cures |
| test_free_goal | - | PASS | 487 | 6.4 | 0 | 2 | cures |

To come: test_errands_walked, test_every_script_loads, test_stories_journey, test_story_play_war, test_quest_where, test_card_words
