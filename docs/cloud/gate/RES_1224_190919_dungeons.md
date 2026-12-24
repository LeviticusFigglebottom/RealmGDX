# Result 1224_190919_dungeons (part, 10 to come, 20:43 UTC, by GT8)
- branch: claude/prod-words-whole@5f76546d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| op_and_lambda_lint | 0 | 192 | 0 | 0 |
| test_site_puzzles_alone | 0 | 111 | 0 | 0 |

**op_and_lambda_lint** (rc=0, 192 s)
```
78 passed in 34.40s
```

**test_site_puzzles_alone** (rc=0, 111 s)
```
  [PASS] [T1] runtime under 90 s -- 56679 ms: the plans 16029, their riddles 15824, the proofs 9061
=== 25 passed, 0 failed ===
```

test_site_puzzles_alone ran with every other game on the box suspended.

