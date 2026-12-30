# Result 1230_090204_worldgen_gt4 (final)
- branch: claude/prod-country-b11; run on 7d0542fe; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**What GT4 has for points 3, 4 and 5 from the replaced commit a304b32025** (between the two only the two typed comparisons differ): test_walk_round_live PASS (371 s) and test_nature PASS (339 s), rows on RES_1230_085504_worldgen_gt4; point 4's test_lay_work PASS (202 s) and test_quarter_edge PASS (104 s). GT4 stopped test_quarter_edge_places there without a verdict, GT14 has it here. test_horse_ground and test_culture_halls are finishing on a304b32025; their verdicts come on this page.
On 7d0542feb itself: test_ground_shortcuts.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ground_shortcuts | - | PASS | 268 | 4.1 | 0 | - | 7d0542fe |
