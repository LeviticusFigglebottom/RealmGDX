# Result 1230_150412_worldgen_gt4 (final)
- branch: claude/prod-worldgen-four-try1; run on 3d268baf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 8 not green; SCRIPT ERROR 0

**FINAL: group A whole on 3d268baf0a. One of nine green, test_settlement_tiers; eight red, each with its reason below, some by very little** (start by one metre, doors two of 198, voice one row). GT11 and GT12 have parts of B and C. (Corrected 15:39 UTC: for two minutes this line called test_settlement_doors green, which it is not.)

- The planner's new line: `design setup with settlements 5555 ms; planner at most 442.5 ms a settlement` / `at most 310 places tried and 568 points looked at a settlement`. Its clock row says little on this box: the same commit swung between 225 and 456 ms alone (RES_1230_132037_worldgen_gt4). The other row of the planner is real: 40 faults, all of one kind, a house of the `quarters` standing on a lane or a road, on every one of the eight seeds.
- test_settlement_looks prints only the first twelve of its 33; all twelve are an inn that grows a form of house its variant does not go with.
- **test_settlement_animals, seed 1, two rows.** The list in brackets is what is ASKED (green seed 2 prints one too), not what is missing. By the flocks printed above it, what is missing is all in settlement_hamlet_5 (grain, green a fold): **no sheep and no oxen**; it has cockerel, dog, hens, horses, mule, pig. The inns all have their horses. The other row, settlement_hamlet_4: worst 0.00 m past the fence, so not the fence: one stands in a wall. Seed 2 is green throughout. All lines of seed 1 are at the end.
- **test_settlement_placement: 14 of its 19 faults are one thing: the village of hamlet_3 (seed 1, three peoples) whose quarter q0 mill_yard found no room for its own buildings:** mill, smithy, trading post, clan hall, barn. Its misses say why: 8460, 10063 and 9035 places tried were "taken", against some hundreds in a hamlet. One more there: 13 houses round it where 14 to 24 are right. The other four: three squares with 4 stalls for 6 (seed 2), one common ground 2.21 m off its land. Two planted rows bite no more (a well in the middle of the way, a missing run). All its lines at the end.
- test_settlement_voice: VO4 word for word as in round 1230_015542 (seed 3, days 3 and 4: told in two ways); not touched by batch 11.
- test_settlement_services: 363 of 367. Two stalls (seed 1 hamlet_10_s0, seed 2 hamlet_12_s0) sell tools_weapons at 48 cp, exactly Belorgard's price, and every good must differ; and one pair of places a seed with the same price table (hamlet_9 and hamlet_11; hamlet_6 and hamlet_10). All small hamlets of the wide country: from hamlet_6 on they still have "0 bed(s) for 0 inn(s)", which the row passes.
- test_settlement_start: 64 of 65, missed by one metre: hamlet_5's bed lies 121 m from the arrival, under 120 is asked. That hamlets 6 and on have no bed is no red row here any more.
- test_settlement_doors: 28 of 30, seed 1: two of 198 doors do not face their street, one has no clear way at knee height. It took 7.0 GB here (10.2 in the switch round).

Every FAIL line uncut, with the indented lines before it:

### test_settlement_looks
```
       seed 1 settlement_hamlet_1: inn grows roundhouse, variant coaching_inn
       seed 1 settlement_hamlet_2: inn grows roundhouse, variant wayside_inn
       seed 1 settlement_hamlet_3: inn grows villa, variant inn_house
       seed 1 settlement_hamlet_4: inn grows burrow, variant alehouse
       seed 1 settlement_hamlet_5: inn grows burrow, variant alehouse
       seed 2 settlement_hamlet_1: inn grows burrow, variant inn_house
       seed 2 settlement_hamlet_3: inn grows roundhouse, variant alehouse
       seed 2 settlement_hamlet_4: inn grows roundhouse, variant wayside_inn
       seed 2 settlement_hamlet_5: inn grows roundhouse, variant wayside_inn
       seed 3 settlement_hamlet_1: inn grows villa, variant inn_house
       seed 3 settlement_hamlet_2: inn grows vent_house, variant wayside_inn
       seed 3 settlement_hamlet_3: inn grows roundhouse, variant alehouse
FAIL plots_of: 234 plots, every one sound (33 faults)
```

