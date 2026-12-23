# Result 1223_163523_worldgen (final, 16:42 UTC, by GT3)
- branch: claude/prod-worldgen-home @ f115f6dc5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**f115f6dc, test_biome_looks 136 of 140, four red rows (six on 5e8b9611):** the widths are all but mended, the narrowest 18 m (4 and 5 before; 20 wanted), fen / deepwood at (655, 78); three borders still go back too far on their way, two of them karst / mixed_forest, which had no red on 5e8b9611:
```
FAIL border mixed_forest/witchwood: near monotone (worst step back 100 %)
   border mixed_forest -> witchwood at (90, 654): change 0.064, 10-90 % width 84 m, biggest 1 m step 15 %, worst step back 100 %, patchy metres 93, a third land 0.00
FAIL border karst/mixed_forest: near monotone (worst step back 45 %)
   border karst -> mixed_forest at (-472, 671): change 0.065, 10-90 % width 100 m, biggest 1 m step 5 %, worst step back 45 %, patchy metres 52, a third land 0.00
FAIL border karst/mixed_forest: near monotone (worst step back 52 %)
   border karst -> mixed_forest at (-460, 630): change 0.065, 10-90 % width 156 m, biggest 1 m step 6 %, worst step back 52 %, patchy metres 68, a third land 0.00
```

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
