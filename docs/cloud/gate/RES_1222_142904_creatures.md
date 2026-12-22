# Result 1222_142904_creatures
- branch: claude/prod-creatures-2 @ 7dda19524e60acdd8d97d557a8e3ce0060e10fc7; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 4 jobs on 4 cores; answered by GT3

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_creatures | PASS 909/909 | 98 | direct |
| test_vault_warden_body | PASS 6/6 PASS, 0 FAIL | 4 | direct |
| test_wild_monsters | PASS 17/17 PASS, 0 FAIL | 12 | direct |
| test_person_foe | PASS 8/8 PASS, 0 FAIL | 18 | direct |
| test_monster_forms | PASS 5/5 PASS, 0 FAIL | 9 | direct |
| test_ws8_dungeon_occupants | PASS 11/11 PASS, 0 FAIL (34932 ms) | 38 | row |
| test_ws8b_species_hooks | PASS 10/10 PASS, 0 FAIL (11494 ms) | 15 | row |
| test_creature_voices | PASS 17/17 | 52 | direct |
| test_camera_lock_mouse | PASS CAMERA, LOCK-ON, CURSOR: 60 checks, 0 failed | 3 | direct |

- SCRIPT ERROR: 0 in every suite; orphans: none reported (the suites that count them say 0). All green; test_creatures BAKED is green here (it was stale at overhaul-integration ae62fb98).
