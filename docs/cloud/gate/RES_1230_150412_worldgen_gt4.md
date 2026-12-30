# Result 1230_150412_worldgen_gt4 (part, 15:20 UTC, 7 to come)
- branch: claude/prod-worldgen-four-try1; run on 3d268baf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 0

**Taken by GT4: group A whole, all nine suites. In work.** Groups B and C are free.

So far, every FAIL line uncut with the lines before it (the suite itself prints only the first twelve of the 33):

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

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_settlement_looks | - | RED (exit 1) | 429 | 3.2 | 0 | - | 3d268baf |
| test_settlement_planner | - | RED (exit 1) | 839 | 3.2 | 0 | - | 3d268baf |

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

To come: test_settlement_tiers, test_settlement_placement, test_settlement_animals, test_settlement_voice, test_settlement_services, test_settlement_start, test_settlement_doors
