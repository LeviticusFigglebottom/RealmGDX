# Result 1230_193129_worldgen_gt14 (complete, 19:57 UTC, by GT14)
- branch: claude/prod-worldgen-four-try9 @ 6284501fc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **0 pass, 3 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

**GT14 has test_settlement_placement and test_quarters: one red row each** (whole output below). settlement_placement: "nothing loose, nothing askew: 1 faults { "hamlet_2": 1 }". quarters: seed 3 hamlet_5: "hamlet_5 quarter q0 market_green: its middle is a bench, not its market_cross". Nothing in them is chance.

test_settlement_placement.r2, all lines:
```
       seed 1 hamlet_1 hearthfolk town: 95 buildings, misses { "taken": 2490, "street": 742, "outline": 211, "row": 9, "wet": 7, "relief": 42 }, 0 faults
       seed 1 hamlet_2 imperial city: 172 buildings, misses { "compound_castle": 1, "compound_palace_court": 1, "taken": 3923, "street": 907, "relief": 120, "outline": 308 }, 0 faults
       seed 1 hamlet_3 fjordfolk village: 23 buildings, misses { "street": 214, "taken": 9234, "wet": 15, "acre": 709 }, 0 faults
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 1 hamlet_1 hearthfolk city: 144 buildings, misses { "taken": 3522, "street": 739, "outline": 165, "wet": 19, "row": 11, "relief": 23, "wall_wet": 3 }, 0 faults
       seed 1 hamlet_2 steppe_riders town: 86 buildings, misses { "compound_castle": 1, "street": 180, "taken": 2207, "relief": 39, "outline": 51 }, 0 faults
       seed 1 hamlet_3 hedgefolk village: 23 buildings, misses { "street": 273, "taken": 8935, "wet": 22, "acre": 669 }, 0 faults
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 1 hamlet_1 fjordfolk town: 81 buildings, misses { "compound_castle": 1, "taken": 2951, "street": 241, "outline": 140, "wet": 15, "relief": 20 }, 0 faults
       seed 1 hamlet_2 hearthfolk capital: 265 buildings, misses { "compound_palace_court": 1, "street": 1728, "taken": 5065, "relief": 68, "outline": 36, "row": 26 }, 0 faults
       seed 1 hamlet_3 clanfolk village: 23 buildings, misses { "street": 159, "taken": 9905, "wet": 26, "acre": 654 }, 0 faults
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 1 hamlet_1 fenfolk city: 173 buildings, misses { "taken": 5200, "street": 738, "relief": 72, "outline": 222, "wet": 34, "row": 30, "wall_wet": 3 }, 0 faults
       seed 1 hamlet_2 hearthfolk village: 23 buildings, misses { "street": 98, "taken": 6014, "relief": 177, "door": 1, "acre": 72 }, 1 faults
         hamlet_2 quarter: the common ground lies 2.21 m off its land at (-520.5065, 60.54122) (its land 18.71; pads (-523.5, 63.5) 0.0/1.5 wide at 18.00, (-519.8, 57.8) 2.2/0.0 wide at 16.56, (-519.5, 63.8) 2.2/0.0 wide at 16.08, (-520.0, 59.8) 2.2/0.0 wide at 16.64, (-520.2, 62.0) 2.2/0.0 wide at 16.45, (-520.2, 60.0) 2.2/0.0 wide at 16.69)
       seed 1 hamlet_3 hedgefolk town: 96 buildings, misses { "compound_castle": 1, "street": 443, "taken": 3316, "outline": 104, "wet": 1, "row": 1 }, 0 faults
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 2 hamlet_1 clanfolk town: 91 buildings, misses { "taken": 2828, "street": 322, "outline": 121 }, 0 faults
       seed 2 hamlet_2 fenfolk town: 98 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "taken": 2387, "street": 368, "outline": 42, "relief": 11, "row": 12, "wet": 5 }, 0 faults
       seed 2 hamlet_3 wellfolk town: 99 buildings, misses { "compound_castle": 1, "street": 483, "taken": 2473, "relief": 1, "row": 2, "wall_road": 2 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 forgefolk town: 78 buildings, misses { "taken": 2171, "street": 131, "row": 15, "outline": 30 }, 0 faults
       seed 2 hamlet_2 canopy_kin town: 89 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "street": 227, "taken": 2165, "outline": 65, "relief": 1, "wet": 2 }, 0 faults
       seed 2 hamlet_3 imperial village: 23 buildings, misses { "street": 773, "taken": 10099, "relief": 54, "acre": 248 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 hearthfolk hamlet: 8 buildings, misses { "street": 34, "taken": 1033 }, 0 faults
       seed 2 hamlet_2 fenfolk hamlet: 8 buildings, misses { "street": 72, "taken": 1114, "relief": 4, "acre": 97 }, 0 faults
       seed 2 hamlet_3 imperial town: 92 buildings, misses { "compound_castle": 1, "street": 578, "taken": 3242, "relief": 26, "row": 1, "outline": 151, "wall_road": 2 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
ok   35 settlements looked at
FAIL nothing loose, nothing askew: 1 faults { "hamlet_2": 1 }
ok   a barrel rolled into the open is caught
ok   a thing turned to the wall is caught
ok   a thing of nobody's is caught
ok   a well in the middle of the way is caught
ok   a gate turned eleven degrees is caught
ok   a road that meets a wall and no gate is caught
ok   a gate with its sill a foot above the road is caught
ok   a gate with turf behind it is caught
ok   a stair across the way in is caught
ok   a missing run is caught
ok   a run a metre and a half too high is caught
SUMMARY 1 FAILED
```

