# Result 1225_053556_worldgen_gt10 (complete, by GT10)
- branch: claude/prod-worldgen-kept @ 3b0d1ee1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 05:40 UTC: test_every_script_loads, test_place_bodies_stand.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 3b0d1ee1 | pass | 134 | 3.0 | 0 |
| test_place_bodies_stand | 3b0d1ee1 | **FAIL** rc=1 | 1970 | 5.3 | 0 |

**test_place_bodies_stand** @ 3b0d1ee1 (rc=1, 1970 s)
```
FAIL BS0 every kind asked for has a place in this country  [16 of 74]
FAIL BS6 hermit_cottage he walks in by keys  [at (-836.0, 76.9, -891.3), its inside at (-832.0, 76.6, -887.1), tries 4]
FAIL BS3 nomad_camp gift done at the thing, and seen  [5.9 m short, '' (his words: 'Share food or leave a gift (3 copper)') | He watches the first ten strokes and then goes in. When the stack is done there is soup, and nobody says a word, and it is the best soup in weeks. / after dark: He watches the first ten strokes and then goes in. When the stack is done there is soup, and nobody says a word, and it is the best soup in weeks. | changed false]
FAIL BS3 nomad_camp herd done at the thing, and seen  [0.7 m short, '[@interact] Water the horses' (his words: 'Water the horses') | Not in the dark. Come back by day. | changed false]
FAIL BS6 nomad_camp he walks in by keys  [at (5.0, 23.5, -471.6), its inside at (13.8, 23.9, -470.3), tries 4]
FAIL BS3 hillfort view done at the thing, and seen  [9.0 m short, '' (his words: 'Climb up for the view') | Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. / after dark: Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. | changed false]
FAIL BS3 battlefield names done at the thing, and seen  [8.4 m short, '[@interact] Walk the old battlefield' (his words: 'Read the names and the signs') | Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. / after dark: Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. | changed false]
FAIL BS3 battlefield search done at the thing, and seen  [1.8 m short, '[@interact] Walk the old battlefield' (his words: 'Search the dead') | Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. | changed false]
FAIL BS3 battlefield bury done at the thing, and seen  [9.9 m short, '[@interact] Walk the old battlefield' (his words: 'Bury the dead you can') | Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. | changed false]
FAIL BS3 site:camp_ground track done at the thing, and seen  [0.6 m short, '[@interact] Read the tracks' (his words: 'Read the tracks') | Many hooves and four cart wheels, all going one way: west, a walk of some 600 paces. The dung is dry on this side and green on that. | changed false]
FAIL BS3 site:camp_ground rest done at the thing, and seen  [0.7 m short, '[@interact] Sit by the cold hearth a while' (his words: 'Sit by the cold hearth a while') | Somebody sat here before you and wore the turf to a seat. It fits. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 108, "dropped": 101, "make_ms_max": 3313.194, "set_ms_max": 252.531, "faces": 33312 }]
```
