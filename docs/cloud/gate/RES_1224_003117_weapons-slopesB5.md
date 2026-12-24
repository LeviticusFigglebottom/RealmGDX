# Result 1224_003117_weapons-slopesB5 (part, 01:41 UTC, 2 to come)
- branch: claude/prod-slopes-border2 @ abe4e87c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_region_sweep: no verdict yet.** 10 of 12; red are both "live under the focus and 250 m ahead" rows (1 and 0 misses under the rider, 102 and 84 looks ahead). They hang on how fast the block jobs run, and this run stood beside two data_tools and another valley suite (slowest block 2.25 s, median 0.59; GT5 read 1.2 s at the slowest on a quieter box). It is repeated with at most one light job beside (`region_sweep_quiet`).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_region_sweep | - | RED (exit 1) | 837 | 3.1 | 0 | - | abe4e87c |

test_region_sweep, the failing lines:
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 319 looks (1 misses) and so was the ground 250 m ahead (102 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 450 looks (0 misses) and so was the ground 250 m ahead (84 misses)
```

To come: region_sweep_quiet, test_border_walk
