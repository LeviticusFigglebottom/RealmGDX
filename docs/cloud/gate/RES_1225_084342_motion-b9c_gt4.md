# Result 1225_084342_motion-b9c_gt4 (part, 09:08 UTC, 2 to come)
- branch: claude/prod-motion-ride; run on bd5ab63c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 0 not green; SCRIPT ERROR 0

**test_whistle_town: 4 of 4. Sixty whistles, two with no way for a horse, and all 58 others bring her,** the slowest in 25.2 s; on badc86013 five did not. From the three old places she comes in 15.9, 7.3 and 21.1 s.
The load, the horse's ride and the river country are green as well. test_valley_mounts runs alone on this box, first e6a20152c, then bd5ab63c0.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_horse_ride | - | PASS | 52 | 2.8 | 0 | - | bd5ab63c |
| test_every_script_loads | - | PASS | 146 | 2.9 | 0 | - | bd5ab63c |
| test_horse_river_country | - | PASS | 184 | 4.6 | 0 | 1415 | bd5ab63c |
| test_whistle_town | --fixed-fps 60 | PASS | 886 | 4.3 | 0 | 1414 | bd5ab63c |

To come: test_valley_mounts on e6a20152c, batch 9 alone, test_valley_mounts on bd5ab63c0