### test_settlement_planner
```
       quarters, seed 1: settlement_hamlet_1_b3 stands on a lane
       quarters, seed 1: settlement_hamlet_2_b0 stands on a road at (-438.2, 98.5)
       quarters, seed 1: settlement_hamlet_2_b1 stands on a road at (-481.8, 78.0)
       quarters, seed 1: settlement_hamlet_2_b4 stands on a lane
       quarters, seed 1: settlement_hamlet_4_b1 stands on a road at (-1043.7, 1399.2)
       quarters, seed 1: settlement_hamlet_4_b2 stands on a lane
       quarters, seed 2: settlement_hamlet_1_b1 stands on a lane
       quarters, seed 2: settlement_hamlet_1_b3 stands on a lane
       quarters, seed 2: settlement_hamlet_2_b1 stands on a lane
       quarters, seed 2: settlement_hamlet_4_b3 stands on a lane
       quarters, seed 2: settlement_hamlet_5_b0 stands on a road at (-2857.8, -1783.1)
       quarters, seed 2: settlement_hamlet_5_b1 stands on a road at (-2856.1, -1767.9)
       quarters, seed 2: settlement_hamlet_5_b2 stands on a lane
       quarters, seed 3: settlement_hamlet_2_b3 stands on a lane
       quarters, seed 3: settlement_hamlet_2_b4 stands on a road at (-520.5, -342.6)
       quarters, seed 3: settlement_hamlet_5_b3 stands on a lane
       quarters, seed 4: settlement_hamlet_1_b3 stands on a lane
       quarters, seed 4: settlement_hamlet_5_b4 stands on a lane
       quarters, seed 5: settlement_hamlet_1_b0 stands on a road at (-123.6, -627.4)
       quarters, seed 5: settlement_hamlet_1_b3 stands on a lane
       quarters, seed 5: settlement_hamlet_1_b4 stands on a road at (-97.3, -599.8)
       quarters, seed 5: settlement_hamlet_3_b1 stands on a road at (601.0, 797.1)
       quarters, seed 5: settlement_hamlet_3_b2 stands on a lane
       quarters, seed 5: settlement_hamlet_4_b0 stands on a road at (394.6, -1682.7)
       quarters, seed 5: settlement_hamlet_4_b1 stands on a road at (418.2, -1681.2)
       quarters, seed 5: settlement_hamlet_4_b2 stands on a lane
       quarters, seed 5: settlement_hamlet_4_b3 stands on a road at (401.3, -1685.1)
       quarters, seed 5: settlement_hamlet_5_b0 stands on a road at (3231.3, -417.6)
       quarters, seed 6: settlement_hamlet_1_b2 stands on a lane
       quarters, seed 6: settlement_hamlet_1_b3 stands on a lane
       quarters, seed 6: settlement_hamlet_3_b0 stands on a lane
       quarters, seed 7: settlement_hamlet_2_b0 stands on a road at (635.6, -204.0)
       quarters, seed 7: settlement_hamlet_3_b3 stands on a lane
       quarters, seed 7: settlement_hamlet_4_b0 stands on a road at (-683.4, 1556.2)
       quarters, seed 7: settlement_hamlet_5_b4 stands on a lane
       quarters, seed 7: settlement_hamlet_5_b5 stands on a road at (2120.6, 2536.5)
       quarters, seed 8: settlement_hamlet_2_b1 stands on a road at (27.2, -600.2)
       quarters, seed 8: settlement_hamlet_4_b0 stands on a road at (-1716.4, -274.5)
       quarters, seed 8: settlement_hamlet_5_b3 stands on a lane
       quarters, seed 8: settlement_hamlet_5_b4 stands on a lane
FAIL 40 places made of quarters over the same seeds: 40 faults in footprints, roads, doors, pads and reach
     design setup with settlements 5555 ms; planner at most 442.5 ms a settlement
     at most 310 places tried and 568 points looked at a settlement
FAIL the planner costs 442.5 ms a settlement at load (gate 400 ms)
```

