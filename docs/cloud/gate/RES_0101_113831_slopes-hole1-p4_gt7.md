# RES 0101_113831_slopes-hole1-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 16:56 UTC. claude/prod-slopes-waterhole 7fc7f2106. **Taken by GT7, 11:41 UTC: test_own_ground, test_place_greens, test_place_bodies, test_place_bodies_stand, test_place_signs.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_own_ground: one row is new, OG12 at the waterhole;** the other 73 are the old census, as on 57a47779 and b08920932 (GT5, GT6: 64 kinds lay earth in voxels, 10 water, 35 a bank). OG14, the country's water there, is green. OG12 whole: one soil face of a footing looks out of the ground on the third of the three slopes:
```
PASS OG12 shepherd_hut: faces of footings that look out of the ground, by role: [{ "timber": [37, (3.8, -2.9, -5.8)], "plank": [23, (-5.6, -2.9, -3.6)] }, { "plank": [36, (-7.6, -2.9, -4.9)], "timber": [37, (1.9, -2.9, -3.8)] }, { "timber": [56, (3.7, -2.9, -6.6)], "plank": [22, (-4.8, -2.9, -5.8)] }]
FAIL OG12 waterhole: faces of footings that look out of the ground, by role: [{  }, {  }, { "soil": [1, (12.1, -2.9, 2.3)] }]; planted, without its floor: { "water": [31, (-8.7, -2.9, 0.1)], "stone": [37, (4.4, -2.9, 1.6)], "bone": [1, (10.8, -2.9, 5.7)], "bark": [34, (2.6, -2.9, 5.9)], "timber": [10, (4.1, -2.9, 8.400001)], "plank": [13, (8.7, -2.9, 9.3)] }
PASS OG12 windmill: faces of footings that look out of the ground, by role: [{ "bark": [728, (-8.8, -2.9, -5.1)], "stone": [16, (6.4, -2.9, -0.3)], "plank": [6, (-8.6, -2.9, 5.1)], "canvas": [16, (3.6, -2.9, 5.1)], "timber": [2, (-1.8, -2.9, 6.7)] }, { "stone": [45, (-0.3, -2.9, -2.6)], "timber": [46, (0.6, -2.9, 0.1)], "plank": [26, (7.2, -2.9, -0.1)], "path": [9, (0.8, -2.9, 0.9)], "deadwood": [19, (-6.7, -2.9, 1.2)], "canvas": [4, (3.2, -2.9, 1.7)], "logwall": [1, (5.2, -2.9, 4.4)], "soil": [2, (5.4, -2.9, 5.3)] }, { "stone": [46, (-8.8, -2.9, -5.3)], "canvas": [7, (3.6, -2.9, 3.8)], "bone": [4, (8.1, -2.9, 4.6)], "accent": [2, (6.9, -2.9, 4.7)] }]
```
**test_place_bodies, PB2 hillfort is the clock and not the place:** its size is within the bounds; one seed took 2533 ms to grow where 2500 are allowed, with other games beside it. The same row has come from other runners at 2519 to 2993 ms.
**test_place_bodies_stand: 78 of 110, and the waterhole is not in it:** of the 77 kinds only 11 have a place in the country it plays (BS0), and the waterhole is none of them. So it says nothing about this commit's work. Most of the red rows are BS11 and BS9, the saddle, at every kind; on batch 11 (fab4e31a8) the suite is 79 of 110, with the same 22 rows of BS9 and BS11. Red here and not there: BS3 wayshrine (offer), BS4 resonance_spire and witch_hut (no people by day, 0 of 1); red there and not here: BS3 standing_stones (rest), shepherd_hut (gift). One run each, so these few may be chance.

