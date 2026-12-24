# Result 1224_220134_cloud-y-bodies-country3_gt6 (complete, by GT6)
- branch: claude/cloud-y-bodies-country @ a205dee8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: test_place_bodies_stand **parts 3 and 4**, test_place_bodies, test_places_apart (Y_SEEDS=1,5,11), test_place_bodies_walk, 22:02 UTC. **Free: test_nature, test_wild_country_places, test_wild_places_change, test_opening_g32_scene_gate.**

**test_place_bodies, 637 of 644: as allowed.** Red is only PB13 (kinds too alike), 7 rows; PB2 is green everywhere, haunted_manor and charcoal_burners_clearing too:
  - hillfort: twenty seeds are twenty places  [16 of 190 pairs are one plan; most alike 0.95, on average 0.74; house alike 0.42, yard 
  - battlefield: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.65, on average 0.38; house alike 0.39, yar
  - plague_pit: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.82, on average 0.52; house alike 0.28, yard
  - mausoleum_row: twenty seeds are twenty places  [5 of 190 pairs are one plan; most alike 0.93, on average 0.57; house alike 0.61, y
  - giant_grave: twenty seeds are twenty places  [1 of 190 pairs are one plan; most alike 0.87, on average 0.66; house alike 0.09, yar
  - bog_body_site: twenty seeds are twenty places  [9 of 190 pairs are one plan; most alike 0.90, on average 0.76; house alike 0.00, y
  - cliff_dwellings: twenty seeds are twenty places  [190 of 190 pairs are one plan; most alike 0.96, on average 0.92; house alike 0.9

**test_place_bodies_stand part 3, 114 of 119;** no SCRIPT ERROR, never through the floor:
- `mausoleum_row` has no place in this country, not even a borrowed one (BS0, 13 of 14), so it is **not tried**;
- `shepherd_hut` (BS2, BS3 twice): on foot by day he stops 29.1 m short, and 33 and 37 m short of its two acts. It wears the place of the mushroom_hollow at (819.6, 541.1), 67 m up. All that starts beside it is green (inside, the saddle, the load), but **the same spot is reached on foot in part 4, where it wears its own mushroom_hollow**, so look at the hut's own body and fold, or at the side he is set down on;
- `hillfort` BS4: 0 of 2 of its people by day and 0 of 1 at 23:00; everything else there is green. Its body is the ruined one here (`spec ruined`), so ask whether a ruin should have people at all.
The other eleven kinds are green.

**test_place_bodies_stand part 4, 114 of 119;** no SCRIPT ERROR, never through the floor:
- `giant_grave` has no place in this country (BS0, 13 of 14): **not tried**;
- `ruined_tower` BS3, three rows, one cause: at the thing for the view the key offers "Search the ruin", so he searches where he meant to climb; after that the search is "Picked clean", and at "Read what is left" he stands 4.9 m off with the climb on the key. The things of its three acts stand too near each other;
- `mushroom_hollow` BS3: `caps` is asked for twice; the first time it is done and seen, the second it says "You have done that here today". Two of its things carry the same act: the test's matter, or the body's.
The other eleven kinds are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies | a205dee8 | **FAIL** rc=1 | 685 | 3.0 | 0 |
| test_place_bodies_walk [--fixed-fps 60] | a205dee8 | pass | 359 | 2.7 | 0 |
| test_places_apart (seeds_1_5_11) | a205dee8 | pass | 161 | 2.7 | 0 |
| test_place_bodies_stand (part_3) | a205dee8 | **FAIL** rc=1 | 1627 | 4.6 | 0 |
| test_place_bodies_stand (part_4) | a205dee8 | **FAIL** rc=1 | 1657 | 4.5 | 0 |

**test_place_bodies** @ a205dee8 (rc=1, 685 s)
```
FAIL PB13 hillfort: twenty seeds are twenty places  [16 of 190 pairs are one plan; most alike 0.95, on average 0.74; house alike 0.42, yard alike 0.72, 1 heights [one yard] [one height]]
FAIL PB13 battlefield: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.65, on average 0.38; house alike 0.39, yard alike 0.38, 3 heights [one height]]
FAIL PB13 plague_pit: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.82, on average 0.52; house alike 0.28, yard alike 0.54, 1 heights [one height]]
FAIL PB13 mausoleum_row: twenty seeds are twenty places  [5 of 190 pairs are one plan; most alike 0.93, on average 0.57; house alike 0.61, yard alike 0.15, 3 heights [one height]]
FAIL PB13 giant_grave: twenty seeds are twenty places  [1 of 190 pairs are one plan; most alike 0.87, on average 0.66; house alike 0.09, yard alike 0.62, 5 heights [one yard]]
FAIL PB13 bog_body_site: twenty seeds are twenty places  [9 of 190 pairs are one plan; most alike 0.90, on average 0.76; house alike 0.00, yard alike 0.78, 5 heights [one yard]]
FAIL PB13 cliff_dwellings: twenty seeds are twenty places  [190 of 190 pairs are one plan; most alike 0.96, on average 0.92; house alike 0.96, yard alike 0.16, 3 heights [one house] [one height]]
```

**test_place_bodies_stand (part_3)** @ a205dee8 (rc=1, 1627 s)
```
FAIL BS0 every kind asked for has a place in this country  [13 of 14]
FAIL BS2 shepherd_hut on foot by day  [29.1 m short, '']
FAIL BS3 shepherd_hut gift done at the thing, and seen  [33.0 m short, '' (his words: 'Share food or leave a gift (3 copper)') | You pay and stow the skin of clean water. / after dark: You pay and stow the skin of clean water. | changed false]
FAIL BS3 shepherd_hut fold done at the thing, and seen  [37.0 m short, '' (his words: 'Help fold the flock (3 copper)') | You pay and stow the skin of clean water. | changed false]
FAIL BS4 hillfort its people keep their hours  [0 of 2 by day, 0 of 1 at 23:00]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 78, "dropped": 77, "make_ms_max": 3620.325, "set_ms_max": 214.354, "faces": 34428 }]
```

**test_place_bodies_stand (part_4)** @ a205dee8 (rc=1, 1657 s)
```
FAIL BS0 every kind asked for has a place in this country  [13 of 14]
FAIL BS3 mushroom_hollow caps done at the thing, and seen  [0.7 m short, '[@interact] Gather caps for the baskets' (his words: 'Gather caps for the baskets') | You have done that here today. Come back tomorrow. | changed false]
FAIL BS3 ruined_tower view done at the thing, and seen  [0.7 m short, '[@interact] Search the ruin' (his words: 'Climb up for the view') | Behind the third stair, where a guard would hide it from his sergeant, you find a rusted blade. / after dark: Picked clean. Someone was here before you, or you were. | changed true]
FAIL BS3 ruined_tower search done at the thing, and seen  [0.5 m short, '[@interact] Search the ruin' (his words: 'Search the ruin') | Picked clean. Someone was here before you, or you were. | changed false]
FAIL BS3 ruined_tower read done at the thing, and seen  [4.9 m short, '[@interact] Climb the ruined tower' (his words: 'Read what is left') | Picked clean. Someone was here before you, or you were. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 82, "dropped": 79, "make_ms_max": 3714.781, "set_ms_max": 208.782, "faces": 35388 }]
```
