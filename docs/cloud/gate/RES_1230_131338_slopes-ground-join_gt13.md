# Result 1230_131338_slopes-ground-join_gt13 (finished, 13:27 UTC, by GT13)
- branch: claude/prod-slopes-ground @ 3664a665e0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 13:15 UTC: test_own_ground, test_every_script_loads.** What is not named here is free.
- **1 pass, 1 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0


- **test_own_ground: red as it was, nothing new to see.** Of 77 kinds 64 lay earth in voxels, 10 water, 35 a bank: the same three numbers GT5 had on 25 December (8f9047e5 and 35d0f674, 73 rows red); here 74 FAIL lines. The checks of the skin itself (OG4, OG5, OG6, OG11 at the windmill) are green. test_every_script_loads is green.

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_every_script_loads | 3664a665e0 | PASS | 175 | 3.0 | 1 | 0 |
| test_own_ground | 3664a665e0 | **red** | 408 | 3.1 | 0 | 0 |

### test_own_ground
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
