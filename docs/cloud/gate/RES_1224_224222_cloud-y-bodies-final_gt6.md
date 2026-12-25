# Result 1224_224222_cloud-y-bodies-final_gt6 (complete, by GT6)
- branch: claude/cloud-y-bodies-country @ e9cb4dfe; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_place_bodies, test_place_bodies_walk, test_places_apart, test_place_bodies_stand parts 3 and 4, 22:44 UTC. **What is not named here is free.**

**test_place_bodies, 637 of 644: as allowed,** red only in PB13 of DG's seven kinds (hillfort, battlefield, plague_pit, mausoleum_row, giant_grave, bog_body_site, cliff_dwellings). test_place_bodies_walk and test_places_apart are green.

**test_place_bodies_stand part 3, 115 of 119;** no SCRIPT ERROR, never through the floor. `hillfort` BS4 is mended. Left:
- `mausoleum_row` finds no place in this country (BS0): **not tried**;
- `shepherd_hut` BS2 and BS3 twice, as on a205dee8: set down at (854, 554), he walks to (842, 556), (843, 546) and (841, 568) and gets no nearer than 25 m to the hut at (820, 541). All that starts beside the hut is green. So something in the land at x about 842 stops him on that side (the hut has a borrowed place in the Mushroom Halls; its own hollow there was reached in part 4). It says little against the hut; the way there wants one look.
("You pay and stow the skin of clean water" in these rows is the last word of the place before, not the hut's.)

**Part 4 runs on the newer tip 41141e88**.
On e9cb4dfe part 4 had run to its ninth kind when it was killed for memory (a fourth game started beside it, GT6's own mistake): 76 rows green up to `hermit_cottage`, red only BS0 (`giant_grave` finds no place). That is no verdict; the whole part follows on 41141e88.

test_place_bodies_stand part 4 is not run any more: 41141e88 is overtaken by batch 9, whose stand is asked in REQ_1225_060804_z-b9-stand.md.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies | e9cb4dfe | **FAIL** rc=1 | 652 | 3.1 | 0 |
| test_place_bodies_walk [--fixed-fps 60] | e9cb4dfe | pass | 351 | 2.7 | 0 |
| test_places_apart (seeds_1_5_11) | e9cb4dfe | pass | 157 | 2.7 | 0 |
| test_place_bodies_stand (part_3) | e9cb4dfe | **FAIL** rc=1 | 1707 | 4.7 | 0 |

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

**test_place_bodies_stand (part_3)** @ e9cb4dfe (rc=1, 1707 s)
```
FAIL BS0 every kind asked for has a place in this country  [13 of 14]
FAIL BS2 shepherd_hut on foot by day  [29.1 m short, '']
FAIL BS3 shepherd_hut gift done at the thing, and seen  [33.0 m short, '' (his words: 'Share food or leave a gift (3 copper)') | You pay and stow the skin of clean water. / after dark: You pay and stow the skin of clean water. | changed false]
FAIL BS3 shepherd_hut fold done at the thing, and seen  [37.0 m short, '' (his words: 'Help fold the flock (3 copper)') | You pay and stow the skin of clean water. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 79, "dropped": 78, "make_ms_max": 4265.288, "set_ms_max": 175.495, "faces": 37498 }]
```
