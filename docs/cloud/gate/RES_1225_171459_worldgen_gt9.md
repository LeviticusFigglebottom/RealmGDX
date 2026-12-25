# Result 1225_171459_worldgen_gt9 (part, 7 to come, by GT9)
- branch: claude/prod-worldgen-shapes-ten @ 455075e3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 7 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 17:17 UTC: test_every_script_loads, test_quarters, test_settlement_doors, test_quarter_edge, test_post_rail, test_settlement_planner, test_region_plan, test_hamlets_whole.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 455075e3 | pass | 118 | 3.2 | 0 |
| test_post_rail | 455075e3 | pass | 94 | 4.1 | 0 |
| test_hamlets_whole | 455075e3 | **FAIL** rc=1 | 112 | 3.2 | 0 |

**test_hamlets_whole** @ 455075e3 (rc=1, 112 s)
```
FAIL the audit finds no fault in any of them ["1 temperate hamlet_1: hamlet_1 square: 1 scraps of grass on its green, the greatest 2 m2", "1 temperate hamlet_2: hamlet_2 square: 2 scraps of grass on its green, the greatest 3 m2", "1 frozen hamlet_1: hamlet_1 square: 1 scraps of grass on its green, the greatest 2 m2", "1 frozen hamlet_2: hamlet_2 square: 1 scraps of grass on its green, the greatest 4 m2", "1 hot hamlet_2: hamlet_2 square: 1 scraps of grass on its green, the greatest 4 m2", "1 hot hamlet_3: hamlet_3 square: 1 scraps of grass on its green, the greatest 2 m2", "4 frozen hamlet_1: 
SUMMARY 1 FAILED
```
