# Result 1224_190919_dungeons (part, 5 to come, 20:54 UTC, by GT8)
- branch: claude/prod-words-whole@5f76546d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| op_and_lambda_lint | 0 | 192 | 0 | 0 |
| test_room_blueprints | 0 | 212 | 0 | 0 |
| test_site_dungeon_story | 0 | 87 | 0 | 0 |
| test_site_presets | 0 | 313 | 0 | 0 |
| test_site_puzzles_alone | 0 | 111 | 0 | 0 |
| test_site_secrets | 0 | 56 | 0 | 0 |
| test_toast_whole | 0 | 51 | 0 | 0 |

**op_and_lambda_lint** (rc=0, 192 s)
```
78 passed in 34.40s
```

**test_room_blueprints** (rc=0, 212 s)
```
=== ROOM BLUEPRINTS: 197 passed, 0 failed (151848 ms) ===
```

**test_site_dungeon_story** (rc=0, 87 s)
```
  [PASS] [T1] every id of kinds.json has text -- []
SUMMARY: 112/112 PASS, 0 FAIL
```

**test_site_presets** (rc=0, 313 s)
```
SUMMARY: 65/65 PASS, 0 FAIL, 277.6 s
```

**test_site_puzzles_alone** (rc=0, 111 s)
```
  [PASS] [T1] runtime under 90 s -- 56679 ms: the plans 16029, their riddles 15824, the proofs 9061
=== 25 passed, 0 failed ===
```

**test_site_secrets** (rc=0, 56 s)
```
=== SITE SECRETS: 84 passed, 0 failed (19675 ms) ===
```

**test_toast_whole** (rc=0, 51 s)
```
SUMMARY: 5/5 PASS, 0 FAIL
```

test_site_puzzles_alone ran with every other game on the box suspended: **T1 green, 56679 ms** (the plans 16029, their riddles 15824, the proofs 9061).

