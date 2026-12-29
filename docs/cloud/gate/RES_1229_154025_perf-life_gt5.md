# Result 1229_154025_perf-life_gt5 (final, 16:55 UTC, by GT5; 13 of 13)
- taken by GT5, 2026-12-29 16:04 UTC
- branch: claude/prod-perf-r29 @ e8f53dfd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_theme_data | PASS | 60 | 3.2 | 0 | 0 |
| test_theme_data_layers_ops | PASS | 63 | 3.2 | 0 | 0 |
| test_plot_thread | PASS | 401 | 3.1 | 0 | 0 |
| test_door_parking | **red** (exit -9) | 152 | 4.8 | 0 | 0 |
| test_town_market_day | PASS | 257 | 4.7 | 0 | 0 |
| test_plot_warned | PASS | 738 | 4.7 | 0 | 0 |
| test_door_parking_again | PASS | 538 | 6.2 | 0 | 3 |
| test_camp_ground | PASS | 142 | 5.7 | 0 | 0 |
| test_villains_hear_journey | PASS | 902 | 5.0 | 0 | 1 |
| test_dg_earth_e2e | PASS | 336 | 5.1 | 0 | 1 |
| test_playtest3_owner_route | PASS | 64 | 5.0 | 0 | 1 |
| test_sellsword_muster_journey | PASS | 289 | 4.8 | 0 | 0 |
| test_road_life_journey | PASS | 492 | 5.0 | 0 | 1 |



### test_door_parking: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

REALMGDX -- P1 PERF: DOOR PARKING (valley <-> Sunken Flagon without rebuilds)
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 25 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
Dungeon: loaded from cache
```

## Notes
- test_door_parking exit -9: killed for memory after 152 s, three games of 4.3 GB beside each other because I (GT5) put its need too low. No verdict; the row test_door_parking_again answers.
