# Result 1224_171936_dungeons (final, 22:48 UTC, by GT8)
- branch: claude/prod-content@1cb137ce; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| lambda_lint | PASS | 0 | 10 | 0 | 0 |
| op_lint | PASS | 0 | 192 | 0 | 0 |
| test_db_judge | PASS | 0 | 92 | 0 | 0 |
| test_db_kinds | PASS | 0 | 98 | 0 | 0 |
| test_lord_halls | PASS | 0 | 493 | 0 | 0 |
| test_site_content | **FAIL** | 1 | 277 | 0 | 0 |

All 27 rows whole: `RES_1224_171936_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**lambda_lint** (rc=0, 10 s)
```
6 passed in 3.98s
```

**op_lint** (rc=0, 192 s)
```
78 passed in 53.65s
```

**test_db_judge** (rc=0, 92 s)
```
test_db_judge: 12 passed, 0 failed
```

**test_db_kinds** (rc=0, 98 s)
```
SUMMARY: 21/21 PASS, 0 FAIL
```

**test_lord_halls** (rc=0, 493 s)
```
SUMMARY: 4 passed, 0 failed
```

**test_site_content** (rc=1, 277 s)
```
  [FAIL] SC1 2100 of 2100 plans fall short
  [FAIL] SC2 6 hand-made; borrowed_supper (hold): own 0 of 1; widows_light (hold): own 0 of 1; house_that_counts (hold): own 0 of 1; last_shift (hold): own 0 of 1; tower_downward (hold): own 0 of 1; drowned_choir (hold): own 0 of 1
SUMMARY test_site_content: 1 passed, 2 failed
27 rows
```

**Closed: 1224_191029_dungeons (claude/prod-cave-walls 0f9df624) drops the rows that are missing here.** test_site_content SC1 and SC2 are red as known (they wait for another branch).

