# Result 1222_120746_creatures
- branch: claude/prod-creatures-2 @ 698efe4ac6b3c81e036423ffc6def8cfdafab5de; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3 jobs + a niced measurement on 4 cores

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_creatures | **FAIL 908/909** | 64 | direct (not a row in run_godot_headless_ci.ps1); BAKED passes |
| test_monster_forms | PASS 5/5 | | direct |
| test_wild_monsters | PASS 13/13 | | direct |
| test_person_foe | PASS 8/8 | | direct |
| test_vault_warden_body | PASS 6/6 | | direct |
| test_ws8b_species_hooks | PASS 10/10 | 12 | |
| test_ws8_dungeon_occupants | PASS (digest ae02ffb1c4c7...) | | same digest as at ae62fb98 |
| test_creature_voices | PASS 17/17 | | direct |

```
test_creatures  [FAIL] FLOOR :: ooze: no part of it is in the ground - lowest -57.4 mm ["rest: head 57 mm"]
```
New since dff2920b (894/894 there): the ooze's resting pose puts its head 57 mm into the floor.

- SCRIPT ERROR: 0; engine orphans: none reported
