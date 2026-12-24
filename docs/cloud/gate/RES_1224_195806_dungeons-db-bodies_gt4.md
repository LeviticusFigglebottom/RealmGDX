# Result 1224_195806_dungeons-db-bodies_gt4 (part, 20:37 UTC, 3 to come)
- branch: claude/cloud-db-bodies; run on 3c5d6760; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 150 | 2.3 | 0 | - | 3c5d6760 |
| test_db_mouths_walk | --fixed-fps 60 | PASS | 116 | 2.6 | 0 | - | 3c5d6760 |

To come: test_db_mouths, test_site_dungeon_entrance, test_region_entrances
