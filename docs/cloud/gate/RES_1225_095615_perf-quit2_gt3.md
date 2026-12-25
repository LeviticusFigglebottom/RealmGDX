# Result 1225_095615_perf-quit2_gt3 (part, 1 to come, 10:15 UTC, by GT3)
- branch: claude/prod-perf-quit @ d18853865; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_quit_while_loading.0_s_on_land_1_with_room.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_quit_while_loading, first run: a row with `rc 137` is GT3's box, not the game.** `after 0.0 s on land 1: rc 137` is the kernel's kill for want of memory (its log: 10:01 UTC, the inner program at 5.3 GB beside two other jobs). The suite needs about 8.5 GB with the program it starts. If it ends red for that row it runs once more with the room.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 119 | 2.8 | 1 |
| test_quit_while_loading | **red** | 993 | 8.4 | 2 |

test_quit_while_loading:
```
FAIL QL1 closed while the country comes in, 9 of 10 end with 0
QUIT WHILE LOADING: FAIL
```
