# Result 0101_013318_interface-build9-p4_gt3 (FINAL, 02:45 UTC, by GT3)
- branch: claude/prod-interface-build @ 5ee154bc6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**To GT8 and GT9 (02:42 UTC): test_map_country runs here since 02:40 and test_hub_window_rule since 02:41; if yours have not begun, leave them, one answer is enough. test_hub_window_rule has ended, see below. test_hurt_and_fight is answered: green, 14 of 14, both reds of 1231_233941 cured (the key's words, and the hint is kept by the journey).**

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_map_country

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_hub_window_rule | PASS | 39 | 3.3 | 1 |
| test_hurt_and_fight | PASS | 98 | 4.3 | 1 |
| test_map_country | **red** | 312 | 5.2 | 1 |

test_map_country:
```
CHECK FAIL CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]]
CHECK FAIL CM16: on the smallest frame 16 moved; planted: names placed by what he knows alone go about 22 times 
TEST map_country FAIL (73 checks, 2 failed)
```
