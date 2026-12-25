# Result 1225_193804_worldgen-twenty (complete, by GT6)
- branch: claude/cloud-z-batch10 @ 0e188984; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**(These twenty were begun on 0e188984 and are all country number 0; for number 2, as the owner's build of this afternoon begins them, see RES_1225_201200_worldgen-twenty-again: nothing differs there either.)**

**THE WORD, 20:09 UTC: 20 COUNTRIES, NOTHING DIFFERS.** OLD 0e188984 against NEW 26718368, 8,031 things laid side by side. No SCRIPT ERROR in either run; all twenty journeys begun and saved by OLD ("true true"), each read by both.
```
journeys on both sides: 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19
20 countries {'bridge': 15, 'dungeon': 90, 'ground': 1707, 'hamlet': 87, 'house': 2407, 'journey': 20, 'nest': 73, 'place': 765, 'river': 20, 'road': 482, 'site': 1778, 'wayside': 587}
differ: {}
```
compare_countries.py ended with 0, for each strand of five and for all twenty together.

**Taken by GT6, the whole of it (19:50 UTC; GT4 gave it back at 19:47 and has worldgen-sixty).** OLD is a tree of 0e188984, NEW one of 26718368, each with its own import and kernel, both on this box. To be quicker the twenty journeys run in four strands of five (0 to 4, 5 to 9, 10 to 14, 15 to 19): your country_by_setting.gd with its loop's bounds from outside, nothing else changed in it. compare_countries.py speaks for each five as it ends, and once for all twenty at the end.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| ways_10_14 | 0e188984 | pass | 619 | 3.5 | 0 |
| ways_15_19 | 0e188984 | pass | 647 | 3.5 | 0 |
| ways_0_4 | 0e188984 | pass | 660 | 3.5 | 0 |
| ways_5_9 | 0e188984 | pass | 611 | 3.5 | 0 |

ways_10_14 @ 0e188984, lines asked for:
```
== OLD 0e188984, journeys 10 to 14
SAVED 10 true true  { "preset": "shattered_provinces", "seed": 166239, "jump_in_year": 22, "player_slots": [0], "home_land": "" }
SAVED 11 true true  { "preset": "daggerfall_classic", "seed": 172390, "jump_in_year": 42, "player_slots": [0], "home_land": "deepwood", "config_overrides": { "settlement.density": 1.4, "world.dungeon_density": 1.5, "content.dark_places": 1.6 } }
SAVED 12 true true  { "preset": "old_empire", "seed": 178541, "jump_in_year": 2, "player_slots": [0], "home_land": "highland_moor" }
SAVED 13 true true  { "preset": "dark_age", "seed": 184692, "jump_in_year": 22, "player_slots": [0], "home_land": "steppe" }
SAVED 14 true true  { "preset": "free_cities", "seed": 190843, "jump_in_year": 42, "player_slots": [0], "home_land": "taiga" }
rc 0
== NEW 26718368
rc 0
== compare
5 countries {'dungeon': 18, 'ground': 429, 'hamlet': 21, 'house': 711, 'journey': 5, 'nest': 19, 'place': 191, 'river': 5, 'road': 111, 'site': 459, 'wayside': 149, 'bridge': 2}
differ: {}
compare rc 0
```

ways_15_19 @ 0e188984, lines asked for:
```
== OLD 0e188984, journeys 15 to 19
SAVED 15 true true  { "preset": "frontier_colonies", "seed": 196994, "jump_in_year": 2, "player_slots": [0], "home_land": "birch_hills", "config_overrides": { "settlement.density": 1.4, "world.dungeon_density": 1.5, "content.dark_places": 1.6 } }
SAVED 16 true true  { "preset": "shattered_provinces", "seed": 203145, "jump_in_year": 22, "player_slots": [0], "home_land": "olive_terraces" }
SAVED 17 true true  { "preset": "daggerfall_classic", "seed": 209296, "jump_in_year": 42, "player_slots": [0], "home_land": "laurel_forest" }
SAVED 18 true true  { "preset": "old_empire", "seed": 215447, "jump_in_year": 2, "player_slots": [0], "home_land": "savanna" }
SAVED 19 true true  { "preset": "dark_age", "seed": 221598, "jump_in_year": 22, "player_slots": [0], "home_land": "cactus_scrub", "config_overrides": { "settlement.density": 1.4, "world.dungeon_density": 1.5, "content.dark_places": 1.6 } }
rc 0
== NEW 26718368
rc 0
== compare
5 countries {'bridge': 3, 'dungeon': 28, 'ground': 437, 'hamlet': 23, 'house': 559, 'journey': 5, 'nest': 19, 'place': 195, 'river': 5, 'road': 127, 'site': 445, 'wayside': 145}
differ: {}
compare rc 0
```

ways_0_4 @ 0e188984, lines asked for:
```
== OLD 0e188984, journeys 0 to 4
SAVED 0 true true  { "preset": "old_empire", "seed": 104729, "jump_in_year": 2, "player_slots": [0], "home_land": "" }
SAVED 1 true true  { "preset": "dark_age", "seed": 110880, "jump_in_year": 22, "player_slots": [0], "home_land": "deepwood" }
SAVED 2 true true  { "preset": "free_cities", "seed": 117031, "jump_in_year": 42, "player_slots": [0], "home_land": "highland_moor" }
SAVED 3 true true  { "preset": "frontier_colonies", "seed": 123182, "jump_in_year": 2, "player_slots": [0], "home_land": "steppe", "config_overrides": { "settlement.density": 1.4, "world.dungeon_density": 1.5, "content.dark_places": 1.6 } }
SAVED 4 true true  { "preset": "shattered_provinces", "seed": 129333, "jump_in_year": 22, "player_slots": [0], "home_land": "taiga" }
rc 0
== NEW 26718368
rc 0
== compare
5 countries {'bridge': 6, 'dungeon': 20, 'ground': 412, 'hamlet': 21, 'house': 576, 'journey': 5, 'nest': 15, 'place': 179, 'river': 5, 'road': 118, 'site': 443, 'wayside': 142}
differ: {}
compare rc 0
```

ways_5_9 @ 0e188984, lines asked for:
```
== OLD 0e188984, journeys 5 to 9
SAVED 5 true true  { "preset": "daggerfall_classic", "seed": 135484, "jump_in_year": 42, "player_slots": [0], "home_land": "birch_hills" }
SAVED 6 true true  { "preset": "old_empire", "seed": 141635, "jump_in_year": 2, "player_slots": [0], "home_land": "olive_terraces" }
SAVED 7 true true  { "preset": "dark_age", "seed": 147786, "jump_in_year": 22, "player_slots": [0], "home_land": "laurel_forest", "config_overrides": { "settlement.density": 1.4, "world.dungeon_density": 1.5, "content.dark_places": 1.6 } }
SAVED 8 true true  { "preset": "free_cities", "seed": 153937, "jump_in_year": 42, "player_slots": [0], "home_land": "savanna" }
SAVED 9 true true  { "preset": "frontier_colonies", "seed": 160088, "jump_in_year": 2, "player_slots": [0], "home_land": "cactus_scrub" }
rc 0
== NEW 26718368
rc 0
== compare
5 countries {'bridge': 4, 'dungeon': 24, 'ground': 429, 'hamlet': 22, 'house': 561, 'journey': 5, 'nest': 20, 'place': 200, 'river': 5, 'road': 126, 'site': 431, 'wayside': 151}
differ: {}
compare rc 0
```
