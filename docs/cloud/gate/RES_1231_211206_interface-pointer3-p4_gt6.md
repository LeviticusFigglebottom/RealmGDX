# Result 1231_211206_interface-pointer3-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-pointer @ bc8473f1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_mouse_business, test_mouse_every_page, test_roll_key, 21:13 UTC. **What is not named here is free.**

**test_mouse_business on bc8473f1: all 59 green, no KNOWN left.** The five deeds that failed by mouse on 76ae232f are all settled: a thing dragged into the empty chest, the map's wheel, the farewell, and in the photo mode the drag and the way out.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_mouse_business | bc8473f1 | pass | 179 | 4.9 | 0 |
| test_mouse_every_page | bc8473f1 | **FAIL** rc=2 | 736 | 5.1 | 0 |
| test_roll_key | bc8473f1 | pass | 136 | 4.7 | 0 |

**test_mouse_every_page** @ bc8473f1 (rc=2, 736 s)
```
  FAIL: 1.00 1600x900 valley / the Chronicle Book: a click on 'nothing' puts it away (not there)
  FAIL: 1.75 914x514 valley / the Chronicle Book: a click on 'nothing' puts it away (not there)
```
