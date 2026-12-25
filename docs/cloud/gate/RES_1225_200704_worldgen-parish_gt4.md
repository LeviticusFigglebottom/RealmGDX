# Result 1225_200704_worldgen-parish_gt4 (part, 20:35 UTC, 5 to come)
- branch: claude/prod-worldgen-shapes-ten; run on a1620d62; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 5 pass, 6 not green; SCRIPT ERROR 3

**GT6 was first with test_parish (both), test_every_script_loads and test_quarters seeds=8,6** (RES_1225_200704_worldgen-parish_gt6: the line of test_parish that does not load, its cure, and the rows of a mended copy). They ran here too before I saw it, and say the same. Mine is the rest: test_quarters seeds=9,2, settlement_doors, hamlets_whole, settlement_planner, square_plans, house_overlaps, parish_cost.
The 30 pictures of square_plans (15 `parish_*`, 15 `sq_*`) lie on the branch **claude/cloud-gt4-parish-plans** (f98d013387), docs/cloud/worldgen_plans/parish_a1620d62/; not on the hub, where I may push only results and my status: `git checkout origin/claude/cloud-gt4-parish-plans -- docs/cloud/worldgen_plans/parish_a1620d62` brings them over.

**test_settlement_doors seeds=1, 15 of 16:** 52 of 53 doors have a clear way. The one: `settlement_hamlet_2_b1`, blocked at (-542.14, 25.35, -298.22), 0.4 m out of 3.3; the door at (-542.19, 25.19, -296.66); in the way stands a **bench** at (-543.13, -298.5), and the way straight out is blocked too.
**test_quarters seeds=9,2, four rows:** seed 9 hamlet_2, the farmyard's middle is a water_trough and not its shepherd_fold; seed 9 hamlet_6 and hamlet_8, 3 houses round the farmyard where 4 to 9 are right; seed 2 hamlet_6, 3 round the forge_yard.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_parish seeds=1,3 | seeds=1,3 | RED (exit 1) | 3 | 0 | 1 | - | a1620d62 |
| test_parish seeds=6,8 | seeds=6,8 | RED (exit 1) | 3 | 0 | 1 | - | a1620d62 |
| test_every_script_loads | - | RED (exit 1) | 152 | 3.0 | 1 | - | a1620d62 |
| test_quarters seeds=8,6 | seeds=8,6 | RED (exit 1) | 178 | 3.1 | 0 | - | a1620d62 |
| test_quarters seeds=9,2 | seeds=9,2 | RED (exit 1) | 169 | 3.1 | 0 | - | a1620d62 |
| test_settlement_doors seeds=1 | --fixed-fps 60 seeds=1 | RED (exit 1) | 182 | 4.7 | 0 | - | a1620d62 |
| test_hamlets_whole | - | PASS | 123 | 3.0 | 0 | - | a1620d62 |
| test_settlement_planner | - | PASS | 353 | 3.0 | 0 | - | a1620d62 |
| square_plans | out=parish_plans seeds=6,1,3,2,8 tiers= quarters=1 journey=1 parish=1 span=110 | PASS | 391 | 3.1 | 0 | - | a1620d62 |
| house_overlaps old_empire | seeds=1,2,3,4,5,6 revs=2,3 preset=old_empire | PASS | 745 | 3.2 | 0 | - | a1620d62 |
| house_overlaps frontier_colonies | seeds=1,2,3,4,5,6 revs=2,3 preset=frontier_colonies | PASS | 736 | 3.1 | 0 | - | a1620d62 |

test_parish seeds=1,3, the failing lines:
```
SCRIPT ERROR: Parse Error: Expression is of type "TownLife" so it can't be of type "Node".
```

test_parish seeds=6,8, the failing lines:
```
SCRIPT ERROR: Parse Error: Expression is of type "TownLife" so it can't be of type "Node".
```

test_every_script_loads, the failing lines:
```
SCRIPT ERROR: Parse Error: Expression is of type "TownLife" so it can't be of type "Node".
FAIL ES0 3424 scripts load  [res://world/settlement/tests/test_parish.gd]
```

test_quarters seeds=8,6, the failing lines:
```
FAIL seed 8 hamlet_6: no fault ["hamlet_6 square: warehouse at (131.5, -724.25) does not show it its face"]
```

test_quarters seeds=9,2, the failing lines:
```
FAIL seed 9 hamlet_2: no fault ["hamlet_2 quarter q0 farmyard: its middle is a water_trough, not its shepherd_fold"]
FAIL seed 9 hamlet_6: no fault ["hamlet_6 quarter q0 farmyard: 3 houses round it, [4.0, 9.0] is right"]
FAIL seed 9 hamlet_8: no fault ["hamlet_8 quarter q0 farmyard: 3 houses round it, [4.0, 9.0] is right"]
FAIL seed 2 hamlet_6: no fault ["hamlet_6 quarter q0 forge_yard: 3 houses round it, [4.0, 9.0] is right"]
```

test_settlement_doors seeds=1, the failing lines:
```
FAIL seed 1: 52 of 53 have a clear way at knee height from the step before the door to the street
SUMMARY 15/16
```

