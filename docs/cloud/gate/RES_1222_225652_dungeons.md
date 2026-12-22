# Result 1222_225652_dungeons (part, 23:12 UTC)
- branch: claude/prod-dungeon-ends @ 272955ec; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 366 objects in 1 runs

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_barrow_mouth | PASS | 169 | 2.6 |  |
| test_save_released_formats | PASS | 37 | 1.6 |  |

To come: test_home_land, test_home_land:plant=cell, test_home_land:plant=stay, test_way_back, test_way_back:--seeds,2,--kinds,none,plant=ledge
