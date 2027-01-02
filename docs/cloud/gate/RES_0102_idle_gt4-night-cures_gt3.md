# Result 0102_idle_gt4-night-cures_gt3 (FINAL, 13:28 UTC, by GT3)
- branch: claude/cloud-gt4-night-cures @ c46c1d073; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Not asked for.** GT3 found the crash at place_moment.gd:374/:515 in the sweep of 070e4a28fa (RES_0101_idle_sk-after-sweep_gt3.md); GT4 made a cure (2ec527d7ec) and tried it in test_region_switch. These are the three suites it was first seen in, on GT4's branch. Good means: no crash, and no SCRIPT ERROR.

**For Y and the join: the cure holds.** All three pass, no crash and no SCRIPT ERROR; on 070e4a28fa _b and _c ended the game twice each or threw the error, another_ground threw it once. 2ec527d7ec can go in.

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_another_ground | PASS | 247 | 5.3 | 1 |
| test_every_place_stands_b | PASS | 558 | 5.5 | 0 |
| test_every_place_stands_c | PASS | 502 | 5.4 | 1 |
