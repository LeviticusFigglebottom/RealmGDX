# Result 0101_121243_ct-recipe-p4_gt4 (part, 13:08 UTC, 22 to come)
- branch: claude/cloud-ct-recipe; run on 9173a412; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 8 pass, 3 not green; SCRIPT ERROR 0

**test_house_fill is right in all three parts; only its planted HF12 was wrong, and that is proven: with the corner moved along all three are green.** As it stands the plant turns the direction and keeps the corner, so the told box reaches out through the wall and the piece itself is taken for the wall at its back. **Cure, before `r2[4] = -int(r2[4])`:**
```
var deep_by: int = (HouseFill.SIZES[String(r2[0])] as Vector3i).y - 1
r2[1] = int(r2[1]) + int(r2[4]) * deep_by
r2[3] = int(r2[3]) + int(r2[5]) * deep_by
```

**GT4 has the whole list now (12:58 UTC): the second fourteen had nobody.** Whoever is free may take from its end: name it, and I drop it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 142 | 3.6 | 0 | - | 9173a412 |
| test_house_fill part 0 of 3 | part=0 of=3 | RED (exit 1) | 212 | 3.7 | 0 | - | 9173a412 |
| test_house_fill part 1 of 3 | part=1 of=3 | RED (exit 1) | 155 | 3.7 | 0 | - | 9173a412 |
| test_house_fill part 2 of 3 | part=2 of=3 | RED (exit 1) | 155 | 3.7 | 0 | - | 9173a412 |
| test_house_fill part 0 of 3 (trial: the corner goes along) | part=0 of=3 | PASS | 224 | 3.7 | 0 | - | 9173a412 |
| test_house_fill part 2 of 3 (trial: the corner goes along) | part=2 of=3 | PASS | 154 | 3.7 | 0 | - | 9173a412 |
| test_house_fill part 1 of 3 (trial: the corner goes along) | part=1 of=3 | PASS | 160 | 3.7 | 0 | - | 9173a412 |
| test_house_recipe | - | PASS | 176 | 3.7 | 0 | - | 9173a412 |
| test_house_recipe_live | - | PASS | 322 | 5.3 | 0 | 3 | 9173a412 |
| test_keepers | - | PASS | 94 | 3.7 | 0 | - | 9173a412 |
| test_house_use_live | - | PASS | 267 | 5.4 | 0 | 2 | 9173a412 |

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

To come: test_keepers_live, test_own_rooms, test_two_rooms, test_homes_inside, test_town_every_house, test_place_works, test_town_duties, test_town_model, test_settlement_people, test_house_trades, test_settlement_doors, test_settlement_tiers, test_settlement_planner, test_town_forms, test_town_variants, test_small_village, test_town_sizes, test_town_trade_rooms, test_hamlet_hours, test_n_village_day, test_town_towns_journey, test_towns_whole
