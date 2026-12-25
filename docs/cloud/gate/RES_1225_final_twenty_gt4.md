# Result 1225_final_twenty_gt4 (final, 21:32 UTC): JOURNEYS 11 TO 20, NOTHING DIFFERS
- Ten journeys (numbers 10 to 19 of country_by_setting.gd), begun and saved on OLD = 9a202aef1b (the build the owner played), read by OLD and by NEW = claude/cloud-z-final 86ae59887d17f9c17901e4ab49d78837c8509591; each its own tree, import and kernel, on one box (GT4). 4783 things laid side by side. SCRIPT ERROR lines: 0 in all four runs; each ended with WAYS: done, exit 0.
- With GT6's 0 to 9 (RES_1225_final_twenty_gt6) the twenty are whole.
- Of country_by_setting.gd only the loop's bounds came from outside; two strands of five.

The whole output of compare_countries.py for the ten (exit code 0):
```
10 countries {'dungeon': 166, 'ground': 866, 'hamlet': 44, 'house': 1318, 'journey': 10, 'nest': 33, 'place': 377, 'river': 10, 'road': 433, 'site': 1062, 'wayside': 459, 'bridge': 5}
differ: {}
```

The proof of the number: every row "journey", the same in old.json and new.json, ends in 2:
```
10 ["shattered_provinces", 166239, "", 2]
11 ["daggerfall_classic", 172390, "deepwood", 2]
12 ["old_empire", 178541, "highland_moor", 2]
13 ["dark_age", 184692, "steppe", 2]
14 ["free_cities", 190843, "taiga", 2]
15 ["frontier_colonies", 196994, "birch_hills", 2]
16 ["shattered_provinces", 203145, "olive_terraces", 2]
17 ["daggerfall_classic", 209296, "laurel_forest", 2]
18 ["old_empire", 215447, "savanna", 2]
19 ["dark_age", 221598, "cactus_scrub", 2]
```
