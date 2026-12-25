# Result 1225_095753_weapons_gt4 (final)
- branch: claude/prod-weapons-cloak; run on 7df82747; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

**test_throwing, 34 of 35: only the planted row** ("FAR wpn.thrown.knife, planted, by where the lens is as it leaves": it comes down where it was sent, so the plant does not show). The lane has cured that very row in 50e7773f4 ("the planted throw that goes by where the lens is needs the lens that goes home as well") on claude/prod-weapons-watch; this branch, claude/prod-weapons-cloak, does not hold it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_throwing | --fixed-fps 60 | RED (exit 1) | 208 | 3.9 | 0 | 1414 | 7df82747 |
| test_shot_as_drawn | - | PASS | 315 | 3.9 | 0 | 1414 | 7df82747 |
| test_aim_clear | --fixed-fps 60 | PASS | 329 | 3.9 | 0 | 1414 | 7df82747 |

test_throwing, the failing lines:
```
CHECK FAIL FAR wpn.thrown.knife, tp, planted, by where the lens is as it leaves: and there it comes down (31.18232, 2.745372, 47.05605) on ValleyTerrainCollision:<StaticBody3D#1151705550618>, sent (-0.160443, 4.989881, 23.47499) from (31.37501, 3.820391, 18.8625); the feather (31.18232, 2.745369, 47.05551), reckoned (-0.160443, 4.989881, 23.47499) from (31.37501, 3.820391, 18.8625)
```
