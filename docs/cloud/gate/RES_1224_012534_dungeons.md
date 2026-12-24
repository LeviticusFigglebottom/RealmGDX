# Result 1224_012534_dungeons (part, 10 to come, 01:29 UTC, by GT8)
- branch: claude/prod-ladders@4d40e5dd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| lambda_lint | 0 | 7 | 0 | 0 |

**lambda_lint** (rc=0, 7 s)
```
6 passed in 3.84s
```

op_lint and lambda_lint: their own tests, then the check, as the gates of data_tools_ci.sh have them.