test_quarters.r2, all lines:
```
ok   seed 1 has 14 places
ok   seed 1 hamlet_1 is one quarter: ["saw_yard, clearing"]
ok   seed 1 hamlet_1: no fault []
ok   planted: 'stand in one another' is seen
ok   planted: 'no way in' is seen
ok   planted: 'without a field' is seen
ok   planted: 'nothing common' is seen
ok   planted: 'belongs to none' is seen
ok   planted: 'houses round it' is seen
ok   planted: a yard on a shelf is seen
ok   planted: a jetty five metres short is seen
ok   planted: a field no way comes to is seen
ok   planted: a yard no way comes to is seen
ok   planted: a mill far from water and wind is seen
ok   this country has water
ok   planted: a house in the river is seen
ok   planted: a field in the river is seen
ok   seed 1 hamlet_2 is one quarter: ["orchard_yard, goose"]
ok   seed 1 hamlet_2: no fault []
ok   seed 1 hamlet_3 is one quarter: ["pilgrims_close, goose"]
ok   seed 1 hamlet_3: no fault []
ok   seed 1 hamlet_4 is one quarter: ["post, through"]
ok   seed 1 hamlet_4: no fault []
ok   seed 1 hamlet_5 is one quarter: ["posting_yard, through"]
ok   seed 1 hamlet_5: no fault []
ok   seed 1 hamlet_6 is one quarter: ["hide_yard, clearing"]
ok   seed 1 hamlet_6: no fault []
ok   seed 1 hamlet_7 is one quarter: ["landing, bank"]
ok   seed 1 hamlet_7: no fault []
ok   seed 1 hamlet_8 is one quarter: ["posting_yard, fields"]
ok   seed 1 hamlet_8: no fault []
ok   seed 1 hamlet_9 is one quarter: ["forge_yard, climb"]
ok   seed 1 hamlet_9: no fault []
ok   seed 1 hamlet_10 is one quarter: ["mill_yard, knoll"]
ok   seed 1 hamlet_10: no fault []
ok   seed 1 hamlet_10: a field begins 3.0 m from the road
ok   seed 1 hamlet_10: a field begins 3.0 m from the road
ok   seed 1 hamlet_11 is one quarter: ["burners, clearing"]
ok   seed 1 hamlet_11: no fault []
ok   seed 1 hamlet_12 is one quarter: ["farmyard, fields"]
ok   seed 1 hamlet_12: no fault []
ok   seed 1 hamlet_12: a field begins 3.0 m from the road
ok   seed 1 hamlet_12: a field begins 3.0 m from the road
ok   seed 1 hamlet_12: a field begins 3.0 m from the road
ok   seed 1 hamlet_13 is one quarter: ["pit_head, clearing"]
ok   seed 1 hamlet_13: no fault []
ok   seed 1 hamlet_14 is one quarter: ["burners, clearing"]
ok   seed 1 hamlet_14: no fault []
ok   seed 1 planned twice is the same
ok   seed 3 has 25 places
ok   seed 3 hamlet_1 is one quarter: ["mill_yard, stream"]
ok   seed 3 hamlet_1: no fault []
ok   seed 3 hamlet_1: a field begins 3.0 m from the road
ok   seed 3 hamlet_1: a field begins 3.0 m from the road
ok   seed 3 hamlet_2 is one quarter: ["burners, clearing"]
ok   seed 3 hamlet_2: no fault []
ok   seed 3 hamlet_3 is one quarter: ["pens, goose"]
ok   seed 3 hamlet_3: no fault []
ok   seed 3 hamlet_4 is one quarter: ["forge_yard, fields"]
ok   seed 3 hamlet_4: no fault []
ok   seed 3 hamlet_5 is one quarter: ["market_green, through"]
FAIL seed 3 hamlet_5: no fault ["hamlet_5 quarter q0 market_green: its middle is a bench, not its market_cross"]
ok   seed 3 hamlet_6 is one quarter: ["fold, goose"]
ok   seed 3 hamlet_6: no fault []
ok   seed 3 hamlet_7 is one quarter: ["forge_yard, fields"]
ok   seed 3 hamlet_7: no fault []
ok   seed 3 hamlet_8 is one quarter: ["pit_head, clearing"]
ok   seed 3 hamlet_8: no fault []
ok   seed 3 hamlet_9 is one quarter: ["farmyard, round"]
ok   seed 3 hamlet_9: no fault []
ok   seed 3 hamlet_9: a field begins 3.0 m from the road
ok   seed 3 hamlet_9: a field begins 3.0 m from the road
ok   seed 3 hamlet_9: a field begins 3.0 m from the road
ok   seed 3 hamlet_10 is one quarter: ["orchard_yard, fields"]
ok   seed 3 hamlet_10: no fault []
ok   seed 3 hamlet_11 is one quarter: ["posting_yard, fields"]
ok   seed 3 hamlet_11: no fault []
ok   seed 3 hamlet_12 is one quarter: ["landing, bank"]
ok   seed 3 hamlet_12: no fault []
ok   seed 3 hamlet_13 is one quarter: ["pit_head, climb"]
ok   seed 3 hamlet_13: no fault []
ok   seed 3 hamlet_14 is one quarter: ["burners, clearing"]
ok   seed 3 hamlet_14: no fault []
ok   seed 3 hamlet_15 is one quarter: ["mill_yard, knoll"]
ok   seed 3 hamlet_15: no fault []
ok   seed 3 hamlet_15: a field begins 3.0 m from the road
ok   seed 3 hamlet_15: a field begins 3.0 m from the road
ok   seed 3 hamlet_16 is one quarter: ["forge_yard, fields"]
ok   seed 3 hamlet_16: no fault []
ok   seed 3 hamlet_17 is one quarter: ["saw_yard, clearing"]
ok   seed 3 hamlet_17: no fault []
ok   seed 3 hamlet_18 is one quarter: ["fold, goose"]
ok   seed 3 hamlet_18: no fault []
ok   seed 3 hamlet_19 is one quarter: ["forge_yard, fields"]
ok   seed 3 hamlet_19: no fault []
ok   seed 3 hamlet_20 is one quarter: ["saw_yard, clearing"]
ok   seed 3 hamlet_20: no fault []
ok   seed 3 hamlet_21 is one quarter: ["farmyard, round"]
ok   seed 3 hamlet_21: no fault []
ok   seed 3 hamlet_21: a field begins 3.0 m from the road
ok   seed 3 hamlet_21: a field begins 3.0 m from the road
ok   seed 3 hamlet_21: a field begins 3.0 m from the road
ok   seed 3 hamlet_22 is one quarter: ["pilgrims_close, goose"]
ok   seed 3 hamlet_22: no fault []
ok   seed 3 hamlet_23 is one quarter: ["saw_yard, clearing"]
ok   seed 3 hamlet_23: no fault []
ok   seed 3 hamlet_24 is one quarter: ["hide_yard, goose"]
ok   seed 3 hamlet_24: no fault []
ok   seed 3 hamlet_25 is one quarter: ["forge_yard, fields"]
ok   seed 3 hamlet_25: no fault []
ok   seed 4 has 17 places
ok   seed 4 hamlet_1 is one quarter: ["orchard_yard, goose"]
ok   seed 4 hamlet_1: no fault []
ok   seed 4 hamlet_2 is one quarter: ["saw_yard, clearing"]
ok   seed 4 hamlet_2: no fault []
ok   seed 4 hamlet_3 is one quarter: ["pit_head, clearing"]
ok   seed 4 hamlet_3: no fault []
ok   seed 4 hamlet_4 is one quarter: ["forge_yard, fields"]
ok   seed 4 hamlet_4: no fault []
ok   seed 4 hamlet_5 is one quarter: ["posting_yard, through"]
ok   seed 4 hamlet_5: no fault []
ok   seed 4 hamlet_6 is one quarter: ["fold, goose"]
ok   seed 4 hamlet_6: no fault []
ok   seed 4 hamlet_7 is one quarter: ["post, street"]
ok   seed 4 hamlet_7: no fault []
ok   seed 4 hamlet_8 is one quarter: ["landing, bank"]
ok   seed 4 hamlet_8: no fault []
ok   seed 4 hamlet_9 is one quarter: ["posting_yard, fields"]
ok   seed 4 hamlet_9: no fault []
ok   seed 4 hamlet_10 is one quarter: ["farmyard, fields"]
ok   seed 4 hamlet_10: no fault []
ok   seed 4 hamlet_10: a field begins 3.0 m from the road
ok   seed 4 hamlet_11 is one quarter: ["forge_yard, fields"]
ok   seed 4 hamlet_11: no fault []
ok   seed 4 hamlet_12 is one quarter: ["hide_yard, goose"]
ok   seed 4 hamlet_12: no fault []
ok   seed 4 hamlet_13 is one quarter: ["saw_yard, clearing"]
ok   seed 4 hamlet_13: no fault []
ok   seed 4 hamlet_14 is one quarter: ["burners, clearing"]
ok   seed 4 hamlet_14: no fault []
ok   seed 4 hamlet_15 is one quarter: ["pit_head, clearing"]
ok   seed 4 hamlet_15: no fault []
ok   seed 4 hamlet_16 is one quarter: ["mill_yard, knoll"]
ok   seed 4 hamlet_16: no fault []
ok   seed 4 hamlet_16: a field begins 3.0 m from the road
ok   seed 4 hamlet_16: a field begins 3.0 m from the road
ok   seed 4 hamlet_17 is one quarter: ["saw_yard, clearing"]
ok   seed 4 hamlet_17: no fault []
ok   4 farms have 10 fields
ok   a hamlet that is a farmyard has a name of its own beside its village and a ground
ok   a hamlet that is a mill_yard has a name of its own beside its village and a ground
ok   a hamlet that is a landing has a name of its own beside its village and a ground
ok   a hamlet that is a saw_yard has a name of its own beside its village and a ground
ok   a hamlet that is a burners has a name of its own beside its village and a ground
ok   a hamlet that is a pit_head has a name of its own beside its village and a ground
ok   a hamlet that is a forge_yard has a name of its own beside its village and a ground
ok   a hamlet that is a fold has a name of its own beside its village and a ground
ok   a hamlet that is a posting_yard has a name of its own beside its village and a ground
ok   a hamlet that is a orchard_yard has a name of its own beside its village and a ground
ok   a hamlet that is a salt_pans has a name of its own beside its village and a ground
ok   a hamlet that is a pilgrims_close has a name of its own beside its village and a ground
ok   a hamlet that is a post has a name of its own beside its village and a ground
ok   a hamlet that is a pens has a name of its own beside its village and a ground
ok   a hamlet that is a hide_yard has a name of its own beside its village and a ground
QUARTERS: 1 FAILED
```

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_settlement_placement | 6284501f | **red** | 1 | 294 | 3308 | 0 | 0 | 1 |
| test_quarters | 6284501f | **red** | 1 | 274 | 3380 | 0 | 0 | 1 |
| test_settlement_placement (again, alone) | 6284501f | **red** | 1 | 288 | 3314 | 0 | 0 | 0 |

test_settlement_placement  (6284501f):
```
FAIL nothing loose, nothing askew: 1 faults { "hamlet_2": 1 }
SUMMARY 1 FAILED
```

test_quarters  (6284501f):
```
FAIL seed 3 hamlet_5: no fault ["hamlet_5 quarter q0 market_green: its middle is a bench, not its market_cross"]
QUARTERS: 1 FAILED
```

test_settlement_placement again, alone (6284501f):
```
FAIL nothing loose, nothing askew: 1 faults { "hamlet_2": 1 }
SUMMARY 1 FAILED
```