### test_settlement_animals
```
FAIL seed 1: the trade and buildings call for their animals (settlement_hamlet_1 inn: horse/mule; settlement_hamlet_2 inn: horse/mule; settlement_hamlet_3 inn: horse/mule; settlement_hamlet_3 grain: oxen; settlement_hamlet_4 inn: horse/mule; settlement_hamlet_5: sheep; settlement_hamlet_5 inn: horse/mule; settlement_hamlet_5 grain: oxen)
FAIL seed 1: settlement_hamlet_4: after 8 s with a viewer circling, every animal is inside its pen (worst 0.00 m past the fence) and out of the walls
FAILED (2)
```

### test_settlement_placement
```
FAIL nothing loose, nothing askew: 19 faults { "hamlet_3": 16, "hamlet_2": 1, "hamlet_1": 2 }
FAIL a well in the middle of the way is caught
FAIL a missing run is caught
```

### test_settlement_voice
```
CHECK FAIL VO4 a dearth is told by those it touches, and only then [[" of seed 3 day 3: 2 in 2 ways", " of seed 3 day 4: 2 in 2 ways"], []]
```

### test_settlement_services
```
FAIL settlement_hamlet_10: stall settlement_hamlet_10_s0 sells tools_weapons 48 (Belorgard 48) iron 25 (Belorgard 28) 
     camera stall settlement_hamlet_1_s0 at settlement_hamlet_1: x 340.5 z -546.7 y 25.2 yaw -124 (looks at x 346.4 z -542.8)
     camera bed settlement_hamlet_1_b0 at settlement_hamlet_1: x 339.4 z -543.4 y 24.9 yaw 124 (looks at x 333.5 z -539.5)
     same prices: settlement_hamlet_9 settlement_hamlet_11
FAIL seed 1: no two settlements have the same price table
FAIL settlement_hamlet_12: stall settlement_hamlet_12_s0 sells tools_weapons 48 (Belorgard 48) iron 25 (Belorgard 28) 
     same prices: settlement_hamlet_6 settlement_hamlet_10
FAIL seed 2: no two settlements have the same price table
```

### test_settlement_start
```
FAIL seed 1: hamlet_5 has an inn bed 121 m from the arrival, and the knob takes "hamlet_5"
```

### test_settlement_doors
```
FAIL seed 1: 196 of 198 doors face their street
FAIL seed 1: 197 of 198 have a clear way at knee height from the step before the door to the street
```