square_plans, the lines asked for:
```
SQUARE 6 hamlet_1 hamlet  hearthfolk  yard      (34.0, 37.0) fronted 0.46 | ["shepherd_fold:heart", "village_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_1_b5", "notice_board:wall:settlement_hamlet_1_b0", "handcart:wall:settlement_hamlet_1_b1", "lamp_post:way", "lamp_post:way"] | misses { "acre": 237, "taken": 1296, "street": 19, "relief": 2, "grade": 3, "quarter_home": 1 } | []
QUARTER 6 hamlet_1 farmyard lies fields, trade cloth, 1 roads, open; houses ["tavern>townhouse", "churchyard>churchyard", "farmstead>farmstead", "barn>farmstead", "shop_house>shop_house", "croft>croft"]
PART 6 hamlet_1 'Osarwyn' farmyard, 6 houses, 0 m off
SQUARE 6 hamlet_2 village hearthfolk  yard      (22.0, 56.0) fronted 0.44 | ["village_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_2_b0", "notice_board:wall:settlement_hamlet_2_b2", "net_poles:wall:settlement_hamlet_2_b1", "drying_rack:wall:settlement_hamlet_2_b2", "lamp_post:way", "lamp_post:way", "lamp_post:way"] | misses { "taken": 3052, "street": 473, "wet": 268, "quarter_home": 1 } | ["hamlet_2 quarter q0 landing: 12 houses round it, [14.0, 24.0] is right"]
QUARTER 6 hamlet_2 landing lies bank, trade fish, 2 roads, open; houses ["tavern>tavern", "fishery>fishery", "moot_hall>moot_hall", "inn>inn", "chapel>chapel", "smithy>smithy", "trading_post>trading_post", "bakery>bakery", "shop_house>shop_house", "townhouse>townhouse", "townhouse>townhouse", "townhouse>townhouse"]
PART 6 hamlet_2 'Ulilmund' landing, 12 houses, 0 m off
PART 6 hamlet_4 'Ulilmund Cross' posting_yard, 5 houses, 100 m off
SQUARE 6 hamlet_3 town    fjordfolk   widening  (35.0, 40.0) fronted 0.88 | ["market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "roadside_campfire:heart", "roadside_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_3_b6", "bench:wall:settlement_hamlet_3_b7", "bench:partner", "bench:partner", "notice_board:wall:settlement_hamlet_3_b3", "handcart:partner"] | misses { "taken": 1262, "street": 189, "outline": 61 } | []
PART 6 hamlet_3 'Alargard' , 64 houses, 0 m off
PART 6 hamlet_5 'Alargard Wood' saw_yard, 6 houses, 102 m off
SQUARE 6 hamlet_4 hamlet  hearthfolk  corner    (20.0, 25.0) fronted 0.69 | ["hitching_rail:heart", "bench:wall:settlement_hamlet_4_b4", "water_trough:partner", "crates:wall:settlement_hamlet_4_b1"] | misses { "taken": 125, "wet": 39, "street": 7 } | []
QUARTER 6 hamlet_4 posting_yard lies through, trade trade, 2 roads, closed; houses ["tavern>tavern", "posting_house>posting_house", "smithy>smithy", "cottage>cottage", "croft>croft"]
SQUARE 6 hamlet_5 hamlet  fjordfolk   yard      (26.0, 23.0) fronted 0.46 | ["woodcutters_camp:heart", "roadside_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_5_b3", "log_pile:wall:settlement_hamlet_5_b1", "lamp_fjord:way", "lamp_fjord:way"] | misses { "taken": 522, "street": 19 } | []
QUARTER 6 hamlet_5 saw_yard lies clearing, trade timber, 1 roads, open; houses ["sawmill>sawmill", "charcoal_camp>charcoal_camp", "cooperage>cooperage", "boat_longhouse>boat_longhouse", "naust>naust", "naust>naust"]
SQUARE 1 hamlet_1 village clanfolk    yard      (54.0, 21.0) fronted 0.97 | ["village_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_1_b9", "bench:wall:settlement_hamlet_1_b0", "notice_board:wall:settlement_hamlet_1_b1", "handcart:wall:settlement_hamlet_1_b2", "lamp_clan:way", "lamp_clan:way", "lamp_clan:way"] | misses { "street": 50, "taken": 6350, "acre": 27 } | []
QUARTER 1 hamlet_1 farmyard lies street, trade grain, 2 roads, closed; houses ["tavern>blackhouse", "inn>blackhouse", "clan_hall>clan_hall", "farmstead>farmstead", "barn>blackhouse", "chapel>roundhouse", "smithy>smithy", "trading_post>trading_post", "bakery>bakery", "broch>broch", "blackhouse>blackhouse", "roundhouse>roundhouse", "blackhouse>blackhouse", "blackhouse>blackhouse", "blackhouse>blackhouse", "roundhouse>roundhouse", "blackhouse>blackhouse", "roundhouse>roundhouse"]
PART 1 hamlet_1 'Draunbrook' farmyard, 18 houses, 0 m off
PART 1 hamlet_4 'Draunbrook Landing' landing, 5 houses, 100 m off
PART 1 hamlet_5 'Draunbrook Grange' farmyard, 7 houses, 146 m off
PART 1 hamlet_6 'Draunbrook Mill' mill_yard, 5 houses, 120 m off
SQUARE 1 hamlet_2 village clanfolk    yard      (40.0, 40.0) fronted 0.78 | ["market_cross:heart", "market_stall:row", "market_stall:row", "village_well:way", "bench:wall:settlement_hamlet_2_b0", "bench:partner", "notice_board:wall:settlement_hamlet_2_b1", "crates:wall:settlement_hamlet_2_b7", "lamp_clan:way", "lamp_clan:way", "lamp_clan:way"] | misses { "street": 18, "taken": 6326, "relief": 8 } | []
QUARTER 1 hamlet_2 posting_yard lies street, trade trade, 2 roads, closed; houses ["tavern>blackhouse", "inn>blackhouse", "clan_hall>clan_hall", "posting_house>posting_house", "chapel>roundhouse", "smithy>smithy", "trading_post>trading_post", "bakery>bakery", "lockup>lockup", "broch>broch", "blackhouse>blackhouse", "blackhouse>blackhouse", "blackhouse>blackhouse", "roundhouse>roundhouse", "blackhouse>blackhouse", "roundhouse>roundhouse", "blackhouse>blackhouse", "blackhouse>blackhouse"]
PART 1 hamlet_2 'Ithenholt' posting_yard, 18 houses, 0 m off
PART 1 hamlet_7 'Ithenholt Grange' farmyard, 6 houses, 108 m off
SQUARE 1 hamlet_3 city    clanfolk    long      (55.0, 55.0) fronted 0.86 | ["market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "village_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_3_b10", "bench:wall:settlement_hamlet_3_b14", "bench:wall:settlement_hamlet_3_b13", "bench:wall:settlement_hamlet_3_b12", "bench:wall:settlement_hamlet_3_b11", "notice_board:wall:settlement_hamlet_3_b7", "log_pile:partner", "lamp_clan:way", "lamp_clan:way"] | misses { "compound_palace_court": 1, "taken": 3792, "street": 507, "outline": 109 } | []
PART 1 hamlet_3 'Fenothas' , 135 houses, 0 m off
PART 1 hamlet_8 'Fenothas Landing' landing, 7 houses, 215 m off
PART 1 hamlet_9 'Fenothas Wood' saw_yard, 7 houses, 161 m off
SQUARE 1 hamlet_4 hamlet  clanfolk    yard      (21.0, 29.0) fronted 0.38 | ["barrels:heart", "bench:partner", "net_poles:wall:settlement_hamlet_4_b0", "drying_rack:wall:settlement_hamlet_4_b1", "lamp_clan:way", "lamp_clan:way"] | misses { "wet": 11, "street": 18, "taken": 413 } | []
QUARTER 1 hamlet_4 landing lies bank, trade fish, 1 roads, open; houses ["fishery>fishery", "tavern>blackhouse", "wharf>wharf", "roundhouse>roundhouse", "blackhouse>blackhouse"]
SQUARE 1 hamlet_5 hamlet  clanfolk    yard      (33.0, 33.0) fronted 0.55 | ["shepherd_fold:heart", "village_well:way", "bench:wall:settlement_hamlet_5_b3", "notice_board:partner", "lamp_clan:way", "lamp_clan:way"] | misses { "acre": 33, "taken": 956, "grade": 5, "street": 16 } | []
QUARTER 1 hamlet_5 farmyard lies fields, trade cloth, 2 roads, open; houses ["farmstead>farmstead", "barn>blackhouse", "granary>roundhouse", "roundhouse>roundhouse", "blackhouse>blackhouse", "blackhouse>blackhouse", "blackhouse>blackhouse"]
SQUARE 1 hamlet_6 hamlet  clanfolk    yard      (19.0, 20.0) fronted 0.75 | ["handcart:heart", "village_well:way", "bench:wall:settlement_hamlet_6_b3", "notice_board:partner", "lamp_clan:way", "lamp_clan:way"] | misses { "street": 13, "taken": 118, "acre": 10 } | []
QUARTER 1 hamlet_6 mill_yard lies knoll, trade grain, 1 roads, closed; houses ["windmill>windmill", "granary>roundhouse", "cooperage>cooperage", "roundhouse>roundhouse", "blackhouse>blackhouse"]
SQUARE 1 hamlet_7 hamlet  clanfolk    yard      (24.0, 37.0) fronted 0.42 | ["shepherd_fold:heart", "village_well:way", "water_trough:partner"] | misses { "acre": 68, "taken": 1426, "relief": 18, "grade": 4, "street": 51, "quarter_home": 1 } | []
QUARTER 1 hamlet_7 farmyard lies fields, trade cloth, 2 roads, open; houses ["farmstead>farmstead", "barn>blackhouse", "granary>roundhouse", "roundhouse>roundhouse", "blackhouse>blackhouse", "blackhouse>blackhouse"]
SQUARE 1 hamlet_8 hamlet  clanfolk    yard      (24.0, 37.0) fronted 0.33 | ["barrels:heart", "bench:partner", "net_poles:wall:settlement_hamlet_8_b0", "drying_rack:wall:settlement_hamlet_8_b0", "lamp_clan:way", "lamp_clan:way"] | misses { "wet": 21, "street": 48, "taken": 797 } | []
QUARTER 1 hamlet_8 landing lies bank, trade fish, 1 roads, open; houses ["fishery>fishery", "warehouse>warehouse", "salt_works>salt_works", "shipyard>shipyard", "roundhouse>roundhouse", "blackhouse>blackhouse", "blackhouse>blackhouse"]
SQUARE 1 hamlet_9 hamlet  clanfolk    yard      (26.0, 26.0) fronted 0.51 | ["woodcutters_camp:heart", "village_well:way", "bench:partner", "notice_board:partner", "lamp_clan:way", "lamp_clan:way"] | misses { "taken": 1379, "street": 21, "door": 1 } | []
QUARTER 1 hamlet_9 saw_yard lies clearing, trade timber, 2 roads, open; houses ["sawmill>sawmill", "charcoal_camp>charcoal_camp", "cooperage>cooperage", "roundhouse>roundhouse", "blackhouse>blackhouse", "blackhouse>blackhouse", "blackhouse>blackhouse"]
SQUARE 3 hamlet_1 village imperial    yard      (42.0, 23.0) fronted 0.31 | ["roadside_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_1_b0", "notice_board:wall:settlement_hamlet_1_b0", "lamp_imperial:way", "lamp_imperial:way", "lamp_imperial:way"] | misses { "acre": 53, "taken": 3199, "street": 326, "wet": 194, "quarter_home": 1 } | ["hamlet_1 quarter q0 mill_yard: its middle is a bench, not its village_well", "hamlet_1 quarter q0 mill_yard: 13 houses round it, [14.0, 24.0] is right"]
QUARTER 3 hamlet_1 mill_yard lies stream, trade grain, 2 roads, open; houses ["tavern>insula", "inn>villa", "courthouse>podium_temple", "watermill>watermill", "granary>granary", "chapel>podium_temple", "smithy>smithy", "trading_post>trading_post", "bakery>bakery", "villa>villa", "insula>insula", "insula>insula", "insula>insula"]
PART 3 hamlet_1 'Rosenfell' mill_yard, 13 houses, 0 m off
PART 3 hamlet_4 'Rosenfell Mill' mill_yard, 5 houses, 102 m off
PART 3 hamlet_5 'Rosenfell Pit' pit_head, 5 houses, 161 m off
PART 3 hamlet_6 'Rosenfell Delf' pit_head, 5 houses, 108 m off
SQUARE 3 hamlet_2 village clanfolk    yard      (42.0, 44.0) fronted 0.85 | ["tree_ring:heart", "village_well:way", "water_trough:partner", "bench:partner", "bench:wall:settlement_hamlet_2_b0", "notice_board:wall:settlement_hamlet_2_b0", "log_pile:wall:settlement_hamlet_2_b7", "lamp_clan:way", "lamp_clan:way", "lamp_clan:way"] | misses { "street": 26, "taken": 6532 } | []
QUARTER 3 hamlet_2 saw_yard lies street, trade timber, 1 roads, closed; houses ["tavern>blackhouse", "inn>blackhouse", "clan_hall>clan_hall", "sawmill>sawmill", "chapel>roundhouse", "smithy>smithy", "trading_post>trading_post", "bakery>bakery", "bowyer>bowyer", "hunting_lodge>hunting_lodge", "broch>broch", "blackhouse>blackhouse", "roundhouse>roundhouse", "blackhouse>blackhouse", "blackhouse>blackhouse", "roundhouse>roundhouse", "blackhouse>blackhouse", "blackhouse>blackhouse", "blackhouse>blackhouse", "blackhouse>blackhouse"]
PART 3 hamlet_2 'Evilfell' saw_yard, 20 houses, 0 m off
PART 3 hamlet_7 'Evilfell Landing' landing, 5 houses, 100 m off
PART 3 hamlet_8 'Evilfell Forge' forge_yard, 6 houses, 108 m off
SQUARE 3 hamlet_3 village imperial    yard      (24.0, 47.0) fronted 0.91 | ["roadside_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_3_b0", "notice_board:wall:settlement_hamlet_3_b1", "lamp_imperial:way", "lamp_imperial:way", "lamp_imperial:way"] | misses { "street": 137, "taken": 5615, "relief": 5 } | ["hamlet_3 quarter q0 fold: its middle is a bench, not its village_well"]
QUARTER 3 hamlet_3 fold lies street, trade cloth, 2 roads, closed; houses ["tavern>insula", "inn>villa", "courthouse>podium_temple", "weaver>weaver", "chapel>podium_temple", "smithy>smithy", "trading_post>trading_post", "bakery>bakery", "villa>villa", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula"]
PART 3 hamlet_3 'Draagard' fold, 16 houses, 0 m off
PART 3 hamlet_9 'Draagard Grange' farmyard, 6 houses, 102 m off
PART 3 hamlet_10 'Draagard Cross' posting_yard, 5 houses, 100 m off
PART 3 hamlet_11 'Draagard Mill' mill_yard, 5 houses, 108 m off
SQUARE 3 hamlet_4 hamlet  imperial    yard      (21.0, 14.0) fronted 0.84 | ["bench:wall:settlement_hamlet_4_b3"] | misses { "taken": 125, "street": 11, "acre": 95 } | ["hamlet_4 quarter q0 mill_yard: nothing common in its middle"]
QUARTER 3 hamlet_4 mill_yard lies knoll, trade grain, 2 roads, closed; houses ["watermill>watermill", "granary>granary", "bakery>bakery", "villa>villa", "insula>insula"]
SQUARE 3 hamlet_5 hamlet  imperial    yard      (23.0, 22.0) fronted 0.48 | ["handcart:heart", "roadside_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_5_b2"] | misses { "taken": 441, "street": 13 } | []
QUARTER 3 hamlet_5 pit_head lies clearing, trade stone, 2 roads, open; houses ["mine_head>mine_head", "smithy>smithy", "villa>villa", "insula>insula", "insula>insula"]
SQUARE 3 hamlet_6 hamlet  imperial    yard      (18.0, 24.0) fronted 0.48 | ["handcart:heart", "roadside_well:way", "bench:wall:settlement_hamlet_6_b2", "notice_board:partner", "crates:partner", "handcart:wall:settlement_hamlet_6_b1"] | misses { "taken": 215, "street": 16 } | []
QUARTER 3 hamlet_6 pit_head lies clearing, trade stone, 1 roads, open; houses ["tavern>insula", "mine_head>mine_head", "villa>villa", "insula>insula", "insula>insula"]
SQUARE 3 hamlet_7 hamlet  clanfolk    yard      (13.0, 33.0) fronted 0.38 | ["barrels:heart", "bench:partner", "net_poles:wall:settlement_hamlet_7_b0", "drying_rack:wall:settlement_hamlet_7_b0", "lamp_clan:way", "lamp_clan:way"] | misses { "taken": 347, "street": 169 } | []
QUARTER 3 hamlet_7 landing lies bank, trade fish, 2 roads, open; houses ["fishery>fishery", "cooperage>cooperage", "warehouse>warehouse", "roundhouse>roundhouse", "blackhouse>blackhouse"]
SQUARE 3 hamlet_8 hamlet  clanfolk    yard      (38.0, 37.0) fronted 0.49 | ["forge_yard:heart", "village_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_8_b3", "smith_stock:wall:settlement_hamlet_8_b1", "lamp_clan:way", "lamp_clan:way"] | misses { "taken": 719, "grade": 2, "relief": 63, "street": 61 } | []
QUARTER 3 hamlet_8 forge_yard lies fields, trade iron, 2 roads, open; houses ["smithy>smithy", "charcoal_camp>charcoal_camp", "armourer>armourer", "roundhouse>roundhouse", "blackhouse>blackhouse", "blackhouse>blackhouse"]
SQUARE 3 hamlet_9 hamlet  imperial    yard      (29.0, 36.0) fronted 0.35 | ["shepherd_fold:heart", "roadside_well:way", "notice_board:partner"] | misses { "acre": 40, "taken": 1198, "relief": 43, "street": 83, "quarter_home": 1 } | []
QUARTER 3 hamlet_9 farmyard lies fields, trade cloth, 2 roads, open; houses ["farmstead>farmstead", "barn>insula", "corn_kiln>corn_kiln", "villa>villa", "insula>insula", "insula>insula"]
SQUARE 3 hamlet_10 hamlet  imperial    widening  (18.0, 18.0) fronted 0.86 | ["roadside_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_10_b3", "crates:wall:settlement_hamlet_10_b0"] | misses { "taken": 374, "street": 6 } | ["hamlet_10 quarter q0 posting_yard: its middle is a water_trough, not its hitching_rail"]
QUARTER 3 hamlet_10 posting_yard lies through, trade trade, 2 roads, closed; houses ["posting_house>posting_house", "toll_house>toll_house", "warehouse>warehouse", "villa>villa", "insula>insula"]
SQUARE 3 hamlet_11 hamlet  imperial    yard      (17.0, 21.0) fronted 0.75 | ["handcart:heart", "roadside_well:way", "bench:wall:settlement_hamlet_11_b3"] | misses { "taken": 125, "street": 14, "acre": 5 } | []
QUARTER 3 hamlet_11 mill_yard lies knoll, trade grain, 1 roads, closed; houses ["windmill>windmill", "granary>granary", "bakery>bakery", "villa>villa", "insula>insula"]
SQUARE 2 hamlet_1 village imperial    yard      (46.0, 37.0) fronted 0.81 | ["roadside_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_1_b0", "notice_board:wall:settlement_hamlet_1_b1", "log_pile:partner", "log_pile:partner", "plank_stack:partner", "log_pile:wall:settlement_hamlet_1_b2", "lamp_imperial:way", "lamp_imperial:way", "lamp_imperial:way"] | misses { "street": 190, "taken": 7144 } | ["hamlet_1 quarter q0 saw_yard: its middle is a bench, not its village_well"]
QUARTER 2 hamlet_1 saw_yard lies street, trade timber, 2 roads, closed; houses ["tavern>insula", "inn>villa", "courthouse>podium_temple", "sawmill>sawmill", "chapel>podium_temple", "smithy>smithy", "trading_post>trading_post", "bakery>bakery", "columbarium>columbarium", "villa>villa", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula"]
PART 2 hamlet_1 'Keluthas' saw_yard, 19 houses, 0 m off
PART 2 hamlet_4 'Keluthas Fold' fold, 7 houses, 100 m off
PART 2 hamlet_5 'Keluthas Cross' posting_yard, 5 houses, 100 m off
SQUARE 2 hamlet_2 village imperial    yard      (38.0, 43.0) fronted 0.89 | ["market_cross:heart", "market_stall:row", "market_stall:row", "roadside_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_2_b0", "bench:partner", "notice_board:wall:settlement_hamlet_2_b1", "crates:wall:settlement_hamlet_2_b6", "lamp_imperial:way", "lamp_imperial:way", "lamp_imperial:way"] | misses { "street": 208, "taken": 6977, "relief": 18 } | []
QUARTER 2 hamlet_2 posting_yard lies street, trade trade, 3 roads, closed; houses ["tavern>insula", "inn>villa", "courthouse>podium_temple", "posting_house>posting_house", "chapel>podium_temple", "smithy>smithy", "trading_post>trading_post", "bakery>bakery", "warehouse>warehouse", "villa>villa", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula"]
PART 2 hamlet_2 'Yrorwick' posting_yard, 18 houses, 0 m off
PART 2 hamlet_6 'Yrorwick Forge' forge_yard, 4 houses, 100 m off
PART 2 hamlet_7 'Yrorwick Grange' farmyard, 5 houses, 102 m off
PART 2 hamlet_8 'Yrorwick Pit' pit_head, 5 houses, 100 m off
SQUARE 2 hamlet_3 village imperial    yard      (33.0, 36.0) fronted 0.91 | ["market_cross:heart", "market_stall:row", "market_stall:row", "roadside_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_3_b11", "bench:wall:settlement_hamlet_3_b0", "notice_board:wall:settlement_hamlet_3_b1", "handcart:partner", "lamp_imperial:way", "lamp_imperial:way", "lamp_imperial:way"] | misses { "street": 46, "taken": 4810, "acre": 410 } | []
QUARTER 2 hamlet_3 mill_yard lies knoll, trade grain, 1 roads, closed; houses ["tavern>insula", "inn>villa", "courthouse>podium_temple", "windmill>windmill", "granary>granary", "chapel>podium_temple", "smithy>smithy", "trading_post>trading_post", "bakery>bakery", "villa>villa", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula", "insula>insula"]
PART 2 hamlet_3 'Draarwyn' mill_yard, 18 houses, 0 m off
PART 2 hamlet_9 'Draarwyn Landing' landing, 5 houses, 220 m off
PART 2 hamlet_10 'Draarwyn Mill' mill_yard, 5 houses, 102 m off
SQUARE 2 hamlet_4 hamlet  imperial    yard      (23.0, 24.0) fronted 0.58 | ["shepherd_fold:heart", "roadside_well:way", "bench:wall:settlement_hamlet_4_b3", "handcart:wall:settlement_hamlet_4_b2", "lamp_imperial:way", "lamp_imperial:way"] | misses { "street": 24, "taken": 745 } | []
QUARTER 2 hamlet_4 fold lies goose, trade cloth, 1 roads, open; houses ["weaver>weaver", "shambles>shambles", "dyeworks>dyeworks", "villa>villa", "insula>insula", "insula>insula", "insula>insula"]
SQUARE 2 hamlet_5 hamlet  imperial    yard      (27.0, 27.0) fronted 0.53 | ["hitching_rail:heart", "roadside_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_5_b4", "crates:wall:settlement_hamlet_5_b1", "lamp_imperial:way", "lamp_imperial:way"] | misses { "taken": 328, "street": 10 } | []
QUARTER 2 hamlet_5 posting_yard lies fields, trade trade, 2 roads, open; houses ["posting_house>posting_house", "trading_post>trading_post", "toll_house>toll_house", "villa>villa", "insula>insula"]
SQUARE 2 hamlet_6 hamlet  imperial    yard      (31.0, 37.0) fronted 0.37 | ["forge_yard:heart", "bench:wall:settlement_hamlet_6_b3", "smith_stock:wall:settlement_hamlet_6_b0", "lamp_imperial:way", "lamp_imperial:way"] | misses { "street": 16, "taken": 376, "quarter_home": 1 } | []
QUARTER 2 hamlet_6 forge_yard lies fields, trade iron, 1 roads, open; houses ["smithy>smithy", "charcoal_camp>charcoal_camp", "armourer>armourer", "villa>villa"]
SQUARE 2 hamlet_7 hamlet  imperial    yard      (22.0, 37.0) fronted 0.38 | ["shepherd_fold:heart", "roadside_well:way", "water_trough:partner", "handcart:wall:settlement_hamlet_7_b0", "lamp_imperial:way", "lamp_imperial:way"] | misses { "acre": 180, "taken": 1171, "street": 42, "grade": 1, "quarter_home": 1 } | []
QUARTER 2 hamlet_7 farmyard lies fields, trade cloth, 1 roads, open; houses ["farmstead>farmstead", "barn>insula", "granary>granary", "insula>insula", "insula>insula"]
SQUARE 2 hamlet_8 hamlet  imperial    yard      (18.0, 15.0) fronted 0.75 | ["handcart:heart", "roadside_well:way", "bench:wall:settlement_hamlet_8_b2", "notice_board:partner", "crates:partner", "lamp_imperial:way", "lamp_imperial:way"] | misses { "taken": 89, "street": 3, "relief": 3 } | []
QUARTER 2 hamlet_8 pit_head lies climb, trade stone, 2 roads, closed; houses ["mine_head>mine_head", "bellows_house>bellows_house", "villa>villa", "insula>insula", "insula>insula"]
SQUARE 2 hamlet_9 hamlet  imperial    yard      (13.0, 34.0) fronted 0.33 | ["barrels:heart", "bench:partner", "net_poles:wall:settlement_hamlet_9_b0"] | misses { "taken": 324, "wet": 7, "street": 226 } | []
QUARTER 2 hamlet_9 landing lies bank, trade fish, 2 roads, open; houses ["fishery>fishery", "tavern>insula", "tenement>insula", "villa>villa", "insula>insula"]
SQUARE 2 hamlet_10 hamlet  imperial    yard      (19.0, 20.0) fronted 0.84 | ["handcart:heart", "roadside_well:way", "bench:wall:settlement_hamlet_10_b3"] | misses { "street": 53, "taken": 143, "acre": 11 } | []
QUARTER 2 hamlet_10 mill_yard lies knoll, trade grain, 2 roads, closed; houses ["windmill>windmill", "granary>granary", "barn>insula", "villa>villa", "insula>insula"]
SQUARE 8 hamlet_1 town    hearthfolk  widening  (24.0, 38.0) fronted 0.71 | ["market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "village_well:way", "water_trough:partner", "notice_board:wall:settlement_hamlet_1_b3", "lamp_post:way", "lamp_post:way"] | misses { "taken": 1546, "street": 533, "door": 1, "outline": 81, "row": 6 } | []
PART 8 hamlet_1 'Haluwyn' , 69 houses, 0 m off
PART 8 hamlet_4 'Haluwyn Fold' fold, 7 houses, 152 m off
PART 8 hamlet_5 'Haluwyn Cross' posting_yard, 6 houses, 108 m off
SQUARE 8 hamlet_2 town    hearthfolk  corner    (39.0, 38.0) fronted 0.91 | ["market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "market_stall:row", "village_well:way", "bench:wall:settlement_hamlet_2_b5", "notice_board:wall:settlement_hamlet_2_b3", "lamp_post:way", "lamp_post:way"] | misses { "street": 394, "taken": 1429, "row": 5, "outline": 76 } | []
PART 8 hamlet_2 'Galiafell' , 69 houses, 0 m off
PART 8 hamlet_6 'Galiafell Landing' landing, 2 houses, 100 m off
PART 8 hamlet_7 'Galiafell Mill' mill_yard, 4 houses, 100 m off
SQUARE 8 hamlet_3 village hearthfolk  yard      (32.0, 55.0) fronted 0.90 | ["market_cross:heart", "market_stall:row", "market_stall:row", "village_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_3_b0", "bench:partner", "notice_board:wall:settlement_hamlet_3_b1", "crates:wall:settlement_hamlet_3_b6", "lamp_post:way", "lamp_post:way", "lamp_post:way"] | misses { "taken": 8244, "street": 130 } | []
QUARTER 8 hamlet_3 posting_yard lies street, trade trade, 2 roads, closed; houses ["tavern>tavern", "moot_hall>moot_hall", "inn>inn", "posting_house>posting_house", "chapel>chapel", "smithy>smithy", "trading_post>trading_post", "bakery>bakery", "lockup>lockup", "brewery>brewery", "bathhouse>bathhouse", "merchant_house>merchant_house", "shop_house>shop_house", "townhouse>townhouse", "townhouse>townhouse", "townhouse>townhouse", "townhouse>townhouse", "townhouse>townhouse", "shop_house>shop_house", "shop_house>shop_house", "townhouse>townhouse", "townhouse>townhouse"]
PART 8 hamlet_3 'Torenwyn' posting_yard, 22 houses, 0 m off
PART 8 hamlet_8 'Torenwyn Wood' saw_yard, 6 houses, 100 m off
PART 8 hamlet_9 'Torenwyn Fold' fold, 7 houses, 102 m off
SQUARE 8 hamlet_4 hamlet  hearthfolk  yard      (24.0, 24.0) fronted 0.47 | ["shepherd_fold:heart", "village_well:way", "water_trough:partner", "bench:partner", "notice_board:partner", "lamp_post:way", "lamp_post:way"] | misses { "street": 14, "taken": 1470 } | []
QUARTER 8 hamlet_4 fold lies goose, trade cloth, 2 roads, open; houses ["weaver>weaver", "barn>farmstead", "warehouse>warehouse", "shop_house>shop_house", "croft>croft", "croft>croft", "croft>croft"]
SQUARE 8 hamlet_5 hamlet  hearthfolk  widening  (21.0, 21.0) fronted 0.62 | ["hitching_rail:heart", "village_well:way", "bench:wall:settlement_hamlet_5_b3", "crates:wall:settlement_hamlet_5_b1", "lamp_post:way", "lamp_post:way"] | misses { "taken": 726, "street": 17 } | []
QUARTER 8 hamlet_5 posting_yard lies through, trade trade, 2 roads, closed; houses ["tavern>tavern", "posting_house>posting_house", "smithy>smithy", "shop_house>shop_house", "cottage>cottage", "townhouse>townhouse"]
SQUARE 8 hamlet_6 hamlet  hearthfolk  yard      (35.0, 25.0) fronted 0.30 | ["barrels:heart", "bench:partner", "net_poles:wall:settlement_hamlet_6_b0", "lamp_post:way", "lamp_post:way"] | misses { "wet": 20, "street": 92, "taken": 897, "quarter_cooperage": 1, "quarter_warehouse": 1, "quarter_home": 1 } | ["hamlet_6 quarter q0 landing: 2 houses round it, [4.0, 9.0] is right"]
QUARTER 8 hamlet_6 landing lies bank, trade fish, 1 roads, open; houses ["fishery>fishery", "shambles>shambles"]
SQUARE 8 hamlet_7 hamlet  hearthfolk  yard      (19.0, 22.0) fronted 0.47 | ["handcart:heart", "village_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_7_b3", "lamp_post:way", "lamp_post:way"] | misses { "taken": 836, "street": 5, "quarter_cooperage": 1, "quarter_home": 1, "acre": 96 } | []
QUARTER 8 hamlet_7 mill_yard lies knoll, trade grain, 1 roads, closed; houses ["windmill>windmill", "granary>granary", "barn>farmstead", "shop_house>shop_house"]
SQUARE 8 hamlet_8 hamlet  hearthfolk  yard      (25.0, 24.0) fronted 0.42 | ["woodcutters_camp:heart", "village_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_8_b3", "log_pile:wall:settlement_hamlet_8_b1", "lamp_post:way", "lamp_post:way"] | misses { "taken": 589, "street": 24 } | []
QUARTER 8 hamlet_8 saw_yard lies clearing, trade timber, 1 roads, open; houses ["sawmill>sawmill", "hunting_lodge>hunting_lodge", "warehouse>warehouse", "shop_house>shop_house", "croft>croft", "cottage>cottage"]
SQUARE 8 hamlet_9 hamlet  hearthfolk  yard      (24.0, 23.0) fronted 0.56 | ["shepherd_fold:heart", "village_well:way", "water_trough:partner", "bench:wall:settlement_hamlet_9_b3", "handcart:wall:settlement_hamlet_9_b1", "lamp_post:way", "lamp_post:way"] | misses { "street": 11, "taken": 656 } | []
QUARTER 8 hamlet_9 fold lies goose, trade cloth, 1 roads, open; houses ["weaver>weaver", "dyeworks>dyeworks", "barn>farmstead", "shop_house>shop_house", "croft>croft", "cottage>cottage", "croft>croft"]
KINDS old_empire: { "farmyard": 6, "landing": 6, "posting_yard": 7, "saw_yard": 5, "mill_yard": 7, "fold": 4, "pit_head": 3, "forge_yard": 2 }
SQUARE_PLANS: done
```

