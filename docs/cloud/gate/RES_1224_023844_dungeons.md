# Result 1224_023844_dungeons (final, 02:52 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@6b6113f8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_valley_site_dungeon_mount | 0 | 268 | 0 | 3 |

**test_valley_site_dungeon_mount** (rc=0, 268 s)
```
  [PASS] SM14 the level behind the stair was built ahead of him; going down took 3 ms on the main thread
  [PASS] SM15 a level that waits is the one of the plan the place has now (same plan: kept true)
SUMMARY: 24/24 PASS, 0 FAIL
```

SM14 still picks the level he stands on in this commit; see RES_1224_022051_dungeons.md for what it says with a real stair.

