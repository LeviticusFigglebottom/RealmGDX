# Result 1223_115310_dungeons (final, 12:07 UTC, by GT8)
- branch: claude/prod-content@0e2da5ad; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| content_12seeds | 1 | 194 | 0 | 0 |
| kept | 0 | 538 | 0 | 0 |
| mod_lint_pytest | 0 | 213 | 0 | 0 |

All 27 rows whole: `RES_1223_115310_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**content_12seeds** (rc=1, 194 s)
```
  [FAIL] SC1 2100 of 2100 plans fall short
  [FAIL] SC2 6 hand-made; borrowed_supper (hold): own 0 of 1; widows_light (hold): own 0 of 1; house_that_counts (hold): own 0 of 1; last_shift (hold): own 0 of 1; tower_downward (hold): own 0 of 1; drowned_choir (hold): own 0 of 1
SUMMARY test_site_content: 1 passed, 2 failed
27 rows
```

**kept** (rc=0, 538 s)
```
SUMMARY test_site_kept: 8 passed, 0 failed
```

**mod_lint_pytest** (rc=0, 213 s)
```
176 passed in 212.53s (0:03:32)
```

**What is left of ways and hidden: one plan of 2100** (a deep_delve, hidden); at 9d3e7139 it was ways 13 and hidden 14. A plan takes 45 ms on average, the longest 1548 ms (59 and 1758 before; other jobs beside, so a hint only). `own` is lacking everywhere until DB's half is there; riddles (delve 350, deep_delve 150) and families (398, 269) are unchanged.