## Red
- `test_own_ground` rc 1, 435 s, 0 SCRIPT ERROR, peak 3805 MB, 1 beside at start
    - FAIL OG y hot_spring, level on level, 324 m2: earth 6, of it heaped 6; water 0; bank on falling land 100
    - FAIL OG y fairy_ring, open on wood, 256 m2: earth 32, of it heaped 1; water 0; bank on falling land 0
    - FAIL OG y wayshrine, level on roadside, 144 m2: earth 10, of it heaped 1; water 0; bank on falling land 44
    - FAIL OG y ice_shrine, level on level, 156 m2: earth 1, of it heaped 1; water 0; bank on falling land 52
    - FAIL OG y wishing_well, level on level, 121 m2: earth 13, of it heaped 8; water 0; bank on falling land 35
    - FAIL OG y waterfall_grotto, level on cliff, 240 m2: earth 84, of it heaped 76; water 0; bank on falling land 108
    - FAIL OG y standing_stones, open on open, 441 m2: earth 8, of it heaped 8; water 0; bank on falling land 0
    - FAIL OG y giant_tree, open on wood, 484 m2: earth 3, of it heaped 0; water 0; bank on falling land 0
    - FAIL OG y natural_arch, open on cliff, 386 m2: earth 62, of it heaped 58; water 0; bank on falling land 0
    - FAIL OG y tor, open on rise, 310 m2: earth 59, of it heaped 58; water 1; bank on falling land 0
    - FAIL OG y slot_canyon, open on cliff, 446 m2: earth 247, of it heaped 225; water 4; bank on falling land 0
    - FAIL OG y chalk_figure, open on bank, 698 m2: earth 325, of it heaped 310; water 1; bank on falling land 0
    - FAIL OG sk spore_shrine, level on level, 224 m2: earth 0, of it heaped 0; water 0; bank on falling land 47
    - FAIL OG sk glass_garden, level on level, 380 m2: earth 0, of it heaped 0; water 0; bank on falling land 210
    - FAIL OG sk resonance_spire, level on level, 289 m2: earth 1, of it heaped 1; water 0; bank on falling land 151
    - FAIL OG sk skyshard_isle, level on level, 441 m2: earth 50, of it heaped 48; water 2; bank on falling land 124
    - FAIL OG sk inverted_waterfall, level on level, 256 m2: earth 15, of it heaped 8; water 0; bank on falling land 101
    - FAIL OG sk mirage_pool, level on level, 378 m2: earth 3, of it heaped 1; water 0; bank on falling land 157
    - FAIL OG sk mirage_shrine, level on level, 182 m2: earth 1, of it heaped 0; water 0; bank on falling land 111
    - FAIL OG sk sulfur_vent, level on level, 210 m2: earth 1, of it heaped 1; water 0; bank on falling land 101
    - FAIL OG w caravanserai, level on level, 900 m2: earth 312, of it heaped 84; water 2; bank on falling land 367
    - FAIL OG w floodgate, level on channel, 520 m2: earth 38, of it heaped 10; water 54; bank on falling land 0
    - FAIL OG w salt_pans, level on shore, 750 m2: earth 217, of it heaped 87; water 54; bank on falling land 0
    - FAIL OG w fishing_weir, level on shallow, 840 m2: earth 59, of it heaped 1; water 0; bank on falling land 0
    - FAIL OG w charcoal_burners_clearing, level on wood, 624 m2: earth 190, of it heaped 35; water 0; bank on falling land 365
    - FAIL OG w woodcutters_camp, level on wood, 700 m2: earth 128, of it heaped 1; water 0; bank on falling land 404
    - FAIL OG w beehive_garden, level on level, 483 m2: earth 34, of it heaped 1; water 1; bank on falling land 347
    - FAIL OG w peat_cuttings, level on mire, 572 m2: earth 235, of it heaped 100; water 12; bank on falling land 0
    - FAIL OG w obsidian_quarry, level on bank, 648 m2: earth 220, of it heaped 92; water 0; bank on falling land 352
    - FAIL OG w waterhole, level on shallow, 624 m2: earth 0, of it heaped 0; water 2; bank on falling land 0
    - FAIL OG w toll_bridge, level on bridge, 816 m2: earth 48, of it heaped 37; water 36; bank on falling land 1
    - FAIL OG w troll_bridge, level on bridge, 1056 m2: earth 71, of it heaped 49; water 50; bank on falling land 0
    - FAIL OG ct lighthouse, level on headland, 324 m2: earth 8, of it heaped 6; water 0; bank on falling land 163
    - FAIL OG ct hermit_cottage, level on level, 289 m2: earth 1, of it heaped 1; water 0; bank on falling land 133
    - FAIL OG ct witch_hut, level on wood, 256 m2: earth 3, of it heaped 2; water 0; bank on falling land 105
    - FAIL OG ct hunting_lodge, level on wood, 528 m2: earth 2, of it heaped 2; water 0; bank on falling land 249
    - FAIL OG ct nomad_camp, level on level, 840 m2: earth 10, of it heaped 1; water 0; bank on falling land 454
    - FAIL OG ct mushroom_hollow, level on wood, 361 m2: earth 2, of it heaped 2; water 0; bank on falling land 79
    - FAIL OG ct oracle_cave, level on cliff, 440 m2: earth 38, of it heaped 35; water 0; bank on falling land 205
    - FAIL OG ct leper_colony, level on level, 840 m2: earth 24, of it heaped 23; water 0; bank on falling land 628
    - base fab4e31a8: still to run
- `test_place_bodies` rc 1, 1201 s, 0 SCRIPT ERROR, peak 4194 MB, 1 beside at start
    - FAIL PB2 hillfort: grows within its bounds  [seed 1: near 80521, far 10218, walls 12997, 2533 ms]
    - base fab4e31a8: still to run
