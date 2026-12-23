# Result 1223_034918_creatures (final, 04:07 UTC, by GT3; 11 of 11)
- branch: claude/prod-roost-beast @ 688a75c4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 1

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_lord_bodies | PASS | 6 | 0.4 |
| test_creature_voices | PASS | 56 | 2.3 |
| test_creatures | PASS | 91 | 0.3 |
| test_wild_monsters | PASS | 12 | 0.6 |
| test_dungeon_roost | PASS | 26 | 0.9 |
| test_roost_beast | PASS | 56 | 1.8 |
| test_vault_warden_body | PASS | 4 | 0.3 |
| test_person_foe | PASS | 10 | 0.3 |
| test_ws8_dungeon_occupants | PASS | 54 | 0.9 |
| test_save_memory | PASS | 172 | 2.7 |
| data_tools | PASS | 422 | 0.9 |

## Notes
- **All 11 green. But test_creatures (944/944) has one SCRIPT ERROR that it does not count:** `_mirror` (test_creatures.gd:110) asks `cm.bone_index` for `fist1_r`, which that body does not have, right before the boss_barrow_king's rows; its left-against-right check of that body therefore stopped there. Not in my earlier logs of this suite.
- test_ws8_dungeon_occupants: W3 (the spider's web), red on a62d002e, is green here (web 0 -> 81).
- data_tools: 76 of 76 gates.
