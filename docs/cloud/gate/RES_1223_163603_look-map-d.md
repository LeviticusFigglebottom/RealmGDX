# Result 1223_163603_look-map-d (part, 16:40 UTC)
- branch: claude/prod-ui-compass-one @ 0a244926; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 0 red; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_player_screens | --fixed-fps 30 | PASS | 32 | 2.0 | 0 | - | 0a244926 |
| test_ten_screens_host | --fixed-fps 30 | PASS | 40 | 2.1 | 0 | - | 0a244926 |

To come: test_compass_goal, test_map_truth, test_playable_wave4_wiring, test_ws7_economy
