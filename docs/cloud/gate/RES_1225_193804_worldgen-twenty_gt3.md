# Result 1225_193804_worldgen-twenty_gt3 (final, 20:01 UTC, by GT3)
- branch: claude/cloud-z-batch10 @ 267183680; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Journeys 0 to 9: 10 countries, nothing differs.** Old: 0e1889845, which began and saved them; new: 2671836802, which read them. Each side in its own tree, with its own import and its own kernel, on this box. GT6 has 10 to 19.

The whole output of compare_countries.py:
    10 countries {'bridge': 10, 'dungeon': 44, 'ground': 841, 'hamlet': 43, 'house': 1137, 'journey': 10, 'nest': 35, 'place': 379, 'river': 10, 'road': 244, 'site': 874, 'wayside': 293}
    differ: {}

SCRIPT ERROR lines: 0 in either run. The new side followed a step behind the old one (a copy of the same script that waits for each save; nothing else in it is changed). The two rows below end by GT3's own hand after journey 9, hence no exit 0: the verdict is the comparison.

    WAY 0 ["old_empire", 104729, "", 0] things 266 46625 ms
    WAY 1 ["dark_age", 110880, "deepwood", 0] things 386 46968 ms
    WAY 2 ["free_cities", 117031, "highland_moor", 0] things 550 53016 ms
    WAY 3 ["frontier_colonies", 123182, "steppe", 0] things 376 41892 ms
    WAY 4 ["shattered_provinces", 129333, "taiga", 0] things 364 47592 ms
    WAY 5 ["daggerfall_classic", 135484, "birch_hills", 0] things 442 43666 ms
    WAY 6 ["old_empire", 141635, "olive_terraces", 0] things 322 41079 ms
    WAY 7 ["dark_age", 147786, "laurel_forest", 0] things 369 55362 ms
    WAY 8 ["free_cities", 153937, "savanna", 0] things 554 56730 ms
    WAY 9 ["frontier_colonies", 160088, "cactus_scrub", 0] things 291 52184 ms
    WAY 0 ["old_empire", 104729, "", 0] things 266 25907 ms
    WAY 1 ["dark_age", 110880, "deepwood", 0] things 386 46063 ms
    WAY 2 ["free_cities", 117031, "highland_moor", 0] things 550 51832 ms
    WAY 3 ["frontier_colonies", 123182, "steppe", 0] things 376 47178 ms
    WAY 4 ["shattered_provinces", 129333, "taiga", 0] things 364 44634 ms
    WAY 5 ["daggerfall_classic", 135484, "birch_hills", 0] things 442 51987 ms
    WAY 6 ["old_empire", 141635, "olive_terraces", 0] things 322 43696 ms
    WAY 7 ["dark_age", 147786, "laurel_forest", 0] things 369 47763 ms
    WAY 8 ["free_cities", 153937, "savanna", 0] things 554 58715 ms
    WAY 9 ["frontier_colonies", 160088, "cactus_scrub", 0] things 291 48265 ms

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| new_reads | **red** | 615 | 3.5 | 2 |
| old_begins_and_saves | **red** | 616 | 3.0 | 1 |

new_reads:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

WAY 0 ["old_empire", 104729, "", 0] things 266 46625 ms
WAY 1 ["dark_age", 110880, "deepwood", 0] things 386 46968 ms
WAY 2 ["free_cities", 117031, "highland_moor", 0] things 550 53016 ms
WAY 3 ["frontier_colonies", 123182, "steppe", 0] things 376 41892 ms
WAY 4 ["shattered_provinces", 129333, "taiga", 0] things 364 47592 ms
WAY 5 ["daggerfall_classic", 135484, "birch_hills", 0] things 442 43666 ms
WAY 6 ["old_empire", 141635, "olive_terraces", 0] things 322 41079 ms
WAY 7 ["dark_age", 147786, "laurel_forest", 0] things 369 55362 ms
WAY 8 ["free_cities", 153937, "savanna", 0] things 554 56730 ms
WAY 9 ["frontier_colonies", 160088, "cactus_scrub", 0] things 291 52184 ms
```

old_begins_and_saves:
```
SAVED 5 true true  { "preset": "daggerfall_classic", "seed": 135484, "jump_in_year": 42, "player_slots": [0], "home_land": "birch_hills" }
WAY 5 ["daggerfall_classic", 135484, "birch_hills", 0] things 442 51987 ms
SAVED 6 true true  { "preset": "old_empire", "seed": 141635, "jump_in_year": 2, "player_slots": [0], "home_land": "olive_terraces" }
WAY 6 ["old_empire", 141635, "olive_terraces", 0] things 322 43696 ms
SAVED 7 true true  { "preset": "dark_age", "seed": 147786, "jump_in_year": 22, "player_slots": [0], "home_land": "laurel_forest", "config_overrides": { "settlement.density": 1.4, "world.dungeon_density": 1.5, "content.dark_places": 1.6 } }
WAY 7 ["dark_age", 147786, "laurel_forest", 0] things 369 47763 ms
SAVED 8 true true  { "preset": "free_cities", "seed": 153937, "jump_in_year": 42, "player_slots": [0], "home_land": "savanna" }
WAY 8 ["free_cities", 153937, "savanna", 0] things 554 58715 ms
SAVED 9 true true  { "preset": "frontier_colonies", "seed": 160088, "jump_in_year": 2, "player_slots": [0], "home_land": "cactus_scrub" }
WAY 9 ["frontier_colonies", 160088, "cactus_scrub", 0] things 291 48265 ms
SAVED 10 true true  { "preset": "shattered_provinces", "seed": 166239, "jump_in_year": 22, "player_slots": [0], "home_land": "" }
WAY 10 ["shattered_provinces", 166239, "", 0] things 380 56624 ms
```
