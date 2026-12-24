# Result 1224_003117_weapons-slopesB5 (final)
- branch: claude/prod-slopes-border2 @ abe4e87c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 3 not green; SCRIPT ERROR 0

**test_border_walk: one way of 72 red, the same on both grounds, and it came with nature's plants.** Side 2 (z = +256), at x = 20: the walker does not get round an old oak (`oak_old`) in 20 s and stands at (20.4, 10.0, 256.8), right at the border. All else is green: what holds him is plants only (BW2), 9312 rays each and none without ground (BW3), all the plants caught. On 79c0bfc0, the commit before claude/one 37ceeb025 (nature) was merged, the suite was green (B4, GT6). So either that oak goes from the line, or the test's walker has to go further round a trunk that broad; that he truly cannot pass there by hand is not shown.

**test_region_sweep: red in both runs, on no row in both alike but one, and it cannot be this branch's: abe4e87c differs from claude/one 37ceeb025 by test_border_walk.gd alone.** What it says, it says of the trunk on this box:
- ground 250 m ahead late: 102 and 84 looks on a crowded box (two data_tools and a valley suite beside), 4 and 0 with one light job beside. Under the rider 1 and 0, then 0 and 0. So this row hangs on load; the 4 of 322 are what is left. GT5 had 0 on the nature join 48a763c12.
- the third ride leaves 6.51 MB more than the second in the quiet run, 0.54 in the first: not steady, one run each, no cause named.
- memory given back in both (+38 and +43 MB, 48 allowed).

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
