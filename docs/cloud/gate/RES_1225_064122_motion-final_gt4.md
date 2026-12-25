# Result 1225_064122_motion-final_gt4 (part, 06:55 UTC, 2 to come)
- branch: claude/prod-motion-ride; run on 7707490c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_horse_river_country | - | PASS | 232 | 4.6 | 0 | 1415 | 7707490c |
| test_saddle_fight | --fixed-fps 60 | PASS | 85 | 2.8 | 0 | - | 7707490c |

To come: test_dismount_hillside, test_wild_country_places
