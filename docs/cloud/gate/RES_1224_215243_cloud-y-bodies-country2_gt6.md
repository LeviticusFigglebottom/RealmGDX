# Result 1224_215243_cloud-y-bodies-country2_gt6 (complete, by GT6)
- branch: claude/cloud-y-bodies-country @ ecd31571; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: test_place_bodies_stand **parts 3 and 4**, test_place_bodies, test_places_apart (Y_SEEDS=1,5,11), test_place_bodies_walk, 21:53 UTC. **Free: parts 1 and 2, data_tools, test_nature, test_wild_country_places, test_wild_places_change, test_opening_g32_scene_gate.**

**Superseded by 1224_220134 (a205dee8), where GT6 runs the same five rows.** The two parts of test_place_bodies_stand were stopped after two and three minutes: CUT or rc -9 there is no verdict.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies | ecd31571 | **FAIL** rc=-9 | 436 | 2.9 | 0 |
| test_place_bodies_walk [--fixed-fps 60] | ecd31571 | pass | 357 | 2.7 | 0 |
| test_places_apart (seeds_1_5_11) | ecd31571 | pass | 173 | 2.7 | 0 |
| test_place_bodies_stand (part_3) | ecd31571 | **FAIL** rc=-9 | 217 | 3.9 | 0 |
| test_place_bodies_stand (part_4) | ecd31571 | **FAIL** rc=-9 | 145 | 3.9 | 0 |

**test_place_bodies** @ ecd31571 (rc=-9, 436 s)
```
FAIL PB13 glass_garden: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.71, on average 0.33; house alike 0.19, yard alike 0.33, 3 heights [one height]]
FAIL PB13 windmill: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.94, on average 0.58; house alike 0.65, yard alike 0.53, 3 heights [one height]]
FAIL PB13 caravanserai: twenty seeds are twenty places  [1 of 190 pairs are one plan; most alike 0.92, on average 0.57; house alike 0.51, yard alike 0.48, 3 heights [one height]]
FAIL PB13 floodgate: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.85, on average 0.52; house alike 0.33, yard alike 0.61, 4 heights [one yard]]
FAIL PB13 salt_pans: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.83, on average 0.36; house alike 0.28, yard alike 0.36, 2 heights [one height]]
FAIL PB13 fishing_weir: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.74, on average 0.37; house alike 0.28, yard alike 0.32, 3 heights [one height]]
FAIL PB2 charcoal_burners_clearing: grows within its bounds  [seed 2: near 106542, far 6754, walls 24650, 416 ms]
FAIL PB13 woodcutters_camp: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.78, on average 0.36; house alike 0.37, yard alike 0.29, 3 heights [one height]]
FAIL PB13 beehive_garden: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.79, on average 0.49; house alike 0.30, yard alike 0.52, 2 heights [one height]]
FAIL PB13 peat_cuttings: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.82, on average 0.65; house alike 0.00, yard alike 0.65, 4 heights [one yard]]
FAIL PB13 toll_bridge: twenty seeds are twenty places  [1 of 190 pairs are one plan; most alike 0.93, on average 0.50; house alike 0.25, yard alike 0.68, 8 heights [one yard]]
FAIL PB13 lighthouse: twenty seeds are twenty places  [8 of 190 pairs are one plan; most alike 0.90, on average 0.41; house alike 0.49, yard alike 0.22, 4 heights]
FAIL PB13 shepherd_hut: twenty seeds are twenty places  [46 of 190 pairs are one plan; most alike 1.00, on average 0.45; house alike 0.49, yard alike 0.42, 2 heights [one height]]
FAIL PB13 hermit_cottage: twenty seeds are twenty places  [14 of 190 pairs are one plan; most alike 0.98, on average 0.56; house alike 0.65, yard alike 0.20, 1 heights [one height]]
FAIL PB13 witch_hut: twenty seeds are twenty places  [30 of 190 pairs are one plan; most alike 0.94, on average 0.69; house alike 0.75, yard alike 0.58, 3 heights [one house] [one height]]
FAIL PB13 hunting_lodge: twenty seeds are twenty places  [91 of 190 pairs are one plan; most alike 1.00, on average 0.61; house alike 0.63, yard alike 0.55, 1 heights [one height]]
FAIL PB13 nomad_camp: twenty seeds are twenty places  [5 of 190 pairs are one plan; most alike 0.94, on average 0.52; house alike 0.30, yard alike 0.42, 2 heights [one height]]
```

**test_place_bodies_stand (part_3)** @ ecd31571 (rc=-9, 217 s)
```
FAIL BS0 every kind asked for has a place in this country  [13 of 14]
```

**test_place_bodies_stand (part_4)** @ ecd31571 (rc=-9, 145 s)
```
... last lines:
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 21 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
```
