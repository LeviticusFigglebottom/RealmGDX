# Result 1230_145935_slopes-own2_gt5 (final, 15:37 UTC, by GT5; 3 of 3)
- taken by GT5, 2026-12-30 15:00 UTC
- **RED: test_place_bodies, two rows, both NEW on this branch: they pass on 86ae5988.** PB16: with water the windmill's shore keeps 5,939 of 17,493 columns of earth there, here 29,269 of 29,269. PB2 waterhole passes there for its three seeds, here seed 2 has 24,730 wall triangles, 24,000 allowed. (The base run's own red row is a clock: fossil_bed grown in 2,718 ms, 2,500 allowed.)
- branch: claude/prod-slopes-ground @ 85a1fa87; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_own_ground | **red** (exit 1) | 384 | 3.1 | 0 | 0 |
| test_place_bodies | **red** (exit 1) | 948 | 3.5 | 0 | 0 |
| test_place_bodies_on_base | **red** (exit 1) | 974 | 3.5 | 0 | 0 |





### test_own_ground: failing lines
```
FAIL OG y hot_spring, level on level, 324 m2: earth 10, of it heaped 10; water 0; bank on falling land 129
FAIL OG y fairy_ring, open on wood, 256 m2: earth 20, of it heaped 1; water 0; bank on falling land 0
FAIL OG y wayshrine, level on roadside, 144 m2: earth 10, of it heaped 1; water 0; bank on falling land 50
FAIL OG y ice_shrine, level on level, 156 m2: earth 1, of it heaped 1; water 0; bank on falling land 63
FAIL OG y wishing_well, level on level, 121 m2: earth 13, of it heaped 8; water 0; bank on falling land 43
FAIL OG y waterfall_grotto, level on cliff, 240 m2: earth 81, of it heaped 72; water 0; bank on falling land 107
FAIL OG y standing_stones, open on open, 441 m2: earth 9, of it heaped 9; water 0; bank on falling land 0
FAIL OG y giant_tree, open on wood, 484 m2: earth 32, of it heaped 31; water 0; bank on falling land 0
FAIL OG y natural_arch, open on cliff, 386 m2: earth 62, of it heaped 58; water 0; bank on falling land 0
FAIL OG y tor, open on rise, 310 m2: earth 59, of it heaped 58; water 1; bank on falling land 0
FAIL OG y slot_canyon, open on cliff, 446 m2: earth 247, of it heaped 225; water 4; bank on falling land 0
FAIL OG y chalk_figure, open on bank, 698 m2: earth 322, of it heaped 306; water 1; bank on falling land 0
FAIL OG sk spore_shrine, level on level, 224 m2: earth 0, of it heaped 0; water 0; bank on falling land 47
FAIL OG sk glass_garden, level on level, 380 m2: earth 0, of it heaped 0; water 0; bank on falling land 210
FAIL OG sk resonance_spire, level on level, 289 m2: earth 1, of it heaped 1; water 0; bank on falling land 151
FAIL OG sk skyshard_isle, level on level, 441 m2: earth 50, of it heaped 48; water 2; bank on falling land 124
FAIL OG sk inverted_waterfall, level on level, 256 m2: earth 15, of it heaped 8; water 0; bank on falling land 101
FAIL OG sk mirage_pool, level on level, 378 m2: earth 3, of it heaped 1; water 0; bank on falling land 157
FAIL OG sk mirage_shrine, level on level, 182 m2: earth 1, of it heaped 0; water 0; bank on falling land 111
FAIL OG sk sulfur_vent, level on level, 210 m2: earth 1, of it heaped 1; water 0; bank on falling land 101
FAIL OG w caravanserai, level on level, 900 m2: earth 312, of it heaped 84; water 2; bank on falling land 367
FAIL OG w floodgate, level on channel, 520 m2: earth 37, of it heaped 10; water 54; bank on falling land 0
FAIL OG w salt_pans, level on shore, 750 m2: earth 217, of it heaped 87; water 54; bank on falling land 0
FAIL OG w fishing_weir, level on shallow, 840 m2: earth 59, of it heaped 1; water 0; bank on falling land 0
FAIL OG w charcoal_burners_clearing, level on wood, 624 m2: earth 190, of it heaped 35; water 0; bank on falling land 365
FAIL OG w woodcutters_camp, level on wood, 700 m2: earth 128, of it heaped 1; water 0; bank on falling land 404
FAIL OG w beehive_garden, level on level, 483 m2: earth 33, of it heaped 5; water 1; bank on falling land 338
FAIL OG w peat_cuttings, level on mire, 572 m2: earth 230, of it heaped 95; water 12; bank on falling land 0
FAIL OG w obsidian_quarry, level on bank, 648 m2: earth 220, of it heaped 92; water 0; bank on falling land 352
FAIL OG w waterhole, level on shallow, 624 m2: earth 1, of it heaped 1; water 2; bank on falling land 0
FAIL OG w toll_bridge, level on bridge, 816 m2: earth 48, of it heaped 37; water 36; bank on falling land 1
FAIL OG w troll_bridge, level on bridge, 1056 m2: earth 71, of it heaped 49; water 50; bank on falling land 0
FAIL OG ct lighthouse, level on headland, 324 m2: earth 8, of it heaped 6; water 0; bank on falling land 160
FAIL OG ct hermit_cottage, level on level, 289 m2: earth 1, of it heaped 1; water 1; bank on falling land 107
FAIL OG ct witch_hut, level on wood, 256 m2: earth 3, of it heaped 2; water 0; bank on falling land 115
FAIL OG ct hunting_lodge, level on wood, 528 m2: earth 2, of it heaped 2; water 0; bank on falling land 253
FAIL OG ct nomad_camp, level on level, 840 m2: earth 10, of it heaped 1; water 0; bank on falling land 450
FAIL OG ct mushroom_hollow, level on wood, 361 m2: earth 57, of it heaped 57; water 0; bank on falling land 93
FAIL OG ct oracle_cave, level on cliff, 440 m2: earth 38, of it heaped 35; water 0; bank on falling land 203
FAIL OG ct leper_colony, level on level, 840 m2: earth 24, of it heaped 23; water 0; bank on falling land 635
```

### test_place_bodies: failing lines
```
FAIL PB2 waterhole: grows within its bounds  [seed 2: near 59126, far 5006, walls 24730, 625 ms]
FAIL PB16 no earth is heaped into the water  [[29269, 29269]]
```

### test_place_bodies_on_base: failing lines
```
FAIL PB2 fossil_bed: grows within its bounds  [seed 1: near 18596, far 9240, walls 4665, 2718 ms]
```

## Notes
- GT6 claimed both first (14:59:53); the runs here had begun already and stay as a second voice.
- test_own_ground: nothing new. The 73 red rows are the census (64 kinds lay earth, 10 water, 35 a bank), the same sums as on 35d0f674; GT6 compared the kinds by name with 8fa131d5 on this very commit and finds the same 73. Not run again.
- test_place_bodies: the same two rows as GT6, so not by chance. PB2 waterhole, seed 2: it is the walls that are over the row's bound, 24,730 against 24,000 (near 59,126 of 140,000 and far 5,006 of 14,000 are well inside). PB16: GT6 has it in words. It runs once on 86ae5988 to see whether either is older than this branch.
