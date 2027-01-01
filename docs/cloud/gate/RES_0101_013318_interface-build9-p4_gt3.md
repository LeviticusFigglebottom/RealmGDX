# Result 0101_013318_interface-build9-p4_gt3 (FINAL, 02:45 UTC, by GT3)
- branch: claude/prod-interface-build @ 5ee154bc6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**GT3's three are answered on 5ee154bc6, FINAL:**

- **test_hurt_and_fight green, 14 of 14**: both reds of 1231_233941_interface-build5-p4 are cured.
- **test_hub_window_rule green, 42 of 42.**
- **test_map_country: 71 of 73, the two CM16 rows that were red before and nothing new**; CM13 and CM24 are green now. The two: `CM16: no town is without its name [["Belorgard", (450.0, 370.0), 1.5]]` (in the smallest window, 450 by 370, with the text at 1.5 the home town's own name is not on the map) and `CM16: on the smallest frame 16 moved`. They came with the interface work before cf3875d6c (GT9 found them on 56c21c6b9 too; green on 9d6bd438), not with the trade window.

**The trade window itself: test_trade_window is green on this sha** (0101_024500_t-small-mouse-p4, GT3). Nothing of GT3's part holds the join up.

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
