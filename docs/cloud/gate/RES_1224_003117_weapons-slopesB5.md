# Result 1224_003117_weapons-slopesB5 (final)
- branch: claude/prod-slopes-border2 @ abe4e87c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 3 not green; SCRIPT ERROR 0

**test_border_walk: one way of 72 red, the same on both grounds, and it came with nature's plants.** Side 2 (z = +256), at x = 20: the walker does not get round an old oak (`oak_old`) in 20 s and stands at (20.4, 10.0, 256.8), right at the border. All else is green: what holds him is plants only (BW2), 9312 rays each and none without ground (BW3), all the plants caught. On 79c0bfc0, the commit before claude/one 37ceeb025 (nature) was merged, the suite was green (B4, GT6). So either that oak goes from the line, or the test's walker has to go further round a trunk that broad; that he truly cannot pass there by hand is not shown.

**test_region_sweep: no verdict yet.** 10 of 12; red are both "live under the focus and 250 m ahead" rows (1 and 0 misses under the rider, 102 and 84 looks ahead). They hang on how fast the block jobs run, and this run stood beside two data_tools and another valley suite (slowest block 2.25 s, median 0.59; GT5 read 1.2 s at the slowest on a quieter box). It is repeated with at most one light job beside (`region_sweep_quiet`).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_region_sweep | - | RED (exit 1) | 837 | 3.1 | 0 | - | abe4e87c |
| test_border_walk | - | RED (exit 1) | 1248 | 3.6 | 0 | 244 | abe4e87c |
| region_sweep_quiet | - | RED (exit 1) | 709 | 3.3 | 0 | - | abe4e87c |

test_region_sweep, the failing lines:
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 319 looks (1 misses) and so was the ground 250 m ahead (102 misses)
FAIL corner to corner (2998 m in 91 s): the ground under the focus was live at every one of 450 looks (0 misses) and so was the ground 250 m ahead (84 misses)
```

test_border_walk, the failing lines:
```
FAIL BW1 ground 2: 71 of 72 ways across the border are walked, the longest 20.0 s, the greatest detour 3.0 m
FAIL BW1 ground 1: 71 of 72 ways across the border are walked, the longest 20.0 s, the greatest detour 3.0 m
SUMMARY 2 FAILED
```

region_sweep_quiet, the failing lines:
```
FAIL east to west (2120 m in 64 s): the ground under the focus was live at every one of 322 looks (0 misses) and so was the ground 250 m ahead (4 misses)
FAIL three rides leave 1454.9, 1455.3 and 1461.8 MB: the third +6.51 MB over the second
```
