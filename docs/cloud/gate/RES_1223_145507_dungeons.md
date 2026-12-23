# Result 1223_145507_dungeons (part, 4 to come, 15:56 UTC, by GT8)
- branch: claude/prod-content@ca752673; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| loops | 0 | 101 | 0 | 0 |
| test_db_judge | 0 | 77 | 0 | 0 |
| test_db_kinds | 1 | 69 | 0 | 0 |

All 151 rows whole: `RES_1223_145507_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**loops** (rc=0, 101 s)
```
151 rows
```

**test_db_judge** (rc=0, 77 s)
```
test_db_judge: 12 passed, 0 failed
```

**test_db_kinds** (rc=1, 69 s)
```
  [FAIL] [K0] 25 kinds; the twelve new ones have entrance, mood, puzzles, programme, text, real species; size text clean -- 25 kinds, missing ["den:rules"]
  [FAIL] [K2] dens at tier 1 only, 2-3 rooms on one level, no stair, lint clean; tiers read as named bands -- 97 dens, bad ["cave s5: 4 rooms 1 levels []", "cave s14: 4 rooms 1 levels []"], above tier 1 0, bands ["hold", "hold", "delve", "delve", "deep_delve", "deep_delve"]
SUMMARY: 19/21 PASS, 2 FAIL
```

**test_db_judge green. test_db_kinds 2 of 21 red,** the same as at 8cae4f82: K2 (some caves of tier 1 have 4 rooms, the test wants 2 or 3) and K0 (no size text for "den:rules").


