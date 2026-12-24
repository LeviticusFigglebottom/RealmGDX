# Result 1224_180226_worldgen (final, 19:10 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 8436e2571; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Struck by the lead (QUEUE.md, 24 December 14:20 ET): what has no row here is not run.**

test_settlement_street_net is no suite; test_street_net is run in its place. The suites this list shares with 1224_171704_worldgen run once, here.

**test_settlement_placement is green on 8436e257: the six faults of position and the planted road without a gate, red on this branch since cc6e5360, are mended.**

**test_out_of_the_water: one row red, OW7 (45 kg, from (-76, 22) toward (-97, 2): held at (-84.37, -3.72, 16.6)), in both runs and as on 50d05687; the trunk b7919ac0 is green there (out after 4.7 s).** So it is the home line's, and none of the commits since 50d05687. GT4 has the same place green on claude/prod-slopes-water 3894df29, which is not in this branch: taking that in is the likely cure. `only=seven` asks the four rows of this place alone.

9 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_out_of_the_water, test_out_of_the_water_only_seven.on_one_b7919ac0, test_out_of_the_water_only_seven.run2

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 164 | 2.1 | 2 |
| test_out_of_the_water | **red** | 1109 | 3.1 | 3 |
| test_out_of_the_water_only_seven.on_one_b7919ac0 | PASS | 241 | 3.0 | 3 |
| test_out_of_the_water_only_seven.run2 | **red** | 325 | 3.0 | 3 |
| test_region_sites | PASS | 259 | 2.9 | 3 |
| test_settlement_build | PASS | 210 | 4.9 | 2 |
| test_settlement_looks | PASS | 153 | 2.1 | 3 |
| test_settlement_placement | PASS | 273 | 2.1 | 1 |
| test_settlement_planner | PASS | 337 | 2.1 | 3 |
| test_settlement_tiers | PASS | 400 | 2.2 | 3 |
| test_street_net | PASS | 144 | 2.1 | 3 |

test_out_of_the_water:
```
  [FAIL] OW7 :: QA's place 7, from (-76, 22) toward (-97, 2), 45 kg: held, at (-84.37, -3.72, 16.6); at ten seconds (-84.37, -3.7, 16.59): no floor within 1.7 m
OUT OF THE WATER: 1 FAILED
```

test_out_of_the_water_only_seven.run2:
```
  [FAIL] OW7 :: QA's place 7, from (-76, 22) toward (-97, 2), 45 kg: held, at (-84.37, -3.72, 16.59); at ten seconds (-84.37, -3.69, 16.58): no floor within 1.7 m
```
