# RES 1230_152211_slopes-own3_gt7
- **FINAL**, GT7, 2026-12-30 17:03 UTC. claude/prod-slopes-ground 46ed7f8b1. **Taken by GT7, 15:23 UTC: test_own_ground, test_place_bodies.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- `test_own_ground` on 46ed7f8b1: **nothing new: the same census, 73 failed** as on 8fa131d5 and 85a1fa87 (GT6, GT13). Every other row is green, OG4 to OG8 and OG11 at the windmill on all three slopes among them.
  The 40 census lines GT6 printed for 85a1fa87 are here word for word, each number the same.
- `test_place_bodies`: green (858 s).

## Red
- `test_own_ground` rc 1, 311 s, 0 SCRIPT ERROR, peak 3201 MB, 1 beside at start
    - FAIL OG y hot_spring, level on level, 324 m2: earth 10, of it heaped 10; water 0; bank on falling land 129
    - FAIL OG y fairy_ring, open on wood, 256 m2: earth 20, of it heaped 1; water 0; bank on falling land 0
    - FAIL OG y wayshrine, level on roadside, 144 m2: earth 10, of it heaped 1; water 0; bank on falling land 50
    - FAIL OG y ice_shrine, level on level, 156 m2: earth 1, of it heaped 1; water 0; bank on falling land 63
    - FAIL OG y wishing_well, level on level, 121 m2: earth 13, of it heaped 8; water 0; bank on falling land 43
    - FAIL OG y waterfall_grotto, level on cliff, 240 m2: earth 81, of it heaped 72; water 0; bank on falling land 107
    - FAIL OG y standing_stones, open on open, 441 m2: earth 9, of it heaped 9; water 0; bank on falling land 0
    - FAIL OG y giant_tree, open on wood, 484 m2: earth 32, of it heaped 31; water 0; bank on falling land 0
    - FAIL OG y natural_arch, open on cliff, 386 m2: earth 62, of it heaped 58; water 0; bank on falling land 0
    - FAIL OG y tor, open on rise, 310 m2: earth 59, of it heaped 58; water 1; bank on falling land 0
    - FAIL OG y slot_canyon, open on cliff, 446 m2: earth 247, of it heaped 225; water 4; bank on falling land 0
    - FAIL OG y chalk_figure, open on bank, 698 m2: earth 322, of it heaped 306; water 1; bank on falling land 0
    - FAIL OG sk spore_shrine, level on level, 224 m2: earth 0, of it heaped 0; water 0; bank on falling land 47
    - FAIL OG sk glass_garden, level on level, 380 m2: earth 0, of it heaped 0; water 0; bank on falling land 210

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_place_bodies | 46ed7f8b1 | pass | 858 | 3.5 | 0 |
