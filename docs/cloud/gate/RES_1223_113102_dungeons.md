# Result 1223_113102_dungeons (part, 33 to come, 11:44 UTC, by GT8)
- branch: claude/prod-content@9d3e7139; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| content_12seeds | 1 | 224 | 0 | 0 |

All 27 rows whole: `RES_1223_113102_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**content_12seeds** (rc=1, 224 s)
```
  [FAIL] SC1 2100 of 2100 plans fall short
  [FAIL] SC2 6 hand-made; borrowed_supper (hold): own 0 of 1; widows_light (hold): own 0 of 1; house_that_counts (hold): own 0 of 1; last_shift (hold): own 0 of 1; tower_downward (hold): own 0 of 1; drowned_choir (hold): own 0 of 1
SUMMARY test_site_content: 1 passed, 2 failed
27 rows
```

No test_site_moments and no suite named for the site save on this branch (test_site_kept covers it); blueprint_lint and save_audit are gates of data_tools. test_site_dungeon_play with `--seeds 2` (8 seeds need some two hours here); build by kinds in two parts, entrance by id in three, both at their own seeds.

**test_site_content SC1, SC2 (first part):** 2100 of 2100 plans fall short, by size: den own 300; hold own 600, ways 13, hidden 7; delve own 600, families 398, riddles 350, hidden 1; deep_delve own 600, families 269, riddles 150, hidden 6. Every plan lacks `own`, which fits `ThemeData: no dungeons/own.json for theme 'fantasy'` (DB's half). So without DB's half the shortfalls that remain are riddles and families in delves and deep delves, and a few ways and hidden. SC2: all six hand-made ones lack only own (0 of 1). SC3 green.


