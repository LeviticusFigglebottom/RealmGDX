# Result 1224_023119_weapons_gt4 (final)
- branch: claude/prod-weapons-aim @ 7c73c530; run on 7c73c530, a95f9e4d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 9 pass, 1 not green; SCRIPT ERROR 0

GT3 ran all rows of this request (RES_1224_023119_weapons.md); these are the last eight a second time.

**test_fix_companions, FC8: chance, not this branch. One of three runs on 7c73c530 is red (mine; my repeat and GT3's are green).** In the red one the words of the rest stood there, but by the time E went down a follower had come nearer and the prompt was "Speak with Vespera the Cutpurse": the key opened her talk and not the inn's card, so nobody slept. It can happen to a player with a full party at the Flagon as well; the place's prompt could hold its own while a mere follower walks by. For the people lane, no hurry.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_overhaul_p6a_weapons | --fixed-fps 60 | PASS | 4 | 0.3 | 0 | - | 7c73c530 |
| test_throwing | --fixed-fps 60 | PASS | 167 | 3.1 | 0 | 122 | 7c73c530 |
| test_overhaul_p6b_live_combat | --fixed-fps 60 | PASS | 200 | 5.3 | 0 | 122 | 7c73c530 |
| test_life_companions | - | PASS | 382 | 3.4 | 0 | 122 | 7c73c530 |
| test_saddle_fight | --fixed-fps 60 | PASS | 41 | 0.3 | 0 | - | 7c73c530 |
| test_story_claim | - | PASS | 49 | 2.1 | 0 | - | 7c73c530 |
| test_bout_and_guard | - | PASS | 287 | 3.3 | 0 | 122 | 7c73c530 |
| test_fix_companions | - | RED (exit 1) | 341 | 3.3 | 0 | 122 | 7c73c530 |
| fix_companions_run2 | - | PASS | 367 | 3.2 | 0 | 122 | 7c73c530 |
| fix_companions_on_pc-playtest3 | - | PASS | 398 | 3.2 | 0 | 122 | a95f9e4d |

test_fix_companions, the failing lines:
```
FAIL FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: true, words after the press '[@interact] Speak with Vespera the Cutpurse', the inn's card open: false, slept 0 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"]]
```
