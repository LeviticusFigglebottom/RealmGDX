# Result 1223_194935_dungeons (part, 19 to come, 19:56 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@d19d4c80; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| near_things | 0 | 71 | 0 | 0 |

**near_things** (rc=0, 71 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] NT1 on the line 1 (boxes 1, first (-0.45, 0.0, 1.35, 1.0), what hangs on it 1), before a hand 1, beside the lens 1
  [PASS] NT2 before him 0, at his side 0, behind the lens 0, across the room 0, his own view 0
  [PASS] NT5 grazed: gone 0, boxes 1, share gone 0.0
  [PASS] NT6 half gone after the first quarter second: 0 of 120 pictures; planted, without the margin: 60
  [PASS] NT3 on the way back 0.60, then 0, what hangs on it 0, boxes 0
  [PASS] NT4 337 things in three places; []
SUMMARY: 6/6 PASS, 0 FAIL
```

READY gate, all on d19d4c80. byhand_pure with REALM_PZ_PURE=1, each hand-made place with REALM_PZ_QUICK=1 beside REALM_PZ_ONLY; test_site_dungeon_play with `--seeds 2`.


