# Result 1225_043721_perf-life8_gt3 (part, 1 to come, 05:26 UTC, by GT3)
- branch: claude/prod-perf-life8 @ c93964e13; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_life_births_deaths.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_dg_works_e2e: green.**

**test_place_bodies_stand: 142 of 152, 44 minutes, the whole list (no Y_BODIES given, so all 74 kinds are asked for; 16 have a place in this country, which is the row BS0 and no fault).** The other nine rows are places, none is about time; I have no run of the same list on this branch's base, so whether one is new here I cannot say. No SCRIPT ERROR, no fall through the floor.
- **He does not get there:** hermit_cottage (BS6, does not walk in, 4 tries), nomad_camp gift (5.9 m short), hillfort view (9.0 m short), battlefield names (8.4 m), bury (9.9 m), search (1.8 m).
- **He stands there with the right words and it is not done, or not seen:** nomad_camp herd ("Not in the dark. Come back by day."), site:camp_ground track and rest.
The three of battlefield come as a set: his key still offers "Walk the old battlefield", the place's own card, at each of the three things.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_dg_works_e2e, test_place_bodies_stand

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_dg_works_e2e | PASS | 458 | 5.4 | 1 |
| test_place_bodies_stand | **red** | 2564 | 5.2 | 1 |

test_place_bodies_stand:
```
FAIL BS0 every kind asked for has a place in this country  [16 of 74]
FAIL BS6 hermit_cottage he walks in by keys  [at (-836.0, 76.9, -891.3), its inside at (-832.0, 76.6, -887.1), tries 4]
FAIL BS3 nomad_camp gift done at the thing, and seen  [5.9 m short, '' (his words: 'Share food or leave a gift (3 copper)') | He watches the first ten strokes and then goes in. When the stack is done there is soup, and nobody says a word, and it is the best soup in weeks. / after dark: He watches the first ten strokes and then goes in. When the stack is done there is soup, and nobody says a word, 
FAIL BS3 nomad_camp herd done at the thing, and seen  [0.7 m short, '[@interact] Water the horses' (his words: 'Water the horses') | Not in the dark. Come back by day. | changed false]
FAIL BS3 hillfort view done at the thing, and seen  [9.0 m short, '' (his words: 'Climb up for the view') | Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. / after dark: Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both u
FAIL BS3 battlefield names done at the thing, and seen  [8.4 m short, '[@interact] Walk the old battlefield' (his words: 'Read the names and the signs') | Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. / after dark: Concentric earth banks on a hilltop, a 
FAIL BS3 battlefield search done at the thing, and seen  [1.8 m short, '[@interact] Walk the old battlefield' (his words: 'Search the dead') | Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. | changed false]
FAIL BS3 battlefield bury done at the thing, and seen  [9.9 m short, '[@interact] Walk the old battlefield' (his words: 'Bury the dead you can') | Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. | changed false]
FAIL BS3 site:camp_ground track done at the thing, and seen  [0.7 m short, '[@interact] Read the tracks' (his words: 'Read the tracks') | Many hooves and four cart wheels, all going one way: west, a walk of some 600 paces. The dung is dry on this side and green on that. | changed false]
FAIL BS3 site:camp_ground rest done at the thing, and seen  [0.7 m short, '[@interact] Sit by the cold hearth a while' (his words: 'Sit by the cold hearth a while') | Somebody sat here before you and wore the turf to a seat. It fits. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 107, "dropped": 100, "make_ms_max": 3317.721, "set_ms_max": 283.877, "faces": 33312 }]
```