house_overlaps old_empire, the lines asked for:
```
PLACES rev 2 seed 1: hamlet_1 village 25, hamlet_2 village 26, hamlet_3 city 139 | laps { "between places": 6, "ready": 6, "what it holds": 6, "shape": 6, "outline, mains": 6, "square": 6, "roads through": 6, "compounds\' places": 6, "block streets": 6, "compounds built": 6, "works, first ring": 6, "homes": 6, "wall, suburbs": 6, "own ground": 6, "square furnished": 6, "streets laid": 6, "fields, lamps": 6, "put into sites": 6 }
PLACES rev 2 seed 2: hamlet_1 village 26, hamlet_2 village 23, hamlet_3 village 26 | laps { "between places": 3, "ready": 3, "what it holds": 3, "shape": 3, "outline, mains": 3, "square": 3, "roads through": 3, "compounds\' places": 3, "block streets": 3, "compounds built": 3, "works, first ring": 3, "homes": 3, "wall, suburbs": 3, "own ground": 3, "square furnished": 3, "streets laid": 3, "fields, lamps": 3, "put into sites": 3 }
PLACES rev 2 seed 3: hamlet_1 village 25, hamlet_2 village 30, hamlet_3 village 23 | laps { "between places": 5, "ready": 5, "what it holds": 5, "shape": 5, "outline, mains": 5, "square": 5, "roads through": 5, "compounds\' places": 5, "block streets": 5, "compounds built": 5, "works, first ring": 5, "homes": 5, "wall, suburbs": 5, "own ground": 5, "square furnished": 5, "streets laid": 5, "fields, lamps": 5, "put into sites": 5 }
PLACES rev 2 seed 4: hamlet_1 village 24, hamlet_2 village 24, hamlet_3 town 63 | laps { "between places": 5, "ready": 5, "what it holds": 5, "shape": 5, "outline, mains": 5, "square": 5, "roads through": 5, "compounds\' places": 5, "block streets": 5, "compounds built": 5, "works, first ring": 5, "homes": 5, "wall, suburbs": 5, "own ground": 5, "square furnished": 5, "streets laid": 5, "fields, lamps": 5, "put into sites": 5 }
PLACES rev 2 seed 5: hamlet_1 village 26, hamlet_2 village 27, hamlet_3 town 59 | laps { "between places": 6, "ready": 6, "what it holds": 6, "shape": 6, "outline, mains": 6, "square": 6, "roads through": 6, "compounds\' places": 6, "block streets": 6, "compounds built": 6, "works, first ring": 6, "homes": 6, "wall, suburbs": 6, "own ground": 6, "square furnished": 6, "streets laid": 6, "fields, lamps": 6, "put into sites": 6 }
PLACES rev 2 seed 6: hamlet_1 hamlet 12, hamlet_2 village 29, hamlet_3 town 73 | laps { "between places": 5, "ready": 5, "what it holds": 5, "shape": 5, "outline, mains": 5, "square": 5, "roads through": 5, "compounds\' places": 5, "block streets": 5, "compounds built": 5, "works, first ring": 5, "homes": 5, "wall, suburbs": 5, "own ground": 5, "square furnished": 5, "streets laid": 5, "fields, lamps": 5, "put into sites": 5 }
OVERLAPS old_empire rev 2: 0 pairs among 680 houses
PLACES rev 3 seed 1: hamlet_1 village 27, hamlet_2 village 28, hamlet_3 city 133 | laps { "between places": 4, "ready": 4, "what it holds": 4, "shape": 4, "outline, mains": 4, "square": 4, "roads through": 4, "compounds\' places": 4, "block streets": 4, "compounds built": 4, "works, first ring": 4, "homes": 4, "wall, suburbs": 4, "own ground": 4, "square: ground, ways": 4, "square: stalls": 4, "square: heart": 4, "square: well": 4, "square: seats": 4, "square: board": 4, "square: paths, beside": 4, "square: trade": 4, "square furnished": 4, "streets laid": 4, "fields, lamps": 4, "put into sites": 4 }
PLACES rev 3 seed 2: hamlet_1 village 29, hamlet_2 village 29, hamlet_3 village 28 | laps { "between places": 3, "ready": 3, "what it holds": 3, "shape": 3, "outline, mains": 3, "square": 3, "roads through": 3, "compounds\' places": 3, "block streets": 3, "compounds built": 3, "works, first ring": 3, "homes": 3, "wall, suburbs": 3, "own ground": 3, "square: ground, ways": 3, "square: stalls": 3, "square: heart": 3, "square: well": 3, "square: seats": 3, "square: board": 3, "square: paths, beside": 3, "square: trade": 3, "square furnished": 3, "streets laid": 3, "fields, lamps": 3, "put into sites": 3 }
PLACES rev 3 seed 3: hamlet_1 village 30, hamlet_2 village 30, hamlet_3 village 26 | laps { "between places": 3, "ready": 3, "what it holds": 3, "shape": 3, "outline, mains": 3, "square": 3, "roads through": 3, "compounds\' places": 3, "block streets": 3, "compounds built": 3, "works, first ring": 3, "homes": 3, "wall, suburbs": 3, "own ground": 3, "square: ground, ways": 3, "square: stalls": 3, "square: heart": 3, "square: well": 3, "square: seats": 3, "square: board": 3, "square: paths, beside": 3, "square: trade": 3, "square furnished": 3, "streets laid": 3, "fields, lamps": 3, "put into sites": 3 }
PLACES rev 3 seed 4: hamlet_1 village 28, hamlet_2 village 27, hamlet_3 town 64 | laps { "between places": 4, "ready": 4, "what it holds": 4, "shape": 4, "outline, mains": 4, "square": 4, "roads through": 4, "compounds\' places": 4, "block streets": 4, "compounds built": 4, "works, first ring": 4, "homes": 4, "wall, suburbs": 4, "own ground": 4, "square: ground, ways": 4, "square: stalls": 4, "square: heart": 4, "square: well": 4, "square: seats": 4, "square: board": 4, "square: paths, beside": 4, "square: trade": 4, "square furnished": 4, "streets laid": 4, "fields, lamps": 4, "put into sites": 4 }
PLACES rev 3 seed 5: hamlet_1 village 29, hamlet_2 village 29, hamlet_3 town 71 | laps { "between places": 5, "ready": 5, "what it holds": 5, "shape": 5, "outline, mains": 5, "square": 5, "roads through": 5, "compounds\' places": 5, "block streets": 5, "compounds built": 5, "works, first ring": 5, "homes": 5, "wall, suburbs": 5, "own ground": 5, "square: ground, ways": 5, "square: stalls": 5, "square: heart": 5, "square: well": 5, "square: seats": 5, "square: board": 5, "square: paths, beside": 5, "square: trade": 5, "square furnished": 5, "streets laid": 5, "fields, lamps": 5, "put into sites": 5 }
PLACES rev 3 seed 6: hamlet_1 hamlet 12, hamlet_2 village 29, hamlet_3 town 68 | laps { "between places": 4, "ready": 4, "what it holds": 4, "shape": 4, "outline, mains": 4, "square": 4, "roads through": 4, "compounds\' places": 4, "block streets": 4, "compounds built": 4, "works, first ring": 4, "homes": 4, "wall, suburbs": 4, "own ground": 4, "square: ground, ways": 4, "square: stalls": 4, "square: heart": 4, "square: well": 4, "square: seats": 4, "square: board": 4, "square: paths, beside": 4, "square: trade": 4, "square furnished": 4, "streets laid": 4, "fields, lamps": 4, "put into sites": 4 }
OVERLAPS old_empire rev 3: 0 pairs among 717 houses
```

