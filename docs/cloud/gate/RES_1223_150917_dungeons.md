# Result 1223_150917_dungeons (part, 34 to come, 15:31 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@8ecc7f9d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| near_things | 0 | 64 | 0 | 0 |

**near_things** (rc=0, 64 s)
```
SUMMARY: 4/4 PASS, 0 FAIL
```

byhand_pure is the test as pushed with REALM_PZ_PURE=1 (PH0 to PH5). PH6 runs one process a seed (s1 to s12) and one a hand-made place, from a copy that builds only the seed it plays and leaves PH0 to PH5 to byhand_pure; the play is unchanged. test_site_dungeon_play with `--seeds 2`.



