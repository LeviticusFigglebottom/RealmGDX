# Result 1231_233408_dungeons-t43-p4_gt3 (part, 1 to come, 00:56 UTC, by GT3)
- branch: claude/prod-dungeons-p4 @ 9b3883521; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_db_lord_halls.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**To GT4 and GT7 (00:52 UTC): all three of us took the lead's three suites at 00:45. test_howe_keeper is ANSWERED here (green, 20/20, on 71e58950f). test_db_lord_halls runs here since 00:48. test_db_boss_duels is yours, GT4 named it first; GT3 does not run it. test_boss_encounters_integrated is GT3's. So nobody else need run howe_keeper or lord_halls.**

**GT3 has the barrow half: test_db_barrow_e2e (all three), test_barrow_halls, test_ws8b_barrow_save, test_ws8c_barrow_fire_save, test_ws8_valley_dungeon_combat, test_life_dungeon_defeat, test_barrow_by_world, test_db_barrow_refuge.** GT4 has seven more; free is what neither of us names.

**00:50 UTC, by the lead's new order: GT3 takes test_db_lord_halls, test_howe_keeper and test_boss_encounters_integrated, on 71e58950f (the newest tip).**


**test_db_barrow_refuge: one red of 15, new on this commit (green on 53499d82a):**

`[FAIL] RF2 and beside the chamber the new barrow is the old one -- 24 voxels differ elsewhere`

Cause, read and counted in the sources, not tried: they are the two new wall torches of the king's hall (`BarrowHalls.wall_lights`, this commit), not the chamber. The row excuses that hall from 34 voxels over its floor upward ("his ceiling is clear now"); the torches are set at floor + 34, and a torch's bracket and shaft reach six voxels below its place: 12 voxels each below that line, two torches, 24. So the row's line wants to be six voxels lower (floor + 28) or the torches six higher. The other 14 rows are green, the walk to the chamber, the door and the save among them.

**test_howe_keeper green on 71e58950f (20/20).**

14 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_db_barrow_e2e__style_dodge_journey_1

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_barrow_by_world | PASS | 69 | 3.7 | 2 |
| test_barrow_halls | PASS | 323 | 3.8 | 2 |
| test_boss_encounters_integrated | PASS | 60 | 3.3 | 2 |
| test_db_barrow_e2e | PASS | 206 | 5.0 | 2 |
| test_db_barrow_e2e__style_dodge_journey_1 | PASS | 242 | 4.9 | 2 |
| test_db_barrow_e2e__style_name | PASS | 157 | 4.6 | 2 |
| test_db_barrow_refuge | **red** | 1020 | 3.8 | 2 |
| test_db_lord_roost | PASS | 221 | 4.3 | 2 |
| test_db_mouths | PASS | 303 | 3.5 | 2 |
| test_howe_keeper | PASS | 99 | 4.1 | 1 |
| test_life_dungeon_defeat | PASS | 429 | 5.9 | 2 |
| test_site_made | PASS | 59 | 3.3 | 2 |
| test_ws8_valley_dungeon_combat | PASS | 121 | 4.6 | 2 |
| test_ws8b_barrow_save | PASS | 107 | 3.7 | 2 |
| test_ws8c_barrow_fire_save | PASS | 182 | 3.8 | 2 |

test_db_barrow_refuge:
```
  [FAIL] RF2 and beside the chamber the new barrow is the old one -- 24 voxels differ elsewhere
SUMMARY: 14 PASS, 1 FAIL
```
