# Result 1230_150412_worldgen_gt4 (part, 15:27 UTC, 4 to come)
- branch: claude/prod-worldgen-four-try1; run on 3d268baf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 4 not green; SCRIPT ERROR 0

**Taken by GT4: group A whole, all nine suites. In work.** Green so far: test_settlement_tiers. GT11 and GT12 have parts of B and C.

- The planner's new line: `design setup with settlements 5555 ms; planner at most 442.5 ms a settlement` / `at most 310 places tried and 568 points looked at a settlement`. Its clock row says little on this box: the same commit swung between 225 and 456 ms alone (RES_1230_132037_worldgen_gt4). The other row of the planner is real: 40 faults, all of one kind, a house of the `quarters` standing on a lane or a road, on every one of the eight seeds.
- test_settlement_looks prints only the first twelve of its 33; all twelve are an inn that grows a form of house its variant does not go with.
- **test_settlement_animals, seed 1, two rows.** The list in brackets is what is ASKED (green seed 2 prints one too), not what is missing. By the flocks printed above it, what is missing is all in settlement_hamlet_5 (grain, green a fold): **no sheep and no oxen**; it has cockerel, dog, hens, horses, mule, pig. The inns all have their horses. The other row, settlement_hamlet_4: worst 0.00 m past the fence, so not the fence: one stands in a wall. Seed 2 is green throughout. All lines of seed 1 are at the end.
- **test_settlement_placement:** 19 faults, sixteen of them in hamlet_3; and two planted rows bite no more (a well in the middle of the way, a missing run): they are planted on a place that has no such way or run now, or their fault drowns.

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

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_settlement_looks | - | RED (exit 1) | 429 | 3.2 | 0 | - | 3d268baf |
| test_settlement_planner | - | RED (exit 1) | 839 | 3.2 | 0 | - | 3d268baf |
| test_settlement_tiers | - | PASS | 818 | 3.2 | 0 | - | 3d268baf |
| test_settlement_animals | - | RED (exit 1) | 249 | 3.2 | 0 | - | 3d268baf |
| test_settlement_placement | - | RED (exit 1) | 506 | 3.2 | 0 | - | 3d268baf |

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

To come: test_settlement_voice, test_settlement_services, test_settlement_start, test_settlement_doors
