# Result 1225_154720_weapons-ownground2_gt8 (final, 16:59 UTC, by GT8)
- branch: claude/prod-slopes-ground@9ec8cbbf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 165 | 0 | 0 |
| test_own_ground | **FAIL** | 1 | 341 | 0 | 0 |

**test_every_script_loads** (rc=0, 165 s)
```
```

**test_own_ground** (rc=1, 341 s)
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
FAIL OG w salt_pans, level on shore, 750 m2: earth 217, of it heaped 87; water 54; bank on falling land 434
FAIL OG w fishing_weir, level on shallow, 840 m2: earth 102, of it heaped 1; water 388; bank on falling land 435
FAIL OG w charcoal_burners_clearing, level on wood, 624 m2: earth 190, of it heaped 35; water 0; bank on falling land 365
FAIL OG w woodcutters_camp, level on wood, 700 m2: earth 128, of it heaped 1; water 0; bank on falling land 404
FAIL OG w beehive_garden, level on level, 483 m2: earth 33, of it heaped 5; water 1; bank on falling land 338
FAIL OG w peat_cuttings, level on mire, 572 m2: earth 230, of it heaped 95; water 12; bank on falling land 335
FAIL OG w obsidian_quarry, level on bank, 648 m2: earth 220, of it heaped 92; water 0; bank on falling land 352
FAIL OG w waterhole, level on shallow, 624 m2: earth 1, of it heaped 1; water 236; bank on falling land 0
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
FAIL OG ct plague_village, level on level, 1368 m2: earth 80, of it heaped 9; water 0; bank on falling land 642
FAIL OG ct haunted_manor, level on level, 960 m2: earth 28, of it heaped 12; water 0; bank on falling land 463
FAIL OG ct gallows_hill, level on rise, 324 m2: earth 2, of it heaped 1; water 0; bank on falling land 127
FAIL OG ct gibbet_cage, level on crossroads, 169 m2: earth 1, of it heaped 1; water 1; bank on falling land 53
FAIL OG ct hanging_tree, level on roadside, 324 m2: earth 0, of it heaped 0; water 0; bank on falling land 43
FAIL OG ct execution_block, level on roadside, 210 m2: earth 2, of it heaped 2; water 0; bank on falling land 76
FAIL OG ct pirate_gibbets, level on shore, 294 m2: earth 1, of it heaped 1; water 0; bank on falling land 138
FAIL OG dg kurgan, open on rise, 1296 m2: earth 374, of it heaped 325; water 0; bank on falling land 0
FAIL OG dg hillfort, open on rise, 1600 m2: earth 318, of it heaped 316; water 0; bank on falling land 0
FAIL OG dg ruined_tower, open on rise, 576 m2: earth 109, of it heaped 91; water 0; bank on falling land 0
FAIL OG dg battlefield, open on open, 1280 m2: earth 235, of it heaped 121; water 0; bank on falling land 0
FAIL OG dg plague_pit, open on level, 440 m2: earth 66, of it heaped 32; water 0; bank on falling land 0
FAIL OG dg mausoleum_row, open on level, 1092 m2: earth 105, of it heaped 49; water 0; bank on falling land 0
FAIL OG dg giant_grave, open on open, 704 m2: earth 52, of it heaped 49; water 0; bank on falling land 0
FAIL OG dg bog_body_site, open on mire, 360 m2: earth 97, of it heaped 78; water 3; bank on falling land 0
FAIL OG dg cliff_dwellings, open on cliff, 704 m2: earth 131, of it heaped 97; water 0; bank on falling land 0
FAIL OG dg shipwreck, open on shore, 750 m2: earth 28, of it heaped 6; water 0; bank on falling land 0
FAIL OG dg drowned_village, open on shallow, 930 m2: earth 8, of it heaped 5; water 0; bank on falling land 0
FAIL OG dg bandit_camp, level on level, 812 m2: earth 213, of it heaped 156; water 0; bank on falling land 421
FAIL OG dg frozen_ship, level on shore, 644 m2: earth 1, of it heaped 1; water 0; bank on falling land 266
FAIL OG dg stilt_village_ruin, open on shallow, 841 m2: earth 5, of it heaped 2; water 0; bank on falling land 0
FAIL OG dg sand_swallowed_caravan, level on open, 672 m2: earth 169, of it heaped 136; water 0; bank on falling land 404
FAIL OG dg smugglers_cove, open on shore, 624 m2: earth 269, of it heaped 261; water 0; bank on falling land 0
FAIL OG dg wreckers_light, open on headland, 484 m2: earth 157, of it heaped 136; water 0; bank on falling land 0
FAIL OG cr dragon_skeleton, open on open, 1221 m2: earth 2, of it heaped 2; water 0; bank on falling land 0
FAIL OG cr termite_cathedral, open on open, 460 m2: earth 14, of it heaped 14; water 0; bank on falling land 0
FAIL OG cr wolf_den, open on wood, 320 m2: earth 17, of it heaped 17; water 0; bank on falling land 0
FAIL OG cr mammoth_graveyard, open on open, 990 m2: earth 22, of it heaped 20; water 0; bank on falling land 0
FAIL OG cr fossil_bed, open on open, 528 m2: earth 17, of it heaped 17; water 0; bank on falling land 0
FAIL OG cr monster_lair, open on wood, 400 m2: earth 26, of it heaped 25; water 0; bank on falling land 0
FAIL OG cr bone_pit, open on bank, 288 m2: earth 16, of it heaped 15; water 0; bank on falling land 0
FAIL OG u war_camp, open on roadside, 624 m2: earth 82, of it heaped 1; water 0; bank on falling land 0
FAIL OG u siege_lines, open on roadside, 476 m2: earth 44, of it heaped 41; water 0; bank on falling land 0
FAIL OG u border_post, level on roadside, 180 m2: earth 1, of it heaped 1; water 0; bank on falling land 84
FAIL OG5 shepherd_hut, land falling 0.000: at 16 of 19 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
FAIL OG4 shepherd_hut, land falling 0.125: 191 m2 of skin, 3 cells steeper than 45 degrees (worst 1.02), 148 of 438 rim corners stand proud of the turf
FAIL OG5 shepherd_hut, land falling 0.125: at 319 of 325 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
FAIL OG7 shepherd_hut, land falling 0.125: the new ground lies at most 0.55 m over the old heap
FAIL OG4 shepherd_hut, land falling 0.250: 425 m2 of skin, 20 cells steeper than 45 degrees (worst 1.08), 102 of 447 rim corners stand proud of the turf
FAIL OG5 shepherd_hut, land falling 0.250: at 737 of 741 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
FAIL OG7 shepherd_hut, land falling 0.250: the new ground lies at most 1.14 m over the old heap
FAIL OG5 waterhole, land falling 0.000: at 302 of 303 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
FAIL OG4 waterhole, land falling 0.125: 605 m2 of skin, 13 cells steeper than 45 degrees (worst 1.07), 30 of 573 rim corners stand proud of the turf
FAIL OG5 waterhole, land falling 0.125: at 978 of 1004 points a ray finds another ground than who goes without physics (within 0.030 m elsewhere)
FAIL OG7 waterhole, land falling 0.125: the new ground lies at most 1.08 m over the old heap
FAIL OG4 waterhole, land falling 0.250: 810 m2 of skin, 14 cells steeper than 45 degrees (worst 1.02), 128 of 359 rim corners stand proud of the turf
FAIL OG5 waterhole, land falling 0.250: at 1364 of 1390 points a ray finds another ground than who goes without physics (within 0.030 m elsewhere)
FAIL OG7 waterhole, land falling 0.250: the new ground lies at most 1.53 m over the old heap
FAIL OG5 windmill, land falling 0.000: at 83 of 88 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
FAIL OG5 windmill, land falling 0.125: at 412 of 419 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
FAIL OG7 windmill, land falling 0.125: the new ground lies at most 0.86 m over the old heap
FAIL OG4 windmill, land falling 0.250: 491 m2 of skin, 11 cells steeper than 45 degrees (worst 1.05), 63 of 402 rim corners stand proud of the turf
FAIL OG5 windmill, land falling 0.250: at 832 of 839 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
FAIL OG7 windmill, land falling 0.250: the new ground lies at most 2.04 m over the old heap
FAIL OG in all 77 kinds: 65 lay earth in voxels, 11 water, 40 a bank
SUMMARY test_own_ground: 94 failed
```

**Taken by GT8, 15:53 UTC: test_own_ground, test_place_bodies, test_every_script_loads.** What is not named here is not mine.

**test_own_ground: in the first table three of the 77 kinds are better than on 30e06f9d (windmill and shepherd_hut now lie clean, waterhole lays 1 instead of 79 of earth, no bank); the other kinds unchanged.** The rows OG4 to OG7 are new. Every row that is new or differs:
```
PASS OG w windmill, level on rise, 370 m2: earth 1, of it heaped 1; water 0; bank on falling land 0
FAIL OG w waterhole, level on shallow, 624 m2: earth 1, of it heaped 1; water 236; bank on falling land 0
PASS OG ct shepherd_hut, level on level, 288 m2: earth 0, of it heaped 0; water 0; bank on falling land 0
PASS OG4 shepherd_hut, land falling 0.000: 15 m2 of skin, 0 cells steeper than 45 degrees (worst 0.52), 0 of 102 rim corners stand proud of the turf
FAIL OG5 shepherd_hut, land falling 0.000: at 16 of 19 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
PASS OG6 shepherd_hut: of 13 hooks none stands more than 0.00 m from where it stood
PASS OG7 shepherd_hut, land falling 0.000: the new ground lies at most 0.03 m over the old heap
FAIL OG4 shepherd_hut, land falling 0.125: 191 m2 of skin, 3 cells steeper than 45 degrees (worst 1.02), 148 of 438 rim corners stand proud of the turf
FAIL OG5 shepherd_hut, land falling 0.125: at 319 of 325 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
PASS OG6 shepherd_hut: of 13 hooks none stands more than 0.00 m from where it stood
FAIL OG7 shepherd_hut, land falling 0.125: the new ground lies at most 0.55 m over the old heap
FAIL OG4 shepherd_hut, land falling 0.250: 425 m2 of skin, 20 cells steeper than 45 degrees (worst 1.08), 102 of 447 rim corners stand proud of the turf
FAIL OG5 shepherd_hut, land falling 0.250: at 737 of 741 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
PASS OG6 shepherd_hut: of 13 hooks none stands more than 0.00 m from where it stood
FAIL OG7 shepherd_hut, land falling 0.250: the new ground lies at most 1.14 m over the old heap
PASS OG4 waterhole, land falling 0.000: 194 m2 of skin, 0 cells steeper than 45 degrees (worst 0.52), 0 of 667 rim corners stand proud of the turf
FAIL OG5 waterhole, land falling 0.000: at 302 of 303 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
PASS OG6 waterhole: of 8 hooks none stands more than 0.16 m from where it stood
PASS OG7 waterhole, land falling 0.000: the new ground lies at most 0.16 m over the old heap
FAIL OG4 waterhole, land falling 0.125: 605 m2 of skin, 13 cells steeper than 45 degrees (worst 1.07), 30 of 573 rim corners stand proud of the turf
FAIL OG5 waterhole, land falling 0.125: at 978 of 1004 points a ray finds another ground than who goes without physics (within 0.030 m elsewhere)
PASS OG6 waterhole: of 8 hooks none stands more than 0.03 m from where it stood
FAIL OG7 waterhole, land falling 0.125: the new ground lies at most 1.08 m over the old heap
FAIL OG4 waterhole, land falling 0.250: 810 m2 of skin, 14 cells steeper than 45 degrees (worst 1.02), 128 of 359 rim corners stand proud of the turf
FAIL OG5 waterhole, land falling 0.250: at 1364 of 1390 points a ray finds another ground than who goes without physics (within 0.030 m elsewhere)
PASS OG6 waterhole: of 8 hooks none stands more than 0.03 m from where it stood
FAIL OG7 waterhole, land falling 0.250: the new ground lies at most 1.53 m over the old heap
PASS OG4 windmill, land falling 0.000: 67 m2 of skin, 0 cells steeper than 45 degrees (worst 1.00), 0 of 266 rim corners stand proud of the turf
FAIL OG5 windmill, land falling 0.000: at 83 of 88 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
PASS OG6 windmill: of 7 hooks none stands more than 0.16 m from where it stood
PASS OG7 windmill, land falling 0.000: the new ground lies at most 0.18 m over the old heap
PASS OG4 windmill, land falling 0.125: 256 m2 of skin, 10 cells steeper than 45 degrees (worst 1.06), 0 of 422 rim corners stand proud of the turf
FAIL OG5 windmill, land falling 0.125: at 412 of 419 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
PASS OG6 windmill: of 7 hooks none stands more than 0.02 m from where it stood
FAIL OG7 windmill, land falling 0.125: the new ground lies at most 0.86 m over the old heap
FAIL OG4 windmill, land falling 0.250: 491 m2 of skin, 11 cells steeper than 45 degrees (worst 1.05), 63 of 402 rim corners stand proud of the turf
FAIL OG5 windmill, land falling 0.250: at 832 of 839 points a ray finds another ground than who goes without physics (within 0.000 m elsewhere)
PASS OG6 windmill: of 7 hooks none stands more than 0.02 m from where it stood
FAIL OG7 windmill, land falling 0.250: the new ground lies at most 2.04 m over the old heap
FAIL OG in all 77 kinds: 65 lay earth in voxels, 11 water, 40 a bank
SUMMARY test_own_ground: 94 failed
```

**test_place_bodies had not begun; it runs on the newer 0f93ab44 (1225_164326).**

