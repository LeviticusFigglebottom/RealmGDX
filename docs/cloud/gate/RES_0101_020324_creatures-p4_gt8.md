# Result 0101_020324_creatures-p4_gt8 (part, 1 to come, 02:45 UTC, by GT8)
- branch: claude/prod-creatures-procession-p4@7c87f415; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_bosses_unit | PASS | 0 | 57 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 145 | 0 | 0 |
| test_lord_bodies | **FAIL** | 1 | 145 | 0 | 0 |

**test_db_bosses_unit** (rc=0, 57 s)
```
SUMMARY: 47/47 PASS, 0 FAIL
```

**test_every_script_loads** (rc=0, 145 s)
```
```

**test_lord_bodies** (rc=1, 145 s)
```
  [FAIL] NAMED :: every lord has the body he is given - 23 named; gone: ["boss_blight_source: no bake"]
  [FAIL] END :: boss_blight_source: every piece is either the thing or the body - 0 pieces of it, 72 of the body
SUMMARY 412 passed, 2 failed
```

**Taken by GT8, 02:33 UTC: test_lord_bodies, test_monster_forms, test_db_bosses_unit, test_every_script_loads.** What is not named here is free.

