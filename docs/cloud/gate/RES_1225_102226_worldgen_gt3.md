# Result 1225_102226_worldgen_gt3 (final, 13:28 UTC, by GT3)
- branch: claude/prod-worldgen-places @ 20e5aa621; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_wild_country_nests does not get past its first row: the test asks for a number that is no longer kept.** `SCRIPT ERROR: Invalid access to property or key 'ms' ... test_wild_country_nests.gd:217` (`pl.wcn.stats["ms"]`): no WN row was judged, and the run would stand till the clock; GT3 stopped it. A copy with `stats.get("ms", -1.0)` is GREEN, 8 of 8 (row `with_the_line_mended`; its one "SCRIPT ERROR" is only the wording of WN6). So the dens are right, the test wants that line mended.

**test_places_apart, 3 of 4:** `FAIL PA2 none stands in a road or in water  [["seed 11 wc:fishing_weir:-58_-966: 1 of 5 in a road or water"]]`.

Green: every_script_loads, country_settings, dungeon_roster, place_ground, place_room. test_country_kept was not taken here.

**test_place_bodies_stand (all kinds, country seed 5, 33 minutes): 138 of 145.** Known from batch 9 already (RES_1225_060804_z-b9-stand_gt3): the camp_ground's track and rest. Not seen there, or in another form:
- `FAIL BS0 every kind asked for has a place in this country  [15 of 77]`
- `FAIL BS3 standing_stones rest done at the thing, and seen  [3.4 m short, '' (his words: 'Sit a while and rest') | A stillness settles in you, cold and steady as the stones. (Stone calm: beasts notice you later today.) / after dark: A stillness settles in you, cold and steady as the stones. (Stone calm: beasts notice you later to`
- `FAIL BS3 battlefield bury done at the thing, and seen  [5.9 m short, '' (his words: 'Bury the dead you can') | Under a broken shield you find a rusted blade. / after dark: Under a broken shield you find a rusted blade. | changed false]`
- `FAIL BS2 site:camp_ground on foot by day  [3.0 m short, '[@interact] Sit by the cold hearth a while']`
- `FAIL BS8 site:camp_ground planted: before any act none is told  [7b2b00ce506ac152]`
At standing_stones and at the battlefield he does get the words of the deed, but stands 3.4 m and 5.9 m short with no prompt: the thing is not reached on foot. The one "SCRIPT ERROR" is only the wording of BS7.

6 pass, 3 not; SCRIPT ERROR lines 1; leaks at exit: test_place_bodies_stand, test_wild_country_nests.with_the_line_mended

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_country_settings | PASS | 356 | 3.2 | 2 |
| test_dungeon_roster | PASS | 546 | 3.5 | 2 |
| test_every_script_loads | PASS | 151 | 3.0 | 2 |
| test_place_bodies_stand | **red** | 1986 | 5.4 | 1 |
| test_place_ground | PASS | 241 | 3.1 | 3 |
| test_place_room | PASS | 584 | 3.7 | 2 |
| test_places_apart | **red** | 158 | 3.0 | 2 |
| test_wild_country_nests | **red** | 389 | 4.4 | 1 |
| test_wild_country_nests.with_the_line_mended | PASS | 409 | 4.7 | 1 |

test_place_bodies_stand:
```
FAIL BS0 every kind asked for has a place in this country  [15 of 77]
FAIL BS3 standing_stones rest done at the thing, and seen  [3.4 m short, '' (his words: 'Sit a while and rest') | A stillness settles in you, cold and steady as the stones. (Stone calm: beasts notice you later today.) / after dark: A stillness settles in you, cold and steady as the stones. (Stone calm: beasts notice you later today.) | changed false]
FAIL BS3 battlefield bury done at the thing, and seen  [5.9 m short, '' (his words: 'Bury the dead you can') | Under a broken shield you find a rusted blade. / after dark: Under a broken shield you find a rusted blade. | changed false]
FAIL BS2 site:camp_ground on foot by day  [3.0 m short, '[@interact] Sit by the cold hearth a while']
FAIL BS8 site:camp_ground planted: before any act none is told  [7b2b00ce506ac152]
FAIL BS3 site:camp_ground track done at the thing, and seen  [0.7 m short, '[@interact] Read the tracks' (his words: 'Read the tracks') | Many hooves and four cart wheels, all going one way: north, a walk of some 800 paces. The dung is dry on this side and green on that. | changed false]
FAIL BS3 site:camp_ground rest done at the thing, and seen  [0.6 m short, '[@interact] Sit by the cold hearth a while' (his words: 'Sit by the cold hearth a while') | You have done that here today. Come back tomorrow. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 118, "dropped": 110, "make_ms_max": 3800.788, "set_ms_max": 193.663, "faces": 30304 }]
```

test_places_apart:
```
FAIL PA2 none stands in a road or in water  [["seed 11 wc:fishing_weir:-58_-966: 1 of 5 in a road or water"]]
```

test_wild_country_nests:
```
SCRIPT ERROR: Invalid access to property or key 'ms' on a base object of type 'Dictionary'.
```
