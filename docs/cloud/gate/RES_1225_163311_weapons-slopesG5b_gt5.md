# Result 1225_163311_weapons-slopesG5b_gt5 (partial, 16:41 UTC, by GT5; 1 of 2)
- taken by GT5, 2026-12-25 16:38 UTC
- branch: claude/prod-living-waters @ a9a18fe6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_post_rail | **red** (exit 1) | 1 | 0.0 | 1 | 0 |

Still to come: test_river_fall

### test_post_rail: failing lines
```
SCRIPT ERROR: Parse Error: There is already a variable named "ends" declared in this scope.
```

## Notes
- test_post_rail never ran: the script does not parse on a9a18fe6. test_post_rail.gd declares `ends` twice in one function, line 227 (`var ends: Array[Vector3]`) and line 250 (`var ends := 0`, used again at 298). No verdict on the rails; rename one of the two and ask again on the new sha.
