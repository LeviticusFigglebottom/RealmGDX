# Result 0101_084528_dungeons-mound2_gt10 (part, 4 to come, by GT10)
- branch: claude/prod-dungeons-lords @ 7b42c928; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 1 red at the first run, 4 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 08:55 UTC: test_first_looks, test_rumours_journey, test_howe_rumour, test_boss_signs, test_db_lord_sees, test_db_lord_told.** What is not named here is free.
For GT3: I took the last six of your seventeen, so that the lane has them sooner; please start at the front and leave them to me unless they have begun. They run beside at most two other games.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_looks | 7b42c928 | **FAIL** rc=1 | 44 | 3.7 | 0 |
| test_howe_rumour | 7b42c928 | pass | 56 | 3.6 | 0 |
| test_first_looks (once more) | 7b42c928 | **FAIL** rc=1 | 44 | 3.7 | 0 |

**test_first_looks** @ 7b42c928 (rc=1, 44 s)
```
FAIL FL1: 233 files draw: 29 on the list, 192 in the account; nobody knows of: ["res://world/dungeons/db/boss_signs.gd", "res://world/dungeons/db/db_barrow_refuge.gd", "res://world/dungeons/db/db_lord_thing.gd", "res://world/dungeons/db/howe_keeper.gd", "res://world/dungeons/db/lord_bowls.gd", "res://world/dungeons/db/lord_pieces.gd", "res://world/dungeons/db/lord_roost.gd", "res://world/dungeons/db/lord_ship.gd", "res://world/dungeons/db/lord_tide.gd", "res://world/dungeons/db/site_hung_load.gd", "res://world/dungeons/site/site_late_ways.gd", "res://world/dungeons/site/site_movers.gd"]
FIRST LOOKS 1 FAILED
```

**test_first_looks (once more)** @ 7b42c928 (rc=1, 44 s)
```
FAIL FL1: 233 files draw: 29 on the list, 192 in the account; nobody knows of: ["res://world/dungeons/db/boss_signs.gd", "res://world/dungeons/db/db_barrow_refuge.gd", "res://world/dungeons/db/db_lord_thing.gd", "res://world/dungeons/db/howe_keeper.gd", "res://world/dungeons/db/lord_bowls.gd", "res://world/dungeons/db/lord_pieces.gd", "res://world/dungeons/db/lord_roost.gd", "res://world/dungeons/db/lord_ship.gd", "res://world/dungeons/db/lord_tide.gd", "res://world/dungeons/db/site_hung_load.gd", "res://world/dungeons/site/site_late_ways.gd", "res://world/dungeons/site/site_movers.gd"]
FIRST LOOKS 1 FAILED
```
