# Result 1224_023119_weapons_gt4 (part, 02:57 UTC, 1 to come)
- branch: claude/prod-weapons-aim @ 7c73c530; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 8 pass, 1 not green; SCRIPT ERROR 0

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

test_fix_companions, the failing lines:
```
FAIL FC8 a night at the Flagon: nobody leaves the party or the war band  [the words came: true, words after the press '[@interact] Speak with Vespera the Cutpurse', the inn's card open: false, slept 0 min, party ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"], band ["comp_bram", "comp_hilda", "comp_maren", "comp_vespera"]]
```

To come: fix_companions_on_pc-playtest3
