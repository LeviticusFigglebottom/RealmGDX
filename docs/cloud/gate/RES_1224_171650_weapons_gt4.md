# Result 1224_171650_weapons_gt4 (final)
- branch: claude/prod-weapons-aim (rows 13 to 24 of 1224_171650_weapons; GT3 has 1 to 12); run on 12bc8e49, a95f9e4d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 11 pass, 4 not green; SCRIPT ERROR 0

**test_at_ease, three rows. The crossbow row (14.9 cm in a tick, limit 14) is the known one: the same on claude/pc-playtest3 a95f9e4d (1219 of 1220 there). The two plate rows are the branch's own: with a weapon on the hip, running and sprinting, the farthest pair hangs 5.8 cm off him (arming sword and heater shield; 4.4 on the playtest tree) and the deepest goes 5.1 cm into the trunk (flanged mace and round shield; 4.4 and 4.6 there). By the history it came with the shoulders (prod-motion-shoulders), whose trunk and harness changed; that is a guess, not bisected.**

**test_yard_lessons_near, YN2 in third person: the branch's own, and it repeats (2 of 2 red here, 36 of 36 green on claude/pc-playtest3 a95f9e4d). A drawn arrow no longer strikes the straw man at 0.8 m; from 1.0 m on, and in first person at every distance, it does.** A guess by the code, not tried: he now stands side on with the bow arm out, so the arrow is let go from beyond a man who stands at 0.8 m.

**test_life_companions** was once killed for memory (an import ran beside); the row in the table is the repeat with room.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_overhaul_p6a_weapons | --fixed-fps 60 | PASS | 3 | 0 | 0 | - | 12bc8e49 |
| test_soles | --fixed-fps 60 | PASS | 13 | 0.3 | 0 | - | 12bc8e49 |
| test_anim_events | - | PASS | 7 | 0 | 0 | - | 12bc8e49 |
| test_cover | - | PASS | 83 | 0.3 | 0 | - | 12bc8e49 |
| test_shots_and_shrubs | - | PASS | 157 | 3.3 | 0 | 122 | 12bc8e49 |
| test_overhaul_p6b_live_combat | --fixed-fps 60 | PASS | 213 | 5.2 | 0 | 122 | 12bc8e49 |
| test_at_ease | --fixed-fps 60 | RED (exit 1) | 219 | 2.1 | 0 | - | 12bc8e49 |
| test_story_claim | - | PASS | 50 | 2.0 | 0 | - | 12bc8e49 |
| test_bout_and_guard | - | PASS | 317 | 3.2 | 0 | 122 | 12bc8e49 |
| at_ease_on_pc-playtest3 | --fixed-fps 60 | RED (exit 1) | 290 | 2.1 | 0 | - | a95f9e4d |
| test_fix_companions | - | PASS | 379 | 3.2 | 0 | 122 | 12bc8e49 |
| test_yard_lessons_near | --fixed-fps 60 | RED (exit 1) | 406 | 3.2 | 0 | 122 | 12bc8e49 |
| test_life_companions | - | PASS | 262 | 3.4 | 0 | 122 | 12bc8e49 |
| yard_lessons_near_run2 | --fixed-fps 60 | RED (exit 1) | 364 | 3.2 | 0 | 122 | 12bc8e49 |
| yard_lessons_near_on_pc-playtest3 | --fixed-fps 60 | PASS | 360 | 3.2 | 0 | 122 | a95f9e4d |

test_at_ease, the failing lines:
```
  [FAIL] small, crossbow : stand, he draws: the right hand does not jump -- 14.9 cm in a tick (tick 3, reach 0.07)
  [FAIL] plate: run stow_hip touches him -- off him 5.8 cm (arming_sword heater_shield), into him 5.1 cm (flanged_mace round_shield; torso, 14 cm under the seat's middle)
  [FAIL] plate: sprint stow_hip touches him -- off him 5.8 cm (arming_sword heater_shield), into him 5.1 cm (flanged_mace round_shield; torso, 14 cm under the seat's middle)
```

at_ease_on_pc-playtest3, the failing lines:
```
  [FAIL] small, crossbow : stand, he draws: the right hand does not jump -- 14.9 cm in a tick (tick 3, reach 0.07)
```

test_yard_lessons_near, the failing lines:
```
  [FAIL] YN2 tp: the arrow strikes him at { 0.8: false, 1.0: true, 2.0: true, 2.6: true, 4.0: true, 5.5: true } m
SUMMARY: 35/36 PASS, 1 FAIL
```

yard_lessons_near_run2, the failing lines:
```
  [FAIL] YN2 tp: the arrow strikes him at { 0.8: false, 1.0: true, 2.0: true, 2.6: true, 4.0: true, 5.5: true } m
SUMMARY: 35/36 PASS, 1 FAIL
```
