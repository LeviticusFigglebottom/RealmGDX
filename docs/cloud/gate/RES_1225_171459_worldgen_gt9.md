# Result 1225_171459_worldgen_gt9 (part, 4 to come, by GT9)
- branch: claude/prod-worldgen-shapes-ten @ 455075e3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 3 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 17:17 UTC: test_every_script_loads, test_quarters, test_settlement_doors, test_quarter_edge, test_post_rail, test_settlement_planner, test_region_plan, test_hamlets_whole.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 455075e3 | pass | 118 | 3.2 | 0 |
| test_quarters -- seeds=1,2,3,4,5,6,8 | 455075e3 | pass | 277 | 3.3 | 0 |
| test_post_rail | 455075e3 | pass | 94 | 4.1 | 0 |
| test_settlement_planner | 455075e3 | **FAIL** rc=1 | 321 | 3.2 | 0 |
| test_region_plan | 455075e3 | **FAIL** rc=1 | 68 | 3.2 | 0 |
| test_hamlets_whole | 455075e3 | **FAIL** rc=1 | 112 | 3.2 | 0 |

test_quarters -- seeds=1,2,3,4,5,6,8 @ 455075e3, lines asked for:
```
ok   seed 8 hamlet_2 is one quarter: ["landing, bank"]
```

**test_settlement_planner** @ 455075e3 (rc=1, 321 s)
```
FAIL planted: hamlets that string out along the road are found (1)
SETTLEMENT PLANNER: 1 FAILED
SUMMARY 22/23
```

**test_region_plan** @ 455075e3 (rc=1, 68 s)
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected 7f7519b5e9e13d8eb07b1a9f0089432776201b4a0bc3d0ba1c0ea9a2a361752c got bd7a492d34e195864d36191180ebcf75f9ec1d1f2f04f1ca097d13ed49f4f885
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 1a0539cec79ce5c34a74ca0109cd9c1d1ac53be061ae8a744bfb34d40679207f got 4ab0006351443f0eede93e9196c97d634f0f81f3aae801dcbd7a61b9e3a397e8
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected d1fe8c2ece2bb485c3743d09ce2bd378985df16ef0fc7c6ee33fd98727726eaa got 200c384720810c89c997557da5ab186ff9547ebbf592827917e16911ba9cef5a
```

**test_hamlets_whole** @ 455075e3 (rc=1, 112 s)
```
FAIL the audit finds no fault in any of them ["1 temperate hamlet_1: hamlet_1 square: 1 scraps of grass on its green, the greatest 2 m2", "1 temperate hamlet_2: hamlet_2 square: 2 scraps of grass on its green, the greatest 3 m2", "1 frozen hamlet_1: hamlet_1 square: 1 scraps of grass on its green, the greatest 2 m2", "1 frozen hamlet_2: hamlet_2 square: 1 scraps of grass on its green, the greatest 4 m2", "1 hot hamlet_2: hamlet_2 square: 1 scraps of grass on its green, the greatest 4 m2", "1 hot hamlet_3: hamlet_3 square: 1 scraps of grass on its green, the greatest 2 m2", "4 frozen hamlet_1: 
SUMMARY 1 FAILED
```
