# Result 0101_121243_ct-recipe-p4_gt4 (part, 12:56 UTC, 12 to come)
- branch: claude/cloud-ct-recipe; run on 9173a412; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 4 pass, 3 not green; SCRIPT ERROR 0

**test_house_fill, all three parts: every house is right; only the planted case of HF12 is not found** (a weigh_beam, a hay, a beast_stalls told the other way round). By the code it is the plant: it turns the direction and keeps the corner, so the told box reaches out through the wall, and the piece itself is taken for the wall at its back. If the corner goes along (`r2[1] += r2[4] * (SIZES.y - 1)`, `r2[3] += r2[5] * (SIZES.y - 1)`, before the turn), the back is the open room. That runs here as a trial now.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 142 | 3.6 | 0 | - | 9173a412 |
| test_house_fill part 0 of 3 | part=0 of=3 | RED (exit 1) | 212 | 3.7 | 0 | - | 9173a412 |
| test_house_fill part 1 of 3 | part=1 of=3 | RED (exit 1) | 155 | 3.7 | 0 | - | 9173a412 |
| test_house_fill part 2 of 3 | part=2 of=3 | RED (exit 1) | 155 | 3.7 | 0 | - | 9173a412 |
| test_house_fill part 0 of 3 (trial: the corner goes along) | part=0 of=3 | PASS | 224 | 3.7 | 0 | - | 9173a412 |
| test_house_fill part 2 of 3 (trial: the corner goes along) | part=2 of=3 | PASS | 154 | 3.7 | 0 | - | 9173a412 |
| test_house_fill part 1 of 3 (trial: the corner goes along) | part=1 of=3 | PASS | 160 | 3.7 | 0 | - | 9173a412 |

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

test_house_fill part 0 of 3 (trial: the corner goes along), the lines asked for:
```
PASS HF11 PLANTED: in a journey begun before, the stable has its boat yet  []
PASS HF10 PLANTED: a keeper boarded up at his weigh_beam is found  []
PASS HF12 PLANTED: a weigh_beam told the other way round is found  [it looks into something]
PASS HF3 PLANTED: a cupboard in the doorway of a bathhouse is seen  []
```

test_house_fill part 2 of 3 (trial: the corner goes along), the lines asked for:
```
PASS HF10 PLANTED: a keeper boarded up at his towels is found  []
PASS HF3 PLANTED: a cupboard in the doorway of a bathhouse is seen  []
PASS HF12 PLANTED: a beast_stalls told the other way round is found  [no wall at its back (2)]
```

test_house_fill part 1 of 3 (trial: the corner goes along), the lines asked for:
```
PASS HF12 PLANTED: a hay told the other way round is found  [it looks into something]
PASS HF3 PLANTED: a cupboard in the doorway of a stave_hall is seen  []
PASS HF10 PLANTED: a keeper boarded up at his weigh_beam is found  []
```

To come: test_house_recipe, test_house_recipe_live, test_house_use_live, test_keepers, test_keepers_live, test_own_rooms, test_two_rooms, test_homes_inside, test_town_every_house, test_place_works, test_town_duties, test_town_model
