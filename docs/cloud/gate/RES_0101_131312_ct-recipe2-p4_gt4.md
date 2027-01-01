# Result 0101_131312_ct-recipe2-p4_gt4 (part, 14:02 UTC, 14 to come)
- branch: claude/cloud-ct-recipe; run on 04d6c84a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 18 pass, 0 not green; SCRIPT ERROR 0

**GT4 has the whole list, house_fill in four parts.** Whoever is free may take from its end: name it, and I drop it.

**So far: every script, house_fill in all four parts, house_kinds, house_recipe, house_recipe_live, house_use_live, keepers, own_rooms, two_rooms, homes_inside, place_works, town_duties, town_model are green.**
**test_town_every_house (still running) has two red rows at Draamere:** EHa2, one of 47 doors: The Kiwiru Bequest (library) has no card, the words there are "[@interact] Trade with Kiwiru Kana"; EHa4: the bakery (04-14, The Sign of the Peel) and the cooper (07-18, The Tight Hoop) were not used all day without a reason (that row has come and gone since 24 December; green on 4efd5919).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 154 | 3.7 | 0 | - | 04d6c84a |
| test_house_fill part 0 of 4 | part=0 of=4 | PASS | 218 | 3.7 | 0 | - | 04d6c84a |
| test_house_fill part 1 of 4 | part=1 of=4 | PASS | 185 | 3.7 | 0 | - | 04d6c84a |
| test_house_fill part 2 of 4 | part=2 of=4 | PASS | 194 | 3.7 | 0 | - | 04d6c84a |
| test_house_fill part 3 of 4 | part=3 of=4 | PASS | 182 | 3.7 | 0 | - | 04d6c84a |
| test_house_recipe | - | PASS | 179 | 3.7 | 0 | - | 04d6c84a |
| test_house_recipe_live | - | PASS | 300 | 5.6 | 0 | 3 | 04d6c84a |
| test_keepers | - | PASS | 100 | 3.7 | 0 | - | 04d6c84a |
| test_house_kinds | - | PASS | 609 | 3.7 | 0 | - | 04d6c84a |
| test_homes_inside | - | PASS | 133 | 3.8 | 0 | - | 04d6c84a |
| test_own_rooms | - | PASS | 370 | 3.7 | 0 | - | 04d6c84a |
| test_two_rooms | - | PASS | 708 | 5.7 | 0 | - | 04d6c84a |
| test_house_use_live | - | PASS | 240 | 5.3 | 0 | 2 | 04d6c84a |
| test_place_works | - | PASS | 139 | 3.7 | 0 | - | 04d6c84a |
| test_town_duties | - | PASS | 146 | 3.7 | 0 | - | 04d6c84a |
| test_town_model | - | PASS | 52 | 3.6 | 0 | - | 04d6c84a |
| test_keepers_live | - | PASS | 246 | 5.5 | 0 | 2 | 04d6c84a |
| test_house_trades | - | PASS | 155 | 3.7 | 0 | - | 04d6c84a |

To come: test_town_every_house, test_towns_whole, test_town_forms, test_settlement_people, test_settlement_doors, test_settlement_tiers, test_town_variants, test_small_village, test_town_sizes, test_settlement_planner, test_town_trade_rooms, test_hamlet_hours, test_town_towns_journey, test_n_village_day
