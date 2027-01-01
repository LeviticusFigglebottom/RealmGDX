# Result 0101_131312_ct-recipe2-p4_gt4 (FINAL)
- branch: claude/cloud-ct-recipe; run on 04d6c84a, 19b49d40; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 30 pass, 4 not green; SCRIPT ERROR 0

**The recipe brings no red row of its own: the whole list is played. 30 of 32 runs are green on 04d6c84a (house_fill in four parts, house_kinds, all of the houses, towns and keepers). The two others have the same reds on the base 19b49d40:**
- test_town_towns_journey: TT3 (Wynric Tanner) and TTcA (four notices at Varaholt), word for word the same.
- test_town_every_house: EHa2, EHa4 (Draamere) and EHc2 (Keliawyn), word for word the same.

**test_town_every_house, whole: red in EHa2, EHa4 and EHc2.** Three doors of 76 give no card although E is offered: The Kiwiru Bequest (library) and The Keliawyn Staple (warehouse), "Trade with ...", and The Hog in Armour (tavern), "Ask Pru Fairweather for a bed". By its words E was the keeper's own there (a person one trades with), three tries long, and not the door's: whoever keeps the house stands nearer to him than its door. All else of the three towns is green. GT3 plays the same suite on number 5 without the recipe (0101_133944, 86f7e759); beside its answer it will show whose these are.
**test_town_towns_journey: two rows red.** TT3: the keeper of the warehouse of Keliawyn is Wynric Tanner, and "Tanner" is a family of Belorgard; TTcA: on coming into Varaholt four notices stand one after the other, two are the most. **Both red suites run on the base 19b49d40 next, as you asked.**
Later (21:10 UTC): the three doors are no fault, by the code: a shop's door has two cards since c8f083d770, the trade and the house's own, and the test takes the first for the only one.
FINAL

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
| test_town_every_house | - | RED (exit 1) | 1890 | 6.5 | 0 | 2 | 04d6c84a |
| test_town_forms | - | PASS | 52 | 3.7 | 0 | - | 04d6c84a |
| test_town_trade_rooms | - | PASS | 249 | 5.1 | 0 | - | 04d6c84a |
| test_towns_whole | - | PASS | 1488 | 4.0 | 0 | - | 04d6c84a |
| test_settlement_people | - | PASS | 103 | 3.7 | 0 | - | 04d6c84a |
| test_settlement_doors | --fixed-fps 60 | PASS | 303 | 7.0 | 0 | - | 04d6c84a |
| test_settlement_tiers | - | PASS | 412 | 3.8 | 0 | - | 04d6c84a |
| test_town_towns_journey | - | RED (exit 1) | 892 | 6.0 | 0 | 2 | 04d6c84a |
| test_town_variants | - | PASS | 74 | 4.0 | 0 | - | 04d6c84a |
| test_small_village | - | PASS | 181 | 3.7 | 0 | - | 04d6c84a |
| test_town_sizes | - | PASS | 64 | 3.6 | 0 | - | 04d6c84a |
| test_n_village_day | - | PASS | 195 | 3.7 | 0 | - | 04d6c84a |
| test_hamlet_hours | - | PASS | 256 | 3.7 | 0 | - | 04d6c84a |
| test_settlement_planner | - | PASS | 584 | 3.7 | 0 | - | 04d6c84a |
| test_town_towns_journey (the base 19b49d40) | - | RED (exit 1) | 922 | 5.9 | 0 | 2 | 19b49d40 |
| test_town_every_house (the base 19b49d40) | - | RED (exit 1) | 1786 | 6.4 | 0 | 2 | 19b49d40 |

test_town_every_house, the failing lines:
```
FAIL EHa2 Draamere: every one of 47 doors has its keeper and its words  [["The Kiwiru Bequest (library): no card: \'[@interact] Trade with Kiwiru Kana\'"]]
FAIL EHa4 Draamere: what was not used was shut all day by its hours or the rest day  [["bakery 04-14", "cooper 07-18"]; unexplained ["The Sign of the Peel", "The Tight Hoop"]]
FAIL EHc2 Keliawyn: every one of 29 doors has its keeper and its words  [["The Keliawyn Staple (warehouse): no card: \'[@interact] Trade with Wynric Tanner\'", "The Hog in Armour (tavern): no card: \'[@interact] Ask Pru Fairweather for a bed\'"]]
TOWN EVERY HOUSE: 12/15 passed
```

test_town_towns_journey, the failing lines:
```
FAIL TT3 keepers are the town's own folk by their culture's names; nobody from Belorgard (planted: 10 of Belorgard's own keepers caught)  [[]["s216172782113783848:warehouse: Wynric Tanner"]]
FAIL TTcA arriving in Varaholt (village, fenfolk) shows 4 notices  [["You are warm again.", "From up here you can see far across the valley.", "Temperate Meadow.", "Swallows hunt low over the grass. Rain soon."]]
SUMMARY 16/18
```

test_town_towns_journey (the base 19b49d40), the failing lines:
```
FAIL TT3 keepers are the town's own folk by their culture's names; nobody from Belorgard (planted: 10 of Belorgard's own keepers caught)  [[]["s216172782113783848:warehouse: Wynric Tanner"]]
FAIL TTcA arriving in Varaholt (village, fenfolk) shows 4 notices  [["You are warm again.", "From up here you can see far across the valley.", "Temperate Meadow.", "Swallows hunt low over the grass. Rain soon."]]
SUMMARY 16/18
```

test_town_every_house (the base 19b49d40), the failing lines:
```
FAIL EHa2 Draamere: every one of 47 doors has its keeper and its words  [["The Kiwiru Bequest (library): no card: \'[@interact] Trade with Kiwiru Kana\'"]]
FAIL EHa4 Draamere: what was not used was shut all day by its hours or the rest day  [["bakery 04-14", "cooper 07-18"]; unexplained ["The Sign of the Peel", "The Tight Hoop"]]
FAIL EHc2 Keliawyn: every one of 29 doors has its keeper and its words  [["The Keliawyn Staple (warehouse): no card: \'[@interact] Trade with Wynric Tanner\'", "The Hog in Armour (tavern): no card: \'[@interact] Ask Pru Fairweather for a bed\'"]]
TOWN EVERY HOUSE: 12/15 passed
```
