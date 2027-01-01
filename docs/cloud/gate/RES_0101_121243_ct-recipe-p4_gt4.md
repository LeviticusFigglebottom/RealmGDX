# Result 0101_121243_ct-recipe-p4_gt4 (part, 12:41 UTC, 12 to come)
- branch: claude/cloud-ct-recipe; run on 9173a412; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 3 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 142 | 3.6 | 0 | - | 9173a412 |
| test_house_fill part 0 of 3 | part=0 of=3 | RED (exit 1) | 212 | 3.7 | 0 | - | 9173a412 |
| test_house_fill part 1 of 3 | part=1 of=3 | RED (exit 1) | 155 | 3.7 | 0 | - | 9173a412 |
| test_house_fill part 2 of 3 | part=2 of=3 | RED (exit 1) | 155 | 3.7 | 0 | - | 9173a412 |

test_house_fill part 0 of 3, the failing lines:
```
FAIL HF12 PLANTED: a weigh_beam told the other way round is found  []
```

test_house_fill part 1 of 3, the failing lines:
```
FAIL HF12 PLANTED: a hay told the other way round is found  []
```

test_house_fill part 2 of 3, the failing lines:
```
FAIL HF12 PLANTED: a beast_stalls told the other way round is found  []
```

To come: test_house_recipe, test_house_recipe_live, test_house_use_live, test_keepers, test_keepers_live, test_own_rooms, test_two_rooms, test_homes_inside, test_town_every_house, test_place_works, test_town_duties, test_town_model
