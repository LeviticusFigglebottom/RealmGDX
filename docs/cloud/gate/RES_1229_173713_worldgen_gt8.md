# Result 1229_173713_worldgen_gt8 (5 answered, 2 to come, 29 December 18:02 UTC, by GT8)
- branch: claude/prod-worldgen-r29@f0a1d85b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: AGAIN_test_settlement_planner. Waiting: BASE86AE_test_settlement_planner.

Taken by GT8, 17:38 UTC: test_every_script_loads test_quarters test_parish test_settlement_doors test_settlement_planner. Free for others until a line here says otherwise: test_quarter_things test_hamlets_whole test_place_works test_region_plan.


test_settlement_planner: red only in its time, 452 ms a settlement of 400 (596 on d8ce9fd4 with GT4), with two others beside. It runs once more side by side with 86ae59887d, nothing else beside. test_parish (red on d8ce9fd4 in PA2) and test_quarters (red there in seed 1 hamlet_6) are green now.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 122 | 0 | 0 |
| test_parish | PASS | 0 | 182 | 0 | 0 |
| test_quarters | PASS | 0 | 206 | 0 | 0 |
| test_settlement_doors | **FAIL** | 1 | 240 | 0 | 0 |
| test_settlement_planner | **FAIL** | 1 | 391 | 0 | 0 |

**test_every_script_loads** (rc=0, 122 s)
```
```

**test_parish** (rc=0, 182 s)
```
```

**test_quarters** (rc=0, 206 s)
```
```

**test_settlement_doors** (rc=1, 240 s)
```
FAIL seed 2: the player's body walks in through 30 of 39 doorways and stands on the floor inside, at least 0.90 m in (worst 0.01 m off the floor line, slowest 151 frames)
SETTLEMENT DOORS: 1 FAILED
SUMMARY 29/30
(tail)
ok   seed 2: at 03:00 all 46 are indoors
-- region off
ok   region off: no doors
ok   region off: no settlement crowd
SETTLEMENT DOORS: 1 FAILED
SUMMARY 29/30
```

**test_settlement_planner** (rc=1, 391 s)
```
FAIL the planner costs 452.3 ms a settlement at load (gate 400 ms)
SETTLEMENT PLANNER: 1 FAILED
SUMMARY 22/23
(tail)
ok   settlement.max_tier maps to the wealth cap
ok   buildings follow their hamlet's biome; world.climate frozen changes 3 hamlet biome(s) (["tundra", "taiga", "taiga"])
     design setup with settlements 2876 ms; planner at most 452.3 ms a settlement
FAIL the planner costs 452.3 ms a settlement at load (gate 400 ms)
SETTLEMENT PLANNER: 1 FAILED
SUMMARY 22/23
```
