# Result 1225_090401_worldgen_gt10 (complete, by GT10)
- branch: claude/prod-worldgen-places @ 16d296f1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT10, 09:26 UTC: test_country_kept, test_wild_country_places, test_wild_country_nests, test_place_bodies_stand.** What is not named here is free.
test_country_kept is run plain: it opens all six journeys, the three of `-- well` among them.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_kept | 16d296f1 | pass | 562 | 5.0 | 0 |
| test_wild_country_places | 16d296f1 | pass | 1096 | 4.8 | 0 |
| test_wild_country_nests | 16d296f1 | pass | 401 | 4.5 | 0 |
| test_place_bodies_stand | 16d296f1 | **FAIL** rc=1 | 1555 | 5.4 | 0 |

**test_place_bodies_stand** @ 16d296f1 (rc=1, 1555 s)
```
FAIL BS0 every kind asked for has a place in this country  [15 of 77]
FAIL BS3 standing_stones rest done at the thing, and seen  [3.5 m short, '' (his words: 'Sit a while and rest') | A stillness settles in you, cold and steady as the stones. (Stone calm: beasts notice you later today.) / after dark: A stillness settles in you, cold and steady as the stones. (Stone calm: beasts notice you later today.) | changed false]
FAIL BS6 hillfort he walks in by keys  [at (-461.7, 31.9, -428.7), its inside at (-457.5, 32.8, -429.5), tries 4]
FAIL BS3 battlefield bury done at the thing, and seen  [5.9 m short, '' (his words: 'Bury the dead you can') | Under a broken shield you find a rusted blade. / after dark: Under a broken shield you find a rusted blade. | changed false]
FAIL BS2 site:camp_ground on foot by day  [3.0 m short, '[@interact] Sit by the cold hearth a while']
FAIL BS8 site:camp_ground planted: before any act none is told  [7b2b00ce506ac152]
FAIL BS3 site:camp_ground track done at the thing, and seen  [0.6 m short, '[@interact] Read the tracks' (his words: 'Read the tracks') | Many hooves and four cart wheels, all going one way: north, a walk of some 800 paces. The dung is dry on this side and green on that. | changed false]
FAIL BS3 site:camp_ground rest done at the thing, and seen  [0.6 m short, '[@interact] Sit by the cold hearth a while' (his words: 'Sit by the cold hearth a while') | You have done that here today. Come back tomorrow. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 120, "dropped": 112, "make_ms_max": 3690.047, "set_ms_max": 125.202, "faces": 30304 }]
```
