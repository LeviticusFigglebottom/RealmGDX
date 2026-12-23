# Result 1223_140959_dungeons (part, 2 to come, 14:16 UTC, by GT8)
- branch: claude/prod-content@d58d66a6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| loops | 0 | 38 | 0 | 0 |
| op_lint | 1 | 86 | 0 | 0 |

All 19 rows whole: `RES_1223_140959_dungeons_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**loops** (rc=0, 38 s)
```
19 rows
```

**op_lint** (rc=1, 86 s)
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


