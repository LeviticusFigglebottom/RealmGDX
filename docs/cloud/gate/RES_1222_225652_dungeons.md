# Result 1222_225652_dungeons (part, 23:12 UTC)
- branch: claude/prod-dungeon-ends @ 272955ec; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 366 objects in 1 runs

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_barrow_mouth | PASS | 169 | 2.6 |  |
| test_save_released_formats | PASS | 37 | 1.6 |  |

To come: test_home_land, test_home_land:plant=cell, test_home_land:plant=stay, test_way_back, test_way_back:--seeds,2,--kinds,none,plant=ledge

## GT3 (23:14 UTC): test_home_land on 272955ec is RED so far (the run goes on; the plant cell shows the same)
```
FAIL the old save: its own ground but for the barrow's stair: without the stair 2b7e99e4c1439093 (was 2b7e99e4c1439093), 264 cells cut in [P: (-15.5, 136.25), S: (3.0, 5.5)], 24 changed outside it [(-15.375, 136.125), (-15.125, 136.125), (-14.875, 136.125), (-14.625, 136.125)], 1 of 8 steps
```
- **Good:** made without the stair, the ground is the old one to the last cell (2b7e99e4... twice). So nothing but the stair moved an old journey's land.
- **Red for two reasons:** 24 cells change outside the box, the first of them in the row at z 136.125, just before its edge at 136.25 (cells are 0.25 m; twelve make the box's width, so it is two rows; the other twelve are not printed). And only 1 of the 8 steps stands at its pad's height.
- The plant `cell` turns 24 into 25, so it is seen, but only by that number while the check is red without it.
