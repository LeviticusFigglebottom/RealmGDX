# Result 1223_163523_worldgen (final, 16:41 UTC, by GT3)
- branch: claude/prod-worldgen-home @ f115f6dc5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | **red** | 92 | 2.2 | 3 |

test_biome_looks:
```
FAIL border mixed_forest/witchwood: near monotone (worst step back 100 %)
FAIL border karst/mixed_forest: near monotone (worst step back 45 %)
FAIL border karst/mixed_forest: near monotone (worst step back 52 %)
FAIL every border changes colour over >= 20 m ([18, 22, 25, 25, 29, 31, 32, 32, 35, 36, 41, 41, 47, 48, 49, 51, 54, 58, 60, 61, 64, 65, 67, 67, 68, 69, 70, 72, 73, 81, 84, 84, 93, 94, 99, 100, 103, 109, 129, 156, 162])
FAIL: 136 passed, 4 failed
```
