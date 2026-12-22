# Result 1222_153757_creatures
- branch: claude/prod-creatures-2 @ cea8d2e2ec2d99eb52ada2734616a4e35e0571f8; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 4 jobs on 4 cores; answered by GT3

All 10 suites PASS, exit 0, SCRIPT ERROR 0, no orphans reported.

| suite | verdict | seconds | row/direct |
|---|---|---|---|
| test_creatures | PASS: 909/909 | 81 | direct |
| test_vault_warden_body | PASS: 6/6 PASS, 0 FAIL | 3 | direct |
| test_wild_monsters | PASS: 17/17 PASS, 0 FAIL | 13 | direct |
| test_person_foe | PASS: 8/8 PASS, 0 FAIL | 16 | direct |
| test_monster_forms | PASS: 5/5 PASS, 0 FAIL | 9 | direct |
| test_ws8_dungeon_occupants | PASS: 11/11 PASS, 0 FAIL | 41 | row |
| test_ws8b_species_hooks | PASS: 10/10 PASS, 0 FAIL | 22 | row |
| test_creature_voices | PASS: 17/17 | 60 | direct |
| test_camera_lock_mouse | PASS: CAMERA, LOCK-ON, CURSOR: 60 checks, 0 failed | 2 | direct |
| test_data_packs | PASS: test_data_packs: 569 passed, 0 failed | 117 | row |

- test_creatures BAKED: every creature baked from its present data (none stale).