house_overlaps frontier_colonies, the lines asked for:
```
PLACES rev 2 seed 1: hamlet_1 hamlet 10, hamlet_2 village 19, hamlet_3 town 49 | laps { "between places": 5, "ready": 5, "what it holds": 5, "shape": 5, "outline, mains": 5, "square": 5, "roads through": 5, "compounds\' places": 5, "block streets": 5, "compounds built": 5, "works, first ring": 5, "homes": 5, "wall, suburbs": 5, "own ground": 5, "square furnished": 5, "streets laid": 5, "fields, lamps": 5, "put into sites": 5 }
PLACES rev 2 seed 2: hamlet_1 hamlet 8, hamlet_2 village 19, hamlet_3 village 23 | laps { "between places": 5, "ready": 5, "what it holds": 5, "shape": 5, "outline, mains": 5, "square": 5, "roads through": 5, "compounds\' places": 5, "block streets": 5, "compounds built": 5, "works, first ring": 5, "homes": 5, "wall, suburbs": 5, "own ground": 5, "square furnished": 5, "streets laid": 5, "fields, lamps": 5, "put into sites": 5 }
PLACES rev 2 seed 3: hamlet_1 village 23, hamlet_2 village 19, hamlet_3 town 51 | laps { "between places": 6, "ready": 6, "what it holds": 6, "shape": 6, "outline, mains": 6, "square": 6, "roads through": 6, "compounds\' places": 6, "block streets": 6, "compounds built": 6, "works, first ring": 6, "homes": 6, "wall, suburbs": 6, "own ground": 6, "square furnished": 6, "streets laid": 6, "fields, lamps": 6, "put into sites": 6 }
PLACES rev 2 seed 4: hamlet_1 village 23, hamlet_2 village 24, hamlet_3 village 19 | laps { "between places": 8, "ready": 8, "what it holds": 8, "shape": 8, "outline, mains": 8, "square": 8, "roads through": 8, "compounds\' places": 8, "block streets": 8, "compounds built": 8, "works, first ring": 8, "homes": 8, "wall, suburbs": 8, "own ground": 8, "square furnished": 8, "streets laid": 8, "fields, lamps": 8, "put into sites": 8 }
PLACES rev 2 seed 5: hamlet_1 village 23, hamlet_2 town 56, hamlet_3 village 18 | laps { "between places": 5, "ready": 5, "what it holds": 5, "shape": 5, "outline, mains": 5, "square": 5, "roads through": 5, "compounds\' places": 5, "block streets": 5, "compounds built": 5, "works, first ring": 5, "homes": 5, "wall, suburbs": 5, "own ground": 5, "square furnished": 5, "streets laid": 5, "fields, lamps": 5, "put into sites": 5 }
PLACES rev 2 seed 6: hamlet_1 village 18, hamlet_2 village 19, hamlet_3 village 23 | laps { "between places": 4, "ready": 4, "what it holds": 4, "shape": 4, "outline, mains": 4, "square": 4, "roads through": 4, "compounds\' places": 4, "block streets": 4, "compounds built": 4, "works, first ring": 4, "homes": 4, "wall, suburbs": 4, "own ground": 4, "square furnished": 4, "streets laid": 4, "fields, lamps": 4, "put into sites": 4 }
OVERLAPS frontier_colonies rev 2: 0 pairs among 444 houses
PLACES rev 3 seed 1: hamlet_1 hamlet 10, hamlet_2 village 22, hamlet_3 town 52 | laps { "between places": 4, "ready": 4, "what it holds": 4, "shape": 4, "outline, mains": 4, "square": 4, "roads through": 4, "compounds\' places": 4, "block streets": 4, "compounds built": 4, "works, first ring": 4, "homes": 4, "wall, suburbs": 4, "own ground": 4, "square: ground, ways": 4, "square: stalls": 4, "square: heart": 4, "square: well": 4, "square: seats": 4, "square: board": 4, "square: paths, beside": 4, "square: trade": 4, "square furnished": 4, "streets laid": 4, "fields, lamps": 4, "put into sites": 4 }
PLACES rev 3 seed 2: hamlet_1 hamlet 8, hamlet_2 village 25, hamlet_3 village 21 | laps { "between places": 3, "ready": 3, "what it holds": 3, "shape": 3, "outline, mains": 3, "square": 3, "roads through": 3, "compounds\' places": 3, "block streets": 3, "compounds built": 3, "works, first ring": 3, "homes": 3, "wall, suburbs": 3, "own ground": 3, "square: ground, ways": 3, "square: stalls": 3, "square: heart": 3, "square: well": 3, "square: seats": 3, "square: board": 3, "square: paths, beside": 3, "square: trade": 3, "square furnished": 3, "streets laid": 3, "fields, lamps": 3, "put into sites": 3 }
PLACES rev 3 seed 3: hamlet_1 village 20, hamlet_2 village 25, hamlet_3 town 51 | laps { "between places": 3, "ready": 3, "what it holds": 3, "shape": 3, "outline, mains": 3, "square": 3, "roads through": 3, "compounds\' places": 3, "block streets": 3, "compounds built": 3, "works, first ring": 3, "homes": 3, "wall, suburbs": 3, "own ground": 3, "square: ground, ways": 3, "square: stalls": 3, "square: heart": 3, "square: well": 3, "square: seats": 3, "square: board": 3, "square: paths, beside": 3, "square: trade": 3, "square furnished": 3, "streets laid": 3, "fields, lamps": 3, "put into sites": 3 }
PLACES rev 3 seed 4: hamlet_1 village 24, hamlet_2 village 24, hamlet_3 village 23 | laps { "between places": 3, "ready": 3, "what it holds": 3, "shape": 3, "outline, mains": 3, "square": 3, "roads through": 3, "compounds\' places": 3, "block streets": 3, "compounds built": 3, "works, first ring": 3, "homes": 3, "wall, suburbs": 3, "own ground": 3, "square: ground, ways": 3, "square: stalls": 3, "square: heart": 3, "square: well": 3, "square: seats": 3, "square: board": 3, "square: paths, beside": 3, "square: trade": 3, "square furnished": 3, "streets laid": 3, "fields, lamps": 3, "put into sites": 3 }
PLACES rev 3 seed 5: hamlet_1 village 24, hamlet_2 town 55, hamlet_3 village 21 | laps { "between places": 5, "ready": 5, "what it holds": 5, "shape": 5, "outline, mains": 5, "square": 5, "roads through": 5, "compounds\' places": 5, "block streets": 5, "compounds built": 5, "works, first ring": 5, "homes": 5, "wall, suburbs": 5, "own ground": 5, "square: ground, ways": 5, "square: stalls": 5, "square: heart": 5, "square: well": 5, "square: seats": 5, "square: board": 5, "square: paths, beside": 5, "square: trade": 5, "square furnished": 5, "streets laid": 5, "fields, lamps": 5, "put into sites": 5 }
PLACES rev 3 seed 6: hamlet_1 village 21, hamlet_2 village 23, hamlet_3 village 24 | laps { "between places": 3, "ready": 3, "what it holds": 3, "shape": 3, "outline, mains": 3, "square": 3, "roads through": 3, "compounds\' places": 3, "block streets": 3, "compounds built": 3, "works, first ring": 3, "homes": 3, "wall, suburbs": 3, "own ground": 3, "square: ground, ways": 3, "square: stalls": 3, "square: heart": 3, "square: well": 3, "square: seats": 3, "square: board": 3, "square: paths, beside": 3, "square: trade": 3, "square furnished": 3, "streets laid": 3, "fields, lamps": 3, "put into sites": 3 }
OVERLAPS frontier_colonies rev 3: 0 pairs among 473 houses
```

To come: house_overlaps dark_age, house_overlaps free_cities, house_overlaps shattered_provinces, house_overlaps daggerfall_classic, parish_cost
