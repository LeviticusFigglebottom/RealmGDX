# Result 1223_155637_one-playtest3_e (part, 30 to come, 18:32 UTC, by GT8)
- branch: claude/pc-playtest3@c6f5dee3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| 382_test_review_loot_rebuild | 0 | 73 | 0 | 1 |
| 383_test_review_spell_refusal_text | 0 | 28 | 0 | 0 |
| 384_test_review_props_travel | 0 | 146 | 0 | 2 |
| 385_test_review_spells_rebuild | 0 | 165 | 0 | 2 |
| 386_test_review_loot_provenance_text | 0 | 1 | 0 | 0 |
| 387_test_review_empty_state_refresh | 0 | 4 | 0 | 1 |
| 388_test_region_plan | 0 | 89 | 0 | 1 |
| 389_test_chronicle_sites_and_poi_events | 0 | 1 | 0 | 0 |

**382_test_review_loot_rebuild** (rc=0, 73 s)
```
RESULT: 6 passed, 0 failed
```

**383_test_review_spell_refusal_text** (rc=0, 28 s)
```
RESULT: 10 passed, 0 failed
```

**384_test_review_props_travel** (rc=0, 146 s)
```
RESULT: 4 passed, 0 failed
```

**385_test_review_spells_rebuild** (rc=0, 165 s)
```
RESULT: 8 passed, 0 failed
```

**386_test_review_loot_provenance_text** (rc=0, 1 s)
```
RESULT: 2 passed, 0 failed
```

**387_test_review_empty_state_refresh** (rc=0, 4 s)
```
RESULT: 5 passed, 0 failed
```

**388_test_region_plan** (rc=0, 89 s)
```
REGION_PLAN: 76 passed, 0 failed, 41590 ms
```

**389_test_chronicle_sites_and_poi_events** (rc=0, 1 s)
```
```

**Core rows 382 (test_review_loot_rebuild) to 419 (test_db_bosses_e2e), taken by GT8 at the lead's word of 13:23 ET.** Counted as in GT7's, GT4's and GT6's files: the list of b39e1a4d, the five lints first (306 test_wild_scenic_reach, 344 test_world_furnished_inn, 381 test_drop_words). The number stands before each name. Run as the CI script runs them, without extra flags. A red one runs once more alone, then on claude/one 818bd4e4. test_draw_call_count (393) goes last and nearly alone: it needs 5 to 6 GB.


