# Result 1224_015438_worldgen (part, 6 to come, 03:16 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 43c67ffa8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**From 02:35 UTC the rest of this list runs on 50d05687**, the next commit of the branch (the mountains' climb as a slope; region_design.gd only): those rows name it.

**test_settlement_planner is green on 43c67ffa: the four red rows of 3229fadb (hamlet of 3 buildings, landmarks, fisheries, rural_spread) are mended.** Green too: tiers, actors, biome_looks.

**test_settlement_placement is red on 43c67ffa and green on the trunk 5db69a54, so it is this branch's:**

- 6 faults of position, all in seeds 1 and 2: hamlet_1 as a hearthfolk town and as a hearthfolk city (seed 1), no road through the middle of its gate, 13.0 m off, and none through the gates at (135, -657) and (174, -663); hamlet_3 as a fjordfolk village (seed 1), the gate's floor 0.17 m off its road at (-209, 460); hamlet_1 as a clanfolk town (seed 2), a gap of 7.6 m in the wall at (-423, -565)
- "a road that meets a wall and no gate is caught" fails: the planted fault is not caught any more

**The very same six faults, to the metre, stand on 3229fadb, 6c4a625e and cc6e5360** (23 Dec 06:29 ET, the first commit of the climate lands I tried), so none of the hamlet commits brings them; they came with cc6e5360 or before it on this line. The test and settlement_audit.gd are the same file on trunk and branch; region_planner.gd is not (460 lines). So the likeliest reading is that the towns of seeds 1 and 2 stand elsewhere now and meet cases the gate and wall code does not cover; that is a reading, not proved. It is the same age as the planner's rows that 43c67ffa has just mended.

13 pass, 6 not; SCRIPT ERROR lines 0; leaks at exit: test_out_of_the_water.on_50d05687, test_settlement_reasons.on_50d05687, test_z_belorgard_fit.on_50d05687

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | PASS | 133 | 2.1 | 3 |
| test_out_of_the_water.on_50d05687 | **red** | 1075 | 3.1 | 2 |
| test_settlement_actors | PASS | 122 | 2.1 | 3 |
| test_settlement_build.on_50d05687 | **red** | 241 | 4.7 | 1 |
| test_settlement_build.on_trunk_5db69a54 | PASS | 119 | 4.9 | 2 |
| test_settlement_doors.on_50d05687 | PASS | 346 | 4.7 | 2 |
| test_settlement_looks | PASS | 128 | 2.1 | 3 |
| test_settlement_people | PASS | 121 | 2.1 | 3 |
| test_settlement_placement | **red** | 205 | 2.2 | 3 |
| test_settlement_placement.on_3229fadb | **red** | 166 | 2.2 | 2 |
| test_settlement_placement.on_6c4a625e | **red** | 137 | 2.0 | 2 |
| test_settlement_placement.on_cc6e5360 | **red** | 126 | 2.0 | 2 |
| test_settlement_placement.on_trunk_5db69a54 | PASS | 110 | 2.2 | 2 |
| test_settlement_planner | PASS | 276 | 2.1 | 3 |
| test_settlement_reasons.on_50d05687 | PASS | 223 | 3.2 | 1 |
| test_settlement_services | PASS | 162 | 2.2 | 3 |
| test_settlement_tiers | PASS | 430 | 2.2 | 3 |
| test_street_net.on_50d05687 | PASS | 83 | 2.1 | 2 |
| test_z_belorgard_fit.on_50d05687 | PASS | 831 | 3.2 | 2 |

test_out_of_the_water.on_50d05687:
```
  [FAIL] OW7 :: QA's place 7, from (-76, 22) toward (-97, 2), 45 kg: held, at (-84.37, -3.72, 16.6); at ten seconds (-84.37, -3.7, 16.59): no floor within 1.7 m
OUT OF THE WATER: 1 FAILED
```

test_settlement_build.on_50d05687:
```
FAIL a roof over every building (1 without)
SETTLEMENT BUILD: 1 FAILED
```

test_settlement_placement:
```
FAIL nothing loose, nothing askew: 6 faults { "gate": 2, "way": 3, "wall": 1 }
FAIL a road that meets a wall and no gate is caught
SUMMARY 2 FAILED
```

test_settlement_placement.on_3229fadb:
```
FAIL nothing loose, nothing askew: 6 faults { "gate": 2, "way": 3, "wall": 1 }
FAIL a road that meets a wall and no gate is caught
SUMMARY 2 FAILED
```

test_settlement_placement.on_6c4a625e:
```
FAIL nothing loose, nothing askew: 6 faults { "gate": 2, "way": 3, "wall": 1 }
FAIL a road that meets a wall and no gate is caught
SUMMARY 2 FAILED
```

test_settlement_placement.on_cc6e5360:
```
FAIL nothing loose, nothing askew: 6 faults { "gate": 2, "way": 3, "wall": 1 }
FAIL a road that meets a wall and no gate is caught
SUMMARY 2 FAILED
```
