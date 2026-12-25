# Result 1225_201200_worldgen-twenty-again (complete, by GT6)
- branch: claude/cloud-z-batch10 @ 9a202aef; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**THE WORD, 20:29 UTC: 20 COUNTRIES OF NUMBER 2, NOTHING DIFFERS.** Begun and saved on OLD 9a202aef1b, read by OLD and by NEW 2671836802: 9,388 things laid side by side. No SCRIPT ERROR in either run.
```
journeys on both sides: 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19
20 countries {'bridge': 15, 'dungeon': 324, 'ground': 1707, 'hamlet': 87, 'house': 2558, 'journey': 20, 'nest': 68, 'place': 750, 'river': 20, 'road': 851, 'site': 2081, 'wayside': 907}
differ: {}
```
compare_countries.py ended with 0, for each strand of five and for all twenty together.

**The proof of the number: every row "journey" of old.json (and of new.json) ends in 2.** The script got it by itself (`RegionSwitch.for_new()`), no line was changed for it:
```
0 ["old_empire", 104729, "", 2]
1 ["dark_age", 110880, "deepwood", 2]
2 ["free_cities", 117031, "highland_moor", 2]
3 ["frontier_colonies", 123182, "steppe", 2]
4 ["shattered_provinces", 129333, "taiga", 2]
5 ["daggerfall_classic", 135484, "birch_hills", 2]
6 ["old_empire", 141635, "olive_terraces", 2]
7 ["dark_age", 147786, "laurel_forest", 2]
8 ["free_cities", 153937, "savanna", 2]
9 ["frontier_colonies", 160088, "cactus_scrub", 2]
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

**Taken by GT6, 20:14 UTC, before all else, by the lead's word in the INBOX ("twenty once more"): begun and saved on OLD = 9a202aef1b (the owner's build of this afternoon), read by OLD and by NEW = 2671836802.** Four strands of five, as before; of your country_by_setting.gd only the loop's bounds come from outside, no other line is changed. The proof of the number stands below: each row "journey" has to end in 2.

(In the first twenty, 1225_193804, every row ends in 0: that comparison holds for countries of number 0 only.)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| again_0_4 | 9a202aef | pass | 567 | 3.5 | 0 |
| again_5_9 | 9a202aef | pass | 621 | 3.5 | 0 |
| again_10_14 | 9a202aef | pass | 722 | 3.5 | 0 |
| again_15_19 | 9a202aef | pass | 776 | 3.5 | 0 |

again_0_4 @ 9a202aef, lines asked for:
```
== OLD 9a202aef, journeys 0 to 4
WAY 0 ["old_empire", 104729, "", 2] things 321 54196 ms
WAY 1 ["dark_age", 110880, "deepwood", 2] things 467 60815 ms
WAY 2 ["free_cities", 117031, "highland_moor", 2] things 633 47243 ms
WAY 3 ["frontier_colonies", 123182, "steppe", 2] things 452 40499 ms
WAY 4 ["shattered_provinces", 129333, "taiga", 2] things 417 30687 ms
rc 0
== NEW 26718368
WAY 0 ["old_empire", 104729, "", 2] things 321 50357 ms
WAY 1 ["dark_age", 110880, "deepwood", 2] things 467 47642 ms
WAY 2 ["free_cities", 117031, "highland_moor", 2] things 633 43603 ms
WAY 3 ["frontier_colonies", 123182, "steppe", 2] things 452 33450 ms
WAY 4 ["shattered_provinces", 129333, "taiga", 2] things 417 45549 ms
rc 0
== compare
5 countries {'bridge': 6, 'dungeon': 76, 'ground': 412, 'hamlet': 21, 'house': 634, 'journey': 5, 'nest': 16, 'place': 175, 'river': 5, 'road': 205, 'site': 521, 'wayside': 214}
differ: {}
compare rc 0
```

again_5_9 @ 9a202aef, lines asked for:
```
== OLD 9a202aef, journeys 5 to 9
WAY 5 ["daggerfall_classic", 135484, "birch_hills", 2] things 523 69999 ms
WAY 6 ["old_empire", 141635, "olive_terraces", 2] things 380 43696 ms
WAY 7 ["dark_age", 147786, "laurel_forest", 2] things 462 44044 ms
WAY 8 ["free_cities", 153937, "savanna", 2] things 590 38248 ms
WAY 9 ["frontier_colonies", 160088, "cactus_scrub", 2] things 360 31983 ms
rc 0
== NEW 26718368
WAY 5 ["daggerfall_classic", 135484, "birch_hills", 2] things 523 46389 ms
WAY 6 ["old_empire", 141635, "olive_terraces", 2] things 380 51305 ms
WAY 7 ["dark_age", 147786, "laurel_forest", 2] things 462 48496 ms
WAY 8 ["free_cities", 153937, "savanna", 2] things 590 35248 ms
WAY 9 ["frontier_colonies", 160088, "cactus_scrub", 2] things 360 44358 ms
rc 0
== compare
5 countries {'bridge': 4, 'dungeon': 82, 'ground': 429, 'hamlet': 22, 'house': 606, 'journey': 5, 'nest': 19, 'place': 198, 'river': 5, 'road': 213, 'site': 498, 'wayside': 234}
differ: {}
compare rc 0
```

again_10_14 @ 9a202aef, lines asked for:
```
== OLD 9a202aef, journeys 10 to 14
WAY 10 ["shattered_provinces", 166239, "", 2] things 449 58946 ms
WAY 11 ["daggerfall_classic", 172390, "deepwood", 2] things 558 47997 ms
WAY 12 ["old_empire", 178541, "highland_moor", 2] things 484 44231 ms
WAY 13 ["dark_age", 184692, "steppe", 2] things 505 87937 ms
WAY 14 ["free_cities", 190843, "taiga", 2] things 450 44318 ms
rc 0
== NEW 26718368
WAY 10 ["shattered_provinces", 166239, "", 2] things 449 52050 ms
WAY 11 ["daggerfall_classic", 172390, "deepwood", 2] things 558 47168 ms
WAY 12 ["old_empire", 178541, "highland_moor", 2] things 484 36114 ms
WAY 13 ["dark_age", 184692, "steppe", 2] things 505 42064 ms
WAY 14 ["free_cities", 190843, "taiga", 2] things 450 42923 ms
rc 0
== compare
5 countries {'dungeon': 72, 'ground': 429, 'hamlet': 21, 'house': 734, 'journey': 5, 'nest': 15, 'place': 187, 'river': 5, 'road': 206, 'site': 535, 'wayside': 235, 'bridge': 2}
differ: {}
compare rc 0
```

again_15_19 @ 9a202aef, lines asked for:
```
== OLD 9a202aef, journeys 15 to 19
WAY 15 ["frontier_colonies", 196994, "birch_hills", 2] things 433 68178 ms
WAY 16 ["shattered_provinces", 203145, "olive_terraces", 2] things 387 200210 ms
WAY 17 ["daggerfall_classic", 209296, "laurel_forest", 2] things 653 41583 ms
WAY 18 ["old_empire", 215447, "savanna", 2] things 336 42582 ms
WAY 19 ["dark_age", 221598, "cactus_scrub", 2] things 528 45590 ms
rc 0
== NEW 26718368
WAY 15 ["frontier_colonies", 196994, "birch_hills", 2] things 433 45125 ms
WAY 16 ["shattered_provinces", 203145, "olive_terraces", 2] things 387 34464 ms
WAY 17 ["daggerfall_classic", 209296, "laurel_forest", 2] things 653 45134 ms
WAY 18 ["old_empire", 215447, "savanna", 2] things 336 39401 ms
WAY 19 ["dark_age", 221598, "cactus_scrub", 2] things 528 52757 ms
rc 0
== compare
5 countries {'bridge': 3, 'dungeon': 94, 'ground': 437, 'hamlet': 23, 'house': 584, 'journey': 5, 'nest': 18, 'place': 190, 'river': 5, 'road': 227, 'site': 527, 'wayside': 224}
differ: {}
compare rc 0
```
