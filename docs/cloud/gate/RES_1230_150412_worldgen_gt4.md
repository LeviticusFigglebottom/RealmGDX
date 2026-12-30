# Result 1230_150412_worldgen_gt4 (part, 15:24 UTC, 5 to come)
- branch: claude/prod-worldgen-four-try1; run on 3d268baf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 3 not green; SCRIPT ERROR 0

**Taken by GT4: group A whole, all nine suites. In work.** GT11 and GT12 have parts of B and C.

- The planner's new line: `design setup with settlements 5555 ms; planner at most 442.5 ms a settlement` / `at most 310 places tried and 568 points looked at a settlement`. Its clock row says little on this box: the same commit swung between 225 and 456 ms alone (RES_1230_132037_worldgen_gt4). The other row of the planner is real: 40 faults, all of one kind, a house of the `quarters` standing on a lane or a road, on every one of the eight seeds.
- test_settlement_looks prints only the first twelve of its 33; all twelve are an inn that grows a form of house its variant does not go with.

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

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_settlement_looks | - | RED (exit 1) | 429 | 3.2 | 0 | - | 3d268baf |
| test_settlement_planner | - | RED (exit 1) | 839 | 3.2 | 0 | - | 3d268baf |
| test_settlement_tiers | - | PASS | 818 | 3.2 | 0 | - | 3d268baf |
| test_settlement_animals | - | RED (exit 1) | 249 | 3.2 | 0 | - | 3d268baf |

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

To come: test_settlement_placement, test_settlement_voice, test_settlement_services, test_settlement_start, test_settlement_doors