- `test_place_bodies_stand` rc 1, 981 s, 0 SCRIPT ERROR, peak 6136 MB, 1 beside at start
    - FAIL BS0 every kind asked for has a place in this country  [11 of 77]
    - FAIL BS3 wayshrine offer done at the thing, and seen  [0.7 m short, '[@interact] Take a light from the lamp' (his words: 'Leave an offering and trim the lamp (2 copper)') | The moon is nearly full. You make out the Tide-Drifter among the stars, and will know it again. | changed false]
    - FAIL BS11 wayshrine at a trot the key reins in and asks; the next one sets him down  ['[@interact] Kneel at the wayside shrine' -> '', 0.2 m/s]
    - FAIL BS9 wayshrine from the saddle he reads where he is  ['[@interact] Kneel at the wayside shrine' | refused: []]
    - FAIL BS5 wayshrine after a load it stands as it was left  [{ "mo_tale": 1, "did_stars": 1996, "did_pray": 1996, "first_pray": 1996 } 720957d4b35892f4 | {  } e141f91e50791567 | floor 9.250; its spec intact { "did": { "pray": 0, "stars": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false, "found": { "pray": true } } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autumn" 
    - FAIL BS2 waterfall_grotto on foot by day  [2.9 m short, '[@interact] Rein in at the waterfall grotto']
    - FAIL BS11 waterfall_grotto at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
    - FAIL BS9 waterfall_grotto from the saddle he reads where he is  ['']
    - FAIL BS11 standing_stones at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the standing stones', 0.0 m/s]
    - FAIL BS9 standing_stones from the saddle he reads where he is  ['']
    - FAIL BS11 resonance_spire at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the resonance spire' -> '[@interact] Dismount at the resonance spire', 0.0 m/s]
    - FAIL BS9 resonance_spire from the saddle he reads where he is  ['']
    - FAIL BS4 resonance_spire its people keep their hours  [0 of 1 by day, 0 of 0 at 23:00]
    - FAIL BS11 windmill at a trot the key reins in and asks; the next one sets him down  ['[@interact] Call at the windmill' -> '', 0.3 m/s]
    - FAIL BS9 windmill from the saddle he reads where he is  ['[@interact] Mount Bramble' | refused: []]
    - FAIL BS5 windmill after a load it stands as it was left  [{ "mo_tale": 0, "did_buy": 2000, "did_help": 2000 } 39e9645dc3f0bbea | {  } ddb63dbde276eee6 | floor 27.500; its spec occupied { "did": { "buy": 0, "help": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autumn" } relief 3759506608 | occupied { "did": {  }, "te
    - FAIL BS2 shepherd_hut on foot by day  [2.9 m short, '[@interact] Rein in at the shepherd's hut']
    - FAIL BS3 shepherd_hut fold done at the thing, and seen  [0.7 m short, '[@interact] Offer to bring the flock in' (his words: 'Help fold the flock (3 copper)') | She tells you where the wolves crossed last night and where the deer lie up. (Shepherd's eye: you know where to look: places near are on your map.) | changed false]
    - FAIL BS6 shepherd_hut he walks in by keys  [at (315.1, 10.3, 699.3), its inside at (312.5, 11.2, 699.1), tries 4]
    - FAIL BS11 shepherd_hut at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.3 m/s]
    - FAIL BS9 shepherd_hut from the saddle he reads where he is  ['']
    - FAIL BS11 hermit_cottage at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.3 m/s]
    - FAIL BS9 hermit_cottage from the saddle he reads where he is  ['']
    - FAIL BS11 witch_hut at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
    - FAIL BS9 witch_hut from the saddle he reads where he is  ['']
    - FAIL BS4 witch_hut its people keep their hours  [0 of 1 by day, 0 of 1 at 23:00]
    - FAIL BS11 gallows_hill at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at gallows hill', 0.0 m/s]
    - FAIL BS9 gallows_hill from the saddle he reads where he is  ['']
    - FAIL BS11 hillfort at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.3 m/s]
    - FAIL BS9 hillfort from the saddle he reads where he is  ['']
    - FAIL BS11 battlefield at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.3 m/s]
    - FAIL BS9 battlefield from the saddle he reads where he is  ['']
    - base fab4e31a8: RED too (rc 1): FAIL BS0 every kind asked for has a place in this country  [11 of 77] // FAIL BS11 wayshrine at a trot the key reins in and asks; the next one sets him down  ['[@interact] Kneel at the wayside shrine' -> '', 0.3 m/s] // FAIL BS9 wayshrine from the saddle he reads where he is  ['[@interact] Kneel at the wayside shrine' | refused: []] // FAIL BS5 wayshrine after a load it stands as it was left  [{ "did_stars": 1996, "did_offer": 1996, "tended_until": 2001, "did_pray": 1996, "first_pray": 1996 } bd6659338edc9de7 | {  } d685f9b3b7342547 883 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_place_greens | 7fc7f2106 | pass | 79 | 3.7 | 0 |
| test_place_signs | 7fc7f2106 | pass | 135 | 3.8 | 0 |
