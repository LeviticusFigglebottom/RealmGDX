# Result 1223_134045_dungeons (part, 2 to come, 14:02 UTC, by GT8)
- branch: claude/prod-content@41313160; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| loops | 0 | 59 | 0 | 0 |
| loops_old | 0 | 52 | 0 | 0 |
| op_lint | 1 | 89 | 0 | 0 |
| test_site_content | 1 | 175 | 0 | 0 |

All 129 rows whole: `RES_1223_134045_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**loops** (rc=0, 59 s)
```
51 rows
```

**loops_old** (rc=0, 52 s)
```
51 rows
```

**op_lint** (rc=1, 89 s)
```
op_lint: FAIL. The head of tools/op_lint/op_lint.py says why, and what to write instead.
(tail)
            world/dungeons/site/site_mission.gd:253  +
            world/dungeons/site/site_mission.gd:311  -
            world/dungeons/site/site_mission.gd:311  <
op_lint: NO LOCK world/dungeons/db/db_boss_book.gd:31  data: _data is read before a lock is taken: workers share it (the head of tools/op_lint/static_lint.py)
op_lint: NO LOCK world/dungeons/db/site_judge.gd:30  data: _data is read before a lock is taken: workers share it (the head of tools/op_lint/static_lint.py)
op_lint: NO LOCK world/dungeons/db/site_judge.gd:30  data: _data_id is read before a lock is taken: workers share it (the head of tools/op_lint/static_lint.py)
op_lint: NO LOCK world/dungeons/site/site_dungeon_planner.gd:82  biome_family: _family_cache is read before a lock is taken: workers share it (the head of tools/op_lint/static_lint.py)
op_lint: FAIL. The head of tools/op_lint/op_lint.py says why, and what to write instead.
```

**test_site_content** (rc=1, 175 s)
```
  [FAIL] SC1 2100 of 2100 plans fall short
  [FAIL] SC2 6 hand-made; borrowed_supper (hold): own 0 of 1; widows_light (hold): own 0 of 1; house_that_counts (hold): own 0 of 1; last_shift (hold): own 0 of 1; tower_downward (hold): own 0 of 1; drowned_choir (hold): own 0 of 1
SUMMARY test_site_content: 1 passed, 2 failed
27 rows
```

test_site_dungeon_mission does not exist on this commit; no other suite has that name.


