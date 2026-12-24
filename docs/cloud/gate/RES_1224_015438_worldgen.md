# Result 1224_015438_worldgen (part, 12 to come, 02:29 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 43c67ffa8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_settlement_planner is green on 43c67ffa: the four red rows of 3229fadb (hamlet of 3 buildings, landmarks, fisheries, rural_spread) are mended.** Green too: tiers, actors, biome_looks.

**test_settlement_placement is red on 43c67ffa and green on the trunk 5db69a54, so it is this branch's:**

- 6 faults of position, all in seeds 1 and 2: hamlet_1 as a hearthfolk town and as a hearthfolk city (seed 1), no road through the middle of its gate, 13.0 m off, and none through the gates at (135, -657) and (174, -663); hamlet_3 as a fjordfolk village (seed 1), the gate's floor 0.17 m off its road at (-209, 460); hamlet_1 as a clanfolk town (seed 2), a gap of 7.6 m in the wall at (-423, -565)
- "a road that meets a wall and no gate is caught" fails: the planted fault is not caught any more

One run on 3229fadb follows, to say whether the lands or the three newest hamlet commits bring it.

8 pass, 4 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | PASS | 133 | 2.1 | 3 |
| test_settlement_actors | PASS | 122 | 2.1 | 3 |
| test_settlement_looks | PASS | 128 | 2.1 | 3 |
| test_settlement_people | PASS | 121 | 2.1 | 3 |
| test_settlement_placement | **red** | 205 | 2.2 | 3 |
| test_settlement_placement.on_3229fadb | **red** | 166 | 2.2 | 2 |
| test_settlement_placement.on_6c4a625e | **red** | 137 | 2.0 | 2 |
| test_settlement_placement.on_cc6e5360 | **red** | 126 | 2.0 | 2 |
| test_settlement_placement.on_trunk_5db69a54 | PASS | 110 | 2.2 | 2 |
| test_settlement_planner | PASS | 276 | 2.1 | 3 |
| test_settlement_services | PASS | 162 | 2.2 | 3 |
| test_settlement_tiers | PASS | 430 | 2.2 | 3 |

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
