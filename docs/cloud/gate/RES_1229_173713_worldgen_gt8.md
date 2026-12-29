# Result 1229_173713_worldgen_gt8 (4 answered, 1 to come, 29 December 17:55 UTC, by GT8)
- branch: claude/prod-worldgen-r29@f0a1d85b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_settlement_doors. Waiting: nothing.

Taken by GT8, 17:38 UTC: test_every_script_loads test_quarters test_parish test_settlement_doors test_settlement_planner. Free for others until a line here says otherwise: test_quarter_things test_hamlets_whole test_place_works test_region_plan.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 122 | 0 | 0 |
| test_parish | PASS | 0 | 182 | 0 | 0 |
| test_quarters | PASS | 0 | 206 | 0 | 0 |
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
