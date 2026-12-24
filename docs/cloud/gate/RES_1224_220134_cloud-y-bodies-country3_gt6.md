# Result 1224_220134_cloud-y-bodies-country3_gt6 (part, 2 to come, by GT6)
- branch: claude/cloud-y-bodies-country @ a205dee8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: test_place_bodies_stand **parts 3 and 4**, test_place_bodies, test_places_apart (Y_SEEDS=1,5,11), test_place_bodies_walk, 22:02 UTC. **Free: test_nature, test_wild_country_places, test_wild_places_change, test_opening_g32_scene_gate.**

**test_place_bodies, 637 of 644: as allowed.** Red is only PB13 (kinds too alike), 7 rows; PB2 is green everywhere, haunted_manor and charcoal_burners_clearing too:
  - hillfort: twenty seeds are twenty places  [16 of 190 pairs are one plan; most alike 0.95, on average 0.74; house alike 0.42, yard 
  - battlefield: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.65, on average 0.38; house alike 0.39, yar
  - plague_pit: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.82, on average 0.52; house alike 0.28, yard
  - mausoleum_row: twenty seeds are twenty places  [5 of 190 pairs are one plan; most alike 0.93, on average 0.57; house alike 0.61, y
  - giant_grave: twenty seeds are twenty places  [1 of 190 pairs are one plan; most alike 0.87, on average 0.66; house alike 0.09, yar
  - bog_body_site: twenty seeds are twenty places  [9 of 190 pairs are one plan; most alike 0.90, on average 0.76; house alike 0.00, y
  - cliff_dwellings: twenty seeds are twenty places  [190 of 190 pairs are one plan; most alike 0.96, on average 0.92; house alike 0.9

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies | a205dee8 | **FAIL** rc=1 | 685 | 3.0 | 0 |
| test_place_bodies_walk [--fixed-fps 60] | a205dee8 | pass | 359 | 2.7 | 0 |
| test_places_apart (seeds_1_5_11) | a205dee8 | pass | 161 | 2.7 | 0 |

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
