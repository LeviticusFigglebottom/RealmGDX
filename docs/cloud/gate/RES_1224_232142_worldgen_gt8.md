# Result 1224_232142_worldgen_gt8 (part, 1 to come, 23:42 UTC, by GT8)
- branch: claude/prod-worldgen-places@e836d2c9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_culture_forms | PASS | 0 | 68 | 0 | 0 |
| test_place_ground | PASS | 0 | 195 | 0 | 0 |
| test_place_room | PASS | 0 | 617 | 0 | 0 |
| test_region_plan | PASS | 0 | 79 | 0 | 1 |
| test_region_sites | PASS | 0 | 181 | 0 | 0 |

**test_culture_forms** (rc=0, 68 s)
```
SUMMARY PASS
```

**test_place_ground** (rc=0, 195 s)
```
SUMMARY 8/8
```

**test_place_room** (rc=0, 617 s)
```
SUMMARY PASS
```

**test_region_plan** (rc=0, 79 s)
```
REGION_PLAN: 76 passed, 0 failed, 38836 ms
```

**test_region_sites** (rc=0, 181 s)
```
```

**Taken by GT8, 23:22 UTC: test_place_ground, test_place_room, test_region_plan, test_region_sites, test_culture_forms, test_wild_country_places.** What is not named here is not mine.

test_culture_forms: GT10 has it in 1224_232314, the same request over again on the same commit.

