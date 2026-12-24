# Result 1224_210459_cloud-y-bodies-country_gt4 (final)
- branch: claude/cloud-y-bodies-country; run on 61661e52; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 5 not green; SCRIPT ERROR 0

**test_place_bodies, 607 of 644: 35 of the 37 reds are PB13 (as announced), two are PB2, "grows within its bounds", and are sizes, not timings:**
- `charcoal_burners_clearing`, seed 2: 24650 triangles of wall, the limit is 24000;
- `haunted_manor`, seeds 0 and 2: 14334 and 14128 triangles far off, the limit is 14000.

The worst of PB13: cliff_dwellings (190 of 190 pairs one plan), gibbet_cage 135, oracle_cave 115, haunted_manor 97, execution_block 94, hunting_lodge 91.

**test_place_bodies_stand part 1, 50 of 56 (868 s):**
- BS0: only 6 of the 15 kinds asked for stand in this country, four of their own and two on another place (hot_spring on the barrow's, natural_arch on the crypt's); the other nine were not looked at in this run.
- oracle_cave: he does not get in by keys (BS6: he ends at (-565.7, 66.3, -944.1), the inside lies at (-548.3, 72.0, -948.8), 6 m higher, 4 tries). So its two acts at the thing fail too: "name" 10.5 m short, "gift" 20.8 m short; the prompt stays the cave's own.
- battlefield: at `names` the key says "Walk the old battlefield" and not the choice's words, and nothing changes; `drive` has its words, but the answer is "There is nobody here to drive off."

**data_tools, 101 of 109; eight red gates, four causes. The bodies' own:**
1. theme_lint (tests, check): `game/world/pois/bodies/ct/nomad_camp.gd` 39 and 104 (`horses`), `bodies/w/troll_bridge.gd` 40 (`cart`).
2. copy_write_lint (tests, check): `game/world/pois/bodies/dg/tests/test_dg_bodies_a.gd` 270 resizes a copy that is thrown away.
3. land_lint (tests, check), the bodies' part: `bodies/poi_body.gd` 294, `bodies/poi_body_stand.gd` 60 (`meadow`), and `game/scenes/valley/n/valley_hands.gd` 695 and `game/world/wild/places/valley_places.gd` 342, which are not in GT3's list for da4f449c either. The rest of its list (sound, town_world, living_valley, valley_session) is the join's.

From the tree below, as GT3 found on da4f449c: 4. mod_lint, expected.json stale.

**test_place_bodies_stand part 2, 54 of 55 (896 s): only BS0 is red.** caravanserai, fairy_ring, gibbet_cage, kurgan, tor and waterfall_grotto are green in every row.

**What parts 1 and 2 did not look at: 18 of their 30 kinds.** Seed 5 lays only four of each fifteen, and the test lends just two places (the barrow's and the crypt's) to the others. Not seen in a country: windmill, fishing_weir, peat_cuttings, troll_bridge, skyshard_isle, sulfur_vent, witch_hut, pirate_gibbets, bog_body_site; charcoal_burners_clearing, obsidian_quarry, spore_shrine, inverted_waterfall, lighthouse, hunting_lodge, leper_colony, plague_pit, cliff_dwellings. More lent places, or more seeds, would reach them.

**test_wild_country_places, 6 of 8 (5 of 8 on pc-country-ground cd8bfaac: WC4 and WC6 are green now).**
- WC0: 2 places by a country road, 3 wanted, as before. New in its line: the plan counts **0 m of country road** (4631 m on cd8bfaac) and took **3610 ms** (142 ms there; two other suites ran beside in both). If that plan is made in one go on the main thread it is a stall a player feels.
- WC3: the waterfall grotto behind a rise (from (8, -155), 81 m) is not found from there, which is right, but not found either when he has walked up to it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_place_bodies | - | RED (exit 1) | 575 | 2.8 | 0 | - | 61661e52 |
| test_place_bodies_stand_part_1 | - | RED (exit 1) | 910 | 4.4 | 0 | 372 | 61661e52 |
| data_tools | - | RED (exit 1) | 1729 | 2.2 | 0 | - | 61661e52 |
| test_place_bodies_stand_part_2 | - | RED (exit 1) | 938 | 4.4 | 0 | 372 | 61661e52 |
| test_place_bodies_walk | --fixed-fps 60 | PASS | 336 | 2.5 | 0 | - | 61661e52 |
| test_wild_country_places | - | RED (exit 1) | 615 | 4.0 | 0 | 372 | 61661e52 |

