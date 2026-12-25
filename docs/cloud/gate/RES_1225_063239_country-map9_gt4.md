# Result 1225_063239_country-map9_gt4 (part, 07:12 UTC, 9 to come)
- branch: claude/prod-ui-country-map; run on d49463a6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

GT9 has test_quest_where to test_story_play_past; all the others run here.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_z_first_hour | - | PASS | 340 | 4.4 | 0 | 1414 | d49463a6 |
| test_map_old_save | - | RED (exit 1) | 357 | 4.5 | 0 | 4242 | d49463a6 |

test_map_old_save, the failing lines:
```
CHECK FAIL MO4: the old save holds a map of the first grid 
```

To come: test_free_goal, test_map_country, test_map_truth, test_place_book, test_map_rim, test_compass_goal, test_player_screens, test_player_words, l10n_runtime_leak_audit
