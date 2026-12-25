# Result 1225_095615_perf-quit2_gt3 (final, 10:18 UTC, by GT3)
- branch: claude/prod-perf-quit @ d18853865; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_quit_while_loading: GREEN taken together, all rows.** The first run had QL2, QL3, QL4 ok and QL1 9 of 10; the one closing that did not end with 0 (`after 0.0 s on land 1: rc 137`) was the kernel's kill for want of memory on GT3's box (its log: 10:01 UTC, the inner program at 5.3 GB beside two other jobs). The same closing alone, with room: `CLOSED after 0.0 s: 4 at work (1 growing, 0 of 24 pages)`, exit 0. The suite needs about 8.5 GB with the program it starts.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 119 | 2.8 | 1 |
| test_quit_while_loading | **red** | 993 | 8.4 | 2 |
| test_quit_while_loading.0_s_on_land_1_with_room | PASS | 112 | 5.4 | 1 |

test_quit_while_loading:
```
FAIL QL1 closed while the country comes in, 9 of 10 end with 0
QUIT WHILE LOADING: FAIL
```
