# Result 1225_063239_country-map9_gt4 (part, 07:18 UTC, 7 to come)
- branch: claude/prod-ui-country-map; run on d49463a6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 3 not green; SCRIPT ERROR 0

GT9 has test_quest_where to test_story_play_past; all the others run here.

**test_map_old_save, 18 of 19: the test's own reading, not the map. Proven.** MO4 reads the save with `bytes.get_string_from_ascii()`, and that ends at the first zero byte: the header `RLMSAVE\0` has one at place 7, so of 3,444,851 bytes seven letters are left and `"map_knowledge":` is never found. Cut out first (`bytes.slice(1718381, 1721516)`) the same text parses, 757 cells seen, no `fog_window`: the old save does hold a map of the first grid. Cure: put another byte for each zero before the reading, or find the place in the bytes. MO1 to MO3 are green for all three saves. A copy with that cure runs now, for the rows of MO4 behind it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_z_first_hour | - | PASS | 340 | 4.4 | 0 | 1414 | d49463a6 |
| test_map_old_save | - | RED (exit 1) | 357 | 4.5 | 0 | 4242 | d49463a6 |
| l10n_runtime_leak_audit | - | PASS | 63 | 2.9 | 0 | - | d49463a6 |
| test_map_truth | - | RED (exit 1) | 389 | 4.4 | 0 | 2828 | d49463a6 |
| test_place_book | - | RED (exit 1) | 378 | 4.4 | 0 | 1414 | d49463a6 |

test_map_old_save, the failing lines:
```
CHECK FAIL MO4: the old save holds a map of the first grid 
```

test_map_truth, the failing lines:
```
CHECK FAIL MT4: none of the 32 lines from a sign to its name runs through another name or sign, and none of a small place is long ["Belorgard over the sign of  (560.0, 380.0)", "Belorgard over the sign of  (420.0, 640.0)", "Belorgard over the sign of  (842.0, 540.0)", "Belorgard over the sign of Down the Meadow Road (842.0, 540.0)", "Down the Meadow Road through Gwyniford (560.0, 380.0)", "Belorgard over the sign of  (560.0, 380.0)"]
CHECK FAIL MT11: the share he has seen is said 1
```

test_place_book, the failing lines:
```
CHECK FAIL PB5: the quick save brings all of it back [["heard", "seen", "been", "hint", (462.7907, 10.72097), (463.0, 24.73569, 11.0), 1, true], ["heard", "seen", "been", "hint", (462.7907, 10.72097), (463.0, 24.2507, 11.0), 1, true]]
```

To come: test_free_goal, test_map_country, test_map_rim, test_compass_goal, test_player_screens, test_player_words, t_map_old
