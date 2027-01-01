# Result 0101_084528_dungeons-mound2_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-dungeons-lords @ 7b42c928; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 3 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 08:55 UTC: test_first_looks, test_rumours_journey, test_howe_rumour, test_boss_signs, test_db_lord_sees, test_db_lord_told.** What is not named here is free.
For GT3: I took the last six of your seventeen, so that the lane has them sooner; please start at the front and leave them to me unless they have begun. They run beside at most two other games.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_looks | 7b42c928 | **FAIL** rc=1 | 44 | 3.7 | 0 |
| test_rumours_journey | 7b42c928 | **FAIL** rc=1 | 201 | 5.1 | 0 |
| test_howe_rumour | 7b42c928 | pass | 56 | 3.6 | 0 |
| test_boss_signs | 7b42c928 | **FAIL** rc=1 | 58 | 3.6 | 0 |
| test_db_lord_sees | 7b42c928 | pass | 412 | 4.4 | 0 |
| test_db_lord_told | 7b42c928 | pass | 367 | 4.5 | 0 |
| test_first_looks (once more) | 7b42c928 | **FAIL** rc=1 | 44 | 3.7 | 0 |
| test_boss_signs (once more) | 7b42c928 | **FAIL** rc=1 | 40 | 3.6 | 0 |
| test_rumours_journey (once more) | 7b42c928 | **FAIL** rc=1 | 160 | 5.3 | 0 |

**test_first_looks** @ 7b42c928 (rc=1, 44 s)
```
FAIL FL1: 233 files draw: 29 on the list, 192 in the account; nobody knows of: ["res://world/dungeons/db/boss_signs.gd", "res://world/dungeons/db/db_barrow_refuge.gd", "res://world/dungeons/db/db_lord_thing.gd", "res://world/dungeons/db/howe_keeper.gd", "res://world/dungeons/db/lord_bowls.gd", "res://world/dungeons/db/lord_pieces.gd", "res://world/dungeons/db/lord_roost.gd", "res://world/dungeons/db/lord_ship.gd", "res://world/dungeons/db/lord_tide.gd", "res://world/dungeons/db/site_hung_load.gd", "res://world/dungeons/site/site_late_ways.gd", "res://world/dungeons/site/site_movers.gd"]
FIRST LOOKS 1 FAILED
```

**test_rumours_journey** @ 7b42c928 (rc=1, 201 s)
```
FAIL RJ4 Marta tells a rumour: her line, a journal line, a toast, a mark in her words  [ | mark:  | subject  | [false, 0, false, 0, 0, 0, ""]]
FAIL RJ5 Marta tells at most 3 a day, then retells  [told 0 last ]
FAIL RJ6 walking there resolves the rumour and rewords its mark  [ -> : ]
FAIL RJ8 a trader sells the valley's map: paid once, every road and its band revealed  [marta_quillfeather ["scene:row:who", "scene:row:bed", "farewell"] coin 130 -> 130 -> 130 cells 161 -> 161]
FAIL RJ10 quick load brings back the map and the rumour book as saved  [map 5aa85f6d/5aa85f6d book 0b82df4c/0b82df4c]
```

**test_boss_signs** @ 7b42c928 (rc=1, 58 s)
```
CHECK FAIL BS1 three words or fewer for every stroke [["last_procession (hall)", "past_the_bier", 0, "Out of its way!", 1.18125, true, "Out of its way!"], ["last_procession (hall)", "past_the_bier", 1, "Out of its way!", 1.125, true, "Out of its way!"], ["last_procession (hall)", "along_the_floor", 2, "Out of its way!", 1.06875, true, "Out of its way!"], ["house_founder", "toll", 0, "On the fifth toll!", 2.4, false, "On the fifth toll!"], ["house_founder", "toll", 1, "On the fifth toll!", 2.4, false, "On the fifth toll!"]]
TEST boss_signs FAIL (15 checks, 1 failed)
```

**test_first_looks (once more)** @ 7b42c928 (rc=1, 44 s)
```
FAIL FL1: 233 files draw: 29 on the list, 192 in the account; nobody knows of: ["res://world/dungeons/db/boss_signs.gd", "res://world/dungeons/db/db_barrow_refuge.gd", "res://world/dungeons/db/db_lord_thing.gd", "res://world/dungeons/db/howe_keeper.gd", "res://world/dungeons/db/lord_bowls.gd", "res://world/dungeons/db/lord_pieces.gd", "res://world/dungeons/db/lord_roost.gd", "res://world/dungeons/db/lord_ship.gd", "res://world/dungeons/db/lord_tide.gd", "res://world/dungeons/db/site_hung_load.gd", "res://world/dungeons/site/site_late_ways.gd", "res://world/dungeons/site/site_movers.gd"]
FIRST LOOKS 1 FAILED
```

**test_boss_signs (once more)** @ 7b42c928 (rc=1, 40 s)
```
CHECK FAIL BS1 three words or fewer for every stroke [["last_procession (hall)", "past_the_bier", 0, "Out of its way!", 1.18125, true, "Out of its way!"], ["last_procession (hall)", "past_the_bier", 1, "Out of its way!", 1.125, true, "Out of its way!"], ["last_procession (hall)", "along_the_floor", 2, "Out of its way!", 1.06875, true, "Out of its way!"], ["house_founder", "toll", 0, "On the fifth toll!", 2.4, false, "On the fifth toll!"], ["house_founder", "toll", 1, "On the fifth toll!", 2.4, false, "On the fifth toll!"]]
TEST boss_signs FAIL (15 checks, 1 failed)
```

**test_rumours_journey (once more)** @ 7b42c928 (rc=1, 160 s)
```
FAIL RJ4 Marta tells a rumour: her line, a journal line, a toast, a mark in her words  [ | mark:  | subject  | [false, 0, false, 0, 0, 0, ""]]
FAIL RJ5 Marta tells at most 3 a day, then retells  [told 0 last ]
FAIL RJ6 walking there resolves the rumour and rewords its mark  [ -> : ]
FAIL RJ8 a trader sells the valley's map: paid once, every road and its band revealed  [marta_quillfeather ["scene:row:who", "scene:row:bed", "farewell"] coin 130 -> 130 -> 130 cells 161 -> 161]
FAIL RJ10 quick load brings back the map and the rumour book as saved  [map 5aa85f6d/5aa85f6d book 0b82df4c/0b82df4c]
```
