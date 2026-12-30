# Result 1230_090204_worldgen_gt4 (final)
- branch: claude/prod-country-b11; run on 7d0542fe; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**What GT4 has for points 3, 4 and 5 from the replaced commit a304b32025** (between the two only the two typed comparisons differ): test_walk_round_live PASS (371 s) and test_nature PASS (339 s), rows on RES_1230_085504_worldgen_gt4; point 4's test_lay_work PASS (202 s) and test_quarter_edge PASS (104 s). GT4 stopped test_quarter_edge_places there without a verdict, GT14 has it here. Point 5, also on a304b32025: test_horse_ground PASS (401 s; the horse's ground over the whole basin, bridges and river, against the full reckoning) and test_culture_halls PASS (262 s).
On 7d0542feb itself: test_ground_shortcuts.

**FINAL: all GT4 finished for this join is green, on the two commits together: seven suites, no red.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ground_shortcuts | - | PASS | 268 | 4.1 | 0 | - | 7d0542fe |