test_place_bodies, the failing lines:
```
FAIL PB13 hot_spring: twenty seeds are twenty places  [6 of 190 pairs are one plan; most alike 0.93, on average 0.58; house alike 0.00, yard alike 0.53, 7 heights]
FAIL PB13 fairy_ring: twenty seeds are twenty places  [6 of 190 pairs are one plan; most alike 1.00, on average 0.50; house alike 0.00, yard alike 0.45, 5 heights]
FAIL PB13 wayshrine: twenty seeds are twenty places  [45 of 190 pairs are one plan; most alike 1.00, on average 0.56; house alike 0.70, yard alike 0.00, 4 heights]
FAIL PB13 ice_shrine: twenty seeds are twenty places  [21 of 190 pairs are one plan; most alike 0.95, on average 0.41; house alike 0.45, yard alike 0.24, 7 heights]
FAIL PB13 glass_garden: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.71, on average 0.33; house alike 0.19, yard alike 0.33, 3 heights [one height]]
FAIL PB13 windmill: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.94, on average 0.58; house alike 0.65, yard alike 0.53, 3 heights [one height]]
FAIL PB13 caravanserai: twenty seeds are twenty places  [1 of 190 pairs are one plan; most alike 0.92, on average 0.57; house alike 0.51, yard alike 0.48, 3 heights [one height]]
FAIL PB13 floodgate: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.85, on average 0.52; house alike 0.33, yard alike 0.61, 4 heights [one yard]]
FAIL PB13 salt_pans: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.83, on average 0.36; house alike 0.28, yard alike 0.36, 2 heights [one height]]
FAIL PB13 fishing_weir: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.74, on average 0.37; house alike 0.28, yard alike 0.32, 3 heights [one height]]
FAIL PB2 charcoal_burners_clearing: grows within its bounds  [seed 2: near 106542, far 6754, walls 24650, 448 ms]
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
FAIL PB13 mushroom_hollow: twenty seeds are twenty places  [10 of 190 pairs are one plan; most alike 0.96, on average 0.71; house alike 0.72, yard alike 0.31, 9 heights]
FAIL PB13 oracle_cave: twenty seeds are twenty places  [115 of 190 pairs are one plan; most alike 0.98, on average 0.87; house alike 0.70, yard alike 0.60, 4 heights [one yard]]
FAIL PB13 leper_colony: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.88, on average 0.54; house alike 0.53, yard alike 0.50, 3 heights [one height]]
FAIL PB13 plague_village: twenty seeds are twenty places  [1 of 190 pairs are one plan; most alike 0.87, on average 0.54; house alike 0.50, yard alike 0.38, 1 heights [one height]]
FAIL PB2 haunted_manor: grows within its bounds  [seed 0: near 123532, far 14334, walls 9206, 720 ms, seed 2: near 118442, far 14128, walls 9854, 705 ms]
FAIL PB13 haunted_manor: twenty seeds are twenty places  [97 of 190 pairs are one plan; most alike 0.99, on average 0.67; house alike 0.67, yard alike 0.63, 2 heights [one yard] [one height]]
FAIL PB13 gallows_hill: twenty seeds are twenty places  [58 of 190 pairs are one plan; most alike 1.00, on average 0.48; house alike 0.68, yard alike 0.46, 3 heights [one height]]
FAIL PB13 gibbet_cage: twenty seeds are twenty places  [135 of 190 pairs are one plan; most alike 1.00, on average 0.91; house alike 0.00, yard alike 0.88, 2 heights [one yard]]
FAIL PB13 execution_block: twenty seeds are twenty places  [94 of 190 pairs are one plan; most alike 1.00, on average 0.86; house alike 0.76, yard alike 0.83, 2 heights [one house] [one yard] [one height]]
FAIL PB13 hillfort: twenty seeds are twenty places  [16 of 190 pairs are one plan; most alike 0.95, on average 0.74; house alike 0.42, yard alike 0.72, 1 heights [one yard] [one height]]
FAIL PB13 battlefield: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.65, on average 0.38; house alike 0.39, yard alike 0.38, 3 heights [one height]]
FAIL PB13 plague_pit: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.82, on average 0.52; house alike 0.28, yard alike 0.54, 1 heights [one height]]
FAIL PB13 mausoleum_row: twenty seeds are twenty places  [5 of 190 pairs are one plan; most alike 0.93, on average 0.57; house alike 0.61, yard alike 0.15, 3 heights [one height]]
FAIL PB13 giant_grave: twenty seeds are twenty places  [1 of 190 pairs are one plan; most alike 0.87, on average 0.66; house alike 0.09, yard alike 0.62, 5 heights [one yard]]
FAIL PB13 bog_body_site: twenty seeds are twenty places  [9 of 190 pairs are one plan; most alike 0.90, on average 0.76; house alike 0.00, yard alike 0.78, 5 heights [one yard]]
FAIL PB13 cliff_dwellings: twenty seeds are twenty places  [190 of 190 pairs are one plan; most alike 0.96, on average 0.92; house alike 0.96, yard alike 0.16, 3 heights [one house] [one height]]
test_place_bodies: 607/644 passed
```

