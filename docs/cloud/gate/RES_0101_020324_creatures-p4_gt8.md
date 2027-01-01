# Result 0101_020324_creatures-p4_gt8 (FINAL, 02:45 UTC, by GT8)
- branch: claude/prod-creatures-procession-p4@7c87f415; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_db_bosses_unit | PASS | 0 | 57 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 145 | 0 | 0 |
| test_lord_bodies | **FAIL** | 1 | 145 | 0 | 0 |
| test_monster_forms | PASS | 0 | 44 | 0 | 0 |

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

**test_monster_forms** (rc=0, 44 s)
```
SUMMARY: 6/6 PASS, 0 FAIL
```

**Taken by GT8, 02:33 UTC: test_lord_bodies, test_monster_forms, test_db_bosses_unit, test_every_script_loads.** What is not named here is free.

**test_lord_bodies: 412 of 414. NAMED is the red you announced** (boss_blight_source: no bake). The other, END "every piece is either the thing or the body: 0 pieces of it, 72 of the body", is the same lord and was not announced: without the bake nothing of him counts as the thing; whether the bake alone cures it this run cannot say.

