# Result 1224_180226_worldgen (part, 3 to come, 18:48 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 8436e2571; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_settlement_street_net is no suite; test_street_net is run in its place. The suites this list shares with 1224_171704_worldgen run once, here.

**test_settlement_placement is green on 8436e257: the six faults of position and the planted road without a gate, red on this branch since cc6e5360, are mended.**

7 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_sites | PASS | 259 | 2.9 | 3 |
| test_settlement_build | PASS | 210 | 4.9 | 2 |
| test_settlement_looks | PASS | 153 | 2.1 | 3 |
| test_settlement_placement | PASS | 273 | 2.1 | 1 |
| test_settlement_planner | PASS | 337 | 2.1 | 3 |
| test_settlement_tiers | PASS | 400 | 2.2 | 3 |
| test_street_net | PASS | 144 | 2.1 | 3 |