### test_settlement_animals, all lines of seed 1
```
PASS seed 1: the region design has 5 settlements
  seed 1 settlement_hamlet_1 (trade, market, tavern, posting_house, trading_post, roundhouse, blackhouse, blackhouse): cat x1, cockerel x1, dog x1, hen x6, horse x2, mule x1
  seed 1 settlement_hamlet_2 (iron, forge_yard, tavern, smithy, armourer, roundhouse, blackhouse, blackhouse): cat x1, dog x1, hen x7, horse x2
  seed 1 settlement_hamlet_3 (grain, green, tavern, watermill, granary, villa, insula, insula): cat x2, cockerel x1, cow x5, dog x1, hen x6, horse x2, mule x1, pig x1
  seed 1 settlement_hamlet_4 (timber, timber_yard, tavern, sawmill, burrow_long, hat_house, hat_house): cat x1, cockerel x1, dog x1, goat x2, hen x7, horse x2, mule x2, pig x1
  seed 1 settlement_hamlet_5 (grain, fold, tavern, brewery, barn, burrow_long, burrow): cockerel x1, dog x1, hen x8, horse x2, mule x1, pig x1
PASS seed 1: every flock comes from a rule of settlement_animals.json whose `when` the settlement meets
PASS seed 1: settlements of 4 different trades (trade, iron, grain, timber) get different animals
PASS seed 1: every settlement has animals, at most 24 animals and 8 species each
FAIL seed 1: the trade and buildings call for their animals (settlement_hamlet_1 inn: horse/mule; settlement_hamlet_2 inn: horse/mule; settlement_hamlet_3 inn: horse/mule; settlement_hamlet_3 grain: oxen; settlement_hamlet_4 inn: horse/mule; settlement_hamlet_5: sheep; settlement_hamlet_5 inn: horse/mule; settlement_hamlet_5 grain: oxen)
PASS seed 1: the AiDirector mounts SettlementAnimals over every settlement, following the crowd
PASS seed 1: far viewer: 0 animals, 0 drawn, no nodes
PASS seed 1: viewer at settlement_hamlet_1 (trade): 12 of 12 planned animals stand, 6 species, 4 crowds drawn (5 drawn animals)
PASS seed 1: settlement_hamlet_1: after 8 s with a viewer circling, every animal is inside its pen (worst 0.00 m past the fence) and out of the walls
PASS seed 1: settlement_hamlet_1: every animal stands on world.ground_y_at
PASS seed 1: viewer at settlement_hamlet_2 (iron): 11 of 11 planned animals stand, 4 species, 4 crowds drawn (11 drawn animals)
PASS seed 1: settlement_hamlet_2: after 8 s with a viewer circling, every animal is inside its pen (worst 0.00 m past the fence) and out of the walls
PASS seed 1: settlement_hamlet_2: every animal stands on world.ground_y_at
PASS seed 1: viewer at settlement_hamlet_3 (grain): 19 of 19 planned animals stand, 8 species, 6 crowds drawn (16 drawn animals)
PASS seed 1: settlement_hamlet_3: after 8 s with a viewer circling, every animal is inside its pen (worst 0.00 m past the fence) and out of the walls
PASS seed 1: settlement_hamlet_3: every animal stands on world.ground_y_at
PASS seed 1: viewer at settlement_hamlet_4 (timber): 17 of 17 planned animals stand, 8 species, 8 crowds drawn (14 drawn animals)
FAIL seed 1: settlement_hamlet_4: after 8 s with a viewer circling, every animal is inside its pen (worst 0.00 m past the fence) and out of the walls
PASS seed 1: settlement_hamlet_4: every animal stands on world.ground_y_at
PASS seed 1: viewer at settlement_hamlet_5 (grain): 14 of 14 planned animals stand, 6 species, 6 crowds drawn (14 drawn animals)
PASS seed 1: settlement_hamlet_5: after 8 s with a viewer circling, every animal is inside its pen (worst 0.00 m past the fence) and out of the walls
PASS seed 1: settlement_hamlet_5: every animal stands on world.ground_y_at
PASS seed 1: draw calls of the animals at most 8 (cap 8 species x 2 settlements)
  seed 1: slowest steady tick of the director with the crowd and animals 77.42 ms
PASS seed 1: same seed, same flocks and the same 12 animals in the same places after 3 s
PASS seed 1: a viewer in each of 5 settlements (own lod, no crowd): 5 live, at most 2 with animals (cap 2), 23 animals (cap 48), 8 crowds drawn (cap 16); a tick with only the animals 3.81 ms mean, 83.72 ms slowest (waking a settlement's animals 105.4 ms)
PASS seed 1: the viewer leaves: 0 animals, no nodes left
```

