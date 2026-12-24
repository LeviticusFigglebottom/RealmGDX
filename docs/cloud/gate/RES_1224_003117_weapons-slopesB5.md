# Result 1224_003117_weapons-slopesB5 (part, 01:40 UTC, 1 to come)
- branch: claude/prod-slopes-border2 @ abe4e87c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_region_sweep | - | RED (exit 1) | 837 | 3.1 | 0 | - | abe4e87c |

test_region_sweep, the failing lines:
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 319 looks (1 misses) and so was the ground 250 m ahead (102 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 450 looks (0 misses) and so was the ground 250 m ahead (84 misses)
```

To come: test_border_walk
