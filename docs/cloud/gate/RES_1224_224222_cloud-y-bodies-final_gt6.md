# Result 1224_224222_cloud-y-bodies-final_gt6 (part, 2 to come, by GT6)
- branch: claude/cloud-y-bodies-country @ e9cb4dfe; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_place_bodies, test_place_bodies_walk, test_places_apart, test_place_bodies_stand parts 3 and 4, 22:44 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies | e9cb4dfe | **FAIL** rc=1 | 652 | 3.1 | 0 |
| test_place_bodies_walk [--fixed-fps 60] | e9cb4dfe | pass | 351 | 2.7 | 0 |
| test_places_apart (seeds_1_5_11) | e9cb4dfe | pass | 157 | 2.7 | 0 |

**test_place_bodies** @ e9cb4dfe (rc=1, 652 s)
```
FAIL PB13 hillfort: twenty seeds are twenty places  [16 of 190 pairs are one plan; most alike 0.95, on average 0.74; house alike 0.42, yard alike 0.72, 1 heights [one yard] [one height]]
FAIL PB13 battlefield: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.65, on average 0.38; house alike 0.39, yard alike 0.38, 3 heights [one height]]
FAIL PB13 plague_pit: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.82, on average 0.52; house alike 0.28, yard alike 0.54, 1 heights [one height]]
FAIL PB13 mausoleum_row: twenty seeds are twenty places  [5 of 190 pairs are one plan; most alike 0.93, on average 0.57; house alike 0.61, yard alike 0.15, 3 heights [one height]]
FAIL PB13 giant_grave: twenty seeds are twenty places  [1 of 190 pairs are one plan; most alike 0.87, on average 0.66; house alike 0.09, yard alike 0.62, 5 heights [one yard]]
FAIL PB13 bog_body_site: twenty seeds are twenty places  [9 of 190 pairs are one plan; most alike 0.90, on average 0.76; house alike 0.00, yard alike 0.78, 5 heights [one yard]]
FAIL PB13 cliff_dwellings: twenty seeds are twenty places  [190 of 190 pairs are one plan; most alike 0.96, on average 0.92; house alike 0.96, yard alike 0.16, 3 heights [one house] [one height]]
```