### test_settlement_placement, all lines
```
       seed 1 hamlet_1 hearthfolk town: 95 buildings, misses { "taken": 2490, "street": 742, "outline": 211, "row": 9, "wet": 7, "relief": 42 }, 0 faults
       seed 1 hamlet_2 imperial city: 172 buildings, misses { "compound_castle": 1, "compound_palace_court": 1, "taken": 3923, "street": 907, "relief": 120, "outline": 308 }, 0 faults
       seed 1 hamlet_3 fjordfolk village: 14 buildings, misses { "acre": 633, "taken": 8460, "street": 357, "wet": 105, "quarter_clan_hall": 1, "quarter_watermill": 1, "quarter_smithy": 1, "quarter_trading_post": 1, "quarter_barn": 1, "quarter_home": 1 }, 5 faults
         hamlet_3 quarter q0 mill_yard: no clan_hall
         hamlet_3 quarter q0 mill_yard: no windmill or watermill
         hamlet_3 quarter q0 mill_yard: no smithy
         hamlet_3 quarter q0 mill_yard: no trading_post or shop_house
         hamlet_3 quarter q0 mill_yard: no smithy or smithy_house or bellows_house
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 1 hamlet_1 hearthfolk city: 144 buildings, misses { "taken": 3522, "street": 739, "outline": 165, "wet": 19, "row": 11, "relief": 23, "wall_wet": 3 }, 0 faults
       seed 1 hamlet_2 steppe_riders town: 86 buildings, misses { "compound_castle": 1, "street": 180, "taken": 2207, "relief": 39, "outline": 51 }, 0 faults
       seed 1 hamlet_3 hedgefolk village: 17 buildings, misses { "acre": 166, "taken": 10063, "street": 475, "wet": 170, "quarter_watermill": 1, "quarter_trading_post": 1, "quarter_barn": 1, "quarter_home": 1 }, 3 faults
         hamlet_3 quarter q0 mill_yard: no windmill or watermill
         hamlet_3 quarter q0 mill_yard: no trading_post or shop_house
         hamlet_3 quarter q0 mill_yard: no barn or posting_house or caravanserai or stabbur
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 1 hamlet_1 fjordfolk town: 81 buildings, misses { "compound_castle": 1, "taken": 2951, "street": 241, "outline": 140, "wet": 15, "relief": 20 }, 0 faults
       seed 1 hamlet_2 hearthfolk capital: 265 buildings, misses { "compound_palace_court": 1, "street": 1728, "taken": 5065, "relief": 68, "outline": 36, "row": 26 }, 0 faults
       seed 1 hamlet_3 clanfolk village: 13 buildings, misses { "acre": 633, "taken": 9035, "street": 435, "wet": 68, "quarter_toll_house": 1, "quarter_clan_hall": 1, "quarter_watermill": 1, "quarter_smithy": 1, "quarter_trading_post": 1, "quarter_barn": 1, "quarter_home": 1 }, 7 faults
         hamlet_3 quarter q0 mill_yard: 13 houses round it, [14.0, 24.0] is right
         hamlet_3 quarter q0 mill_yard: no clan_hall
         hamlet_3 quarter q0 mill_yard: no windmill or watermill
         hamlet_3 quarter q0 mill_yard: no smithy
         hamlet_3 quarter q0 mill_yard: no trading_post or shop_house
         hamlet_3 quarter q0 mill_yard: no smithy or smithy_house or bellows_house
         hamlet_3 quarter q0 mill_yard: no barn or posting_house or caravanserai or stabbur
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 1 hamlet_1 fenfolk city: 173 buildings, misses { "taken": 5200, "street": 738, "relief": 72, "outline": 222, "wet": 34, "row": 30, "wall_wet": 3 }, 0 faults
       seed 1 hamlet_2 hearthfolk village: 23 buildings, misses { "street": 98, "taken": 6014, "relief": 177, "door": 1, "acre": 72 }, 1 faults
         hamlet_2 quarter: the common ground lies 2.21 m off its land at (-520.5065, 60.54122)
       seed 1 hamlet_3 hedgefolk town: 96 buildings, misses { "compound_castle": 1, "street": 443, "taken": 3316, "outline": 104, "wet": 1, "row": 1 }, 0 faults
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 2 hamlet_1 clanfolk town: 92 buildings, misses { "taken": 2714, "street": 261, "outline": 116 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 fenfolk town: 98 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "taken": 2378, "street": 367, "outline": 46, "relief": 11, "row": 12, "wet": 5 }, 0 faults
       seed 2 hamlet_3 wellfolk town: 99 buildings, misses { "compound_castle": 1, "street": 423, "taken": 2486, "row": 4, "wall_road": 2 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 forgefolk town: 80 buildings, misses { "taken": 2171, "street": 214, "row": 11, "outline": 34 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 canopy_kin town: 87 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "street": 216, "taken": 2127, "relief": 3, "outline": 75, "wet": 6 }, 0 faults
       seed 2 hamlet_3 imperial village: 21 buildings, misses { "taken": 10297, "street": 435, "relief": 36, "quarter_home": 1 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 hearthfolk hamlet: 8 buildings, misses { "street": 34, "taken": 1033 }, 0 faults
       seed 2 hamlet_2 fenfolk hamlet: 8 buildings, misses { "street": 72, "taken": 1114, "relief": 4, "acre": 97 }, 0 faults
       seed 2 hamlet_3 imperial town: 92 buildings, misses { "compound_castle": 1, "street": 595, "taken": 3247, "relief": 26, "outline": 151, "wall_road": 2 }, 1 faults
         hamlet_3 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
ok   35 settlements looked at
FAIL nothing loose, nothing askew: 19 faults { "hamlet_3": 16, "hamlet_2": 1, "hamlet_1": 2 }
ok   a barrel rolled into the open is caught
ok   a thing turned to the wall is caught
ok   a thing of nobody's is caught
FAIL a well in the middle of the way is caught
ok   a gate turned eleven degrees is caught
ok   a road that meets a wall and no gate is caught
ok   a gate with its sill a foot above the road is caught
ok   a gate with turf behind it is caught
ok   a stair across the way in is caught
FAIL a missing run is caught
ok   a run a metre and a half too high is caught
SUMMARY 3 FAILED
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_settlement_looks | - | RED (exit 1) | 429 | 3.2 | 0 | - | 3d268baf |
| test_settlement_planner | - | RED (exit 1) | 839 | 3.2 | 0 | - | 3d268baf |
| test_settlement_tiers | - | PASS | 818 | 3.2 | 0 | - | 3d268baf |
| test_settlement_animals | - | RED (exit 1) | 249 | 3.2 | 0 | - | 3d268baf |
| test_settlement_placement | - | RED (exit 1) | 506 | 3.2 | 0 | - | 3d268baf |
| test_settlement_voice | - | RED (exit 1) | 282 | 3.2 | 0 | - | 3d268baf |
| test_settlement_services | - | RED (exit 1) | 325 | 3.2 | 0 | - | 3d268baf |
| test_settlement_start | - | RED (exit 1) | 282 | 3.1 | 0 | - | 3d268baf |
| test_settlement_doors | --fixed-fps 60 | RED (exit 1) | 578 | 10.1 | 0 | - | 3d268baf |

test_settlement_looks, the failing lines:
```
FAIL plots_of: 234 plots, every one sound (33 faults)
SUMMARY 13/14
```

test_settlement_planner, the failing lines:
```
FAIL 40 places made of quarters over the same seeds: 40 faults in footprints, roads, doors, pads and reach
FAIL the planner costs 442.5 ms a settlement at load (gate 400 ms)
SUMMARY 22/24
```

test_settlement_animals, the failing lines:
```
FAIL seed 1: the trade and buildings call for their animals (settlement_hamlet_1 inn: horse/mule; settlement_hamlet_2 inn: horse/mule; settlement_hamlet_3 inn: horse/mule; settlement_hamlet_3 grain: oxen; settlement_hamlet_4 inn: horse/mule; settlement_hamlet_5: sheep; settlement_hamlet_5 inn: horse/mule; settlement_hamlet_5 grain: oxen)
FAIL seed 1: settlement_hamlet_4: after 8 s with a viewer circling, every animal is inside its pen (worst 0.00 m past the fence) and out of the walls
SUMMARY 51/53
```

test_settlement_placement, the failing lines:
```
FAIL nothing loose, nothing askew: 19 faults { "hamlet_3": 16, "hamlet_2": 1, "hamlet_1": 2 }
FAIL a well in the middle of the way is caught
FAIL a missing run is caught
SUMMARY 3 FAILED
```

test_settlement_voice, the failing lines:
```
CHECK FAIL VO4 a dearth is told by those it touches, and only then [[" of seed 3 day 3: 2 in 2 ways", " of seed 3 day 4: 2 in 2 ways"], []]
```

test_settlement_services, the failing lines:
```
FAIL settlement_hamlet_10: stall settlement_hamlet_10_s0 sells tools_weapons 48 (Belorgard 48) iron 25 (Belorgard 28) 
FAIL seed 1: no two settlements have the same price table
FAIL settlement_hamlet_12: stall settlement_hamlet_12_s0 sells tools_weapons 48 (Belorgard 48) iron 25 (Belorgard 28) 
FAIL seed 2: no two settlements have the same price table
SUMMARY 363/367
```

test_settlement_start, the failing lines:
```
FAIL seed 1: hamlet_5 has an inn bed 121 m from the arrival, and the knob takes "hamlet_5"
SUMMARY 64/65
```

test_settlement_doors, the failing lines:
```
FAIL seed 1: 196 of 198 doors face their street
FAIL seed 1: 197 of 198 have a clear way at knee height from the step before the door to the street
SUMMARY 28/30
```
