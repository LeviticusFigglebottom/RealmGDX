# Result 1223_163603_look-map-d (final)
- branch: claude/prod-ui-compass-one @ 0a244926; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 6 pass, 0 red; SCRIPT ERROR 0

**All six green, no script error.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_player_screens | --fixed-fps 30 | PASS | 32 | 2.0 | 0 | - | 0a244926 |
| test_ten_screens_host | --fixed-fps 30 | PASS | 40 | 2.1 | 0 | - | 0a244926 |
| test_compass_goal | - | PASS | 87 | 3.4 | 0 | 122 | 0a244926 |
| test_map_truth | - | PASS | 180 | 3.7 | 0 | 244 | 0a244926 |
| test_playable_wave4_wiring | - | PASS | 95 | 3.1 | 0 | 122 | 0a244926 |
| test_ws7_economy | - | PASS | 107 | 3.4 | 0 | 244 | 0a244926 |
