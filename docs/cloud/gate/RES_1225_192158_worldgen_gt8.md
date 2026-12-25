# Result 1225_192158_worldgen_gt8 (part, 9 to come, 19:36 UTC, by GT8)
- branch: claude/prod-worldgen-shapes-ten@34aef738; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 139 | 0 | 0 |
| test_hamlets_whole | **FAIL** | 1 | 109 | 0 | 0 |
| test_quarter_edge | PASS | 0 | 67 | 0 | 0 |
| test_quarters_seeds_1_2 | PASS | 0 | 157 | 0 | 0 |
| test_quarters_seeds_5_7 | PASS | 0 | 173 | 0 | 0 |

**test_every_script_loads** (rc=0, 139 s)
```
```

**test_hamlets_whole** (rc=1, 109 s)
```
FAIL the audit finds no fault in any of them ["5 frozen hamlet_1: hamlet_1 square: roadside_well stands in the way to a stall at (-185.5, -572.5)", "5 hot hamlet_1: hamlet_1 square: village_well stands in the way to a stall at (-185.5, -572.5)", "5 hot hamlet_3: hamlet_3 square: roadside_well stands in the way to a stall at (513.5, 6.5)"]
SUMMARY 1 FAILED
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

ok   45 places with 310 homes, seeds [1, 2, 4, 5, 6], climates ["temperate", "frozen", "hot"]
ok   no home stands outside its place's outline []
FAIL the audit finds no fault in any of them ["5 frozen hamlet_1: hamlet_1 square: roadside_well stands in the way to a stall at (-185.5, -572.5)", "5 hot hamlet_1: hamlet_1 square: village_well stands in the way to a stall at (-185.5, -572.5)", "5 hot hamlet_3: hamlet_3 square: roadside_well stands
SUMMARY 1 FAILED
```

**test_quarter_edge** (rc=0, 67 s)
```
SUMMARY test_quarter_edge: 35 checks, 0 failed
```

**test_quarters_seeds_1_2** (rc=0, 157 s)
```
```

**test_quarters_seeds_5_7** (rc=0, 173 s)
```
```

**Taken by GT8, 19:26 UTC: test_every_script_loads, test_settlement_doors, test_settlement_planner, test_hamlets_whole, test_quarter_edge, test_quarters (three runs), and the count of house_overlaps.** What is not named here is not mine.

**test_hamlets_whole, its red in full:**
```
ok   45 places with 310 homes, seeds [1, 2, 4, 5, 6], climates ["temperate", "frozen", "hot"]
ok   no home stands outside its place's outline []
FAIL the audit finds no fault in any of them ["5 frozen hamlet_1: hamlet_1 square: roadside_well stands in the way to a stall at (-185.5, -572.5)", "5 hot hamlet_1: hamlet_1 square: village_well stands in the way to a stall at (-185.5, -572.5)", "5 hot hamlet_3: hamlet_3 square: roadside_well stands in the way to a stall at (513.5, 6.5)"]
SUMMARY 1 FAILED
```

