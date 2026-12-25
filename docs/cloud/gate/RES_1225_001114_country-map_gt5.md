# Result 1225_001114_country-map_gt5 (final, 03:31 UTC, by GT5; 11 of 11)
- taken by GT5, 2026-12-25 03:00 UTC
- branch: claude/prod-ui-country-map @ e72fd72e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_map_wide | PASS | 5 | 0.2 | 0 | 0 |
| test_place_signs | PASS | 62 | 2.5 | 0 | 0 |
| test_compass_goal | PASS | 190 | 3.7 | 0 | 1 |
| test_rumours_model | PASS | 2 | 0.1 | 0 | 0 |
| test_map_old_save | PASS | 306 | 4.2 | 0 | 1 |
| test_place_book | PASS | 493 | 4.1 | 0 | 1 |
| test_rumours_journey | PASS | 279 | 4.2 | 0 | 1 |
| test_whole_notices | PASS | 59 | 2.5 | 0 | 0 |
| test_wild_places_journey | PASS | 360 | 4.2 | 0 | 1 |
| test_every_script_loads | PASS | 204 | 2.5 | 0 | 0 |
| test_pages_ahead | PASS | 169 | 3.6 | 0 | 1 |



## Notes
- From here on these rows run on 0acb6255 (the newest commit of claude/prod-ui-country-map; e72fd72e, the sha asked for, is in it): test_compass_goal, test_every_script_loads, test_map_old_save, test_map_wide, test_pages_ahead, test_place_book, test_place_signs, test_rumours_journey, test_rumours_model, test_whole_notices, test_wild_places_journey.