test_place_bodies_stand_part_1, the failing lines:
```
FAIL BS0 every kind asked for has a place in this country  [6 of 15]
FAIL BS3 oracle_cave name done at the thing, and seen  [10.5 m short, '[@interact] Ask a question at the oracle's cave' (his words: 'Scratch your name beside the others') | You sit until your breath is slow. Your hurts ache less. / after dark: You sit until your breath is slow. Your hurts ache less. | changed false]
FAIL BS3 oracle_cave gift done at the thing, and seen  [20.8 m short, '[@interact] Ask a question at the oracle's cave' (his words: 'Share food or leave a gift (3 copper)') | You sit until your breath is slow. Your hurts ache less. | changed false]
FAIL BS6 oracle_cave he walks in by keys  [at (-565.7, 66.3, -944.1), its inside at (-548.3, 72.0, -948.8), tries 4]
FAIL BS3 battlefield names done at the thing, and seen  [0.7 m short, '[@interact] Walk the old battlefield' (his words: 'Read the names and the signs') | You light the candle at the foot of the gallows, out of the wind. One by one the crows go. (Quiet dead: trouble on the road is less likely to find you.) / after dark: You light the candle at the foot of the gallows, out of the wind. One by one the crows go. (Quiet dead: trouble on the road is less likely to find you.) | changed false]
FAIL BS3 battlefield drive done at the thing, and seen  [0.7 m short, '[@interact] Drive the looters off' (his words: 'Drive the looters off') | There is nobody here to drive off. | changed false]
test_place_bodies_stand: 50/56 passed
```

data_tools, the failing lines:
```
== summary (101/109 passed, 1726 s, reports in xdg/1224_210459_cloud-y-bodies-country_gt4__data_tools/out)
FAILED: theme_lint tests
FAILED: theme_lint check (no new hardcoded theme nouns/palettes)
FAILED: land_lint tests
FAILED: land_lint check (one voice for the land)
FAILED: copy_write_lint tests
FAILED: copy_write_lint check (no write lost in a cast)
FAILED: mod_lint tests
FAILED: mod_lint parity fixture --check
```

test_place_bodies_stand_part_2, the failing lines:
```
FAIL BS0 every kind asked for has a place in this country  [6 of 15]
test_place_bodies_stand: 54/55 passed
```

test_wild_country_places, the failing lines:
```
FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [37 country places { "site": 1, "road": 2, "hamlet": 2, "page": 14, "scenic": 18 } over 0 m of country road (one per 0 m of road; all places: one per 0.10 km2), planned in 3609.9 ms; valley places 13]
FAIL WC3 a country place behind a rise is not found from there; walked up to, it is (planted fault: ground ignored finds it)  [wp:waterfall_grotto from (8,-155) 81 m faced: { "seen": false, "why": "hidden" }, not found there; walked up: found false; ground ignored: { "seen": true, "why": "clear" }]
test_wild_country_places: 6/8 passed, 0 skipped
```
