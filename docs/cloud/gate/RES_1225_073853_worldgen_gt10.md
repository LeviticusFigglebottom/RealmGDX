# Result 1225_073853_worldgen_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-worldgen-kept-nine @ 83d5fa03; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 07:41 UTC: test_site_kept, test_place_bodies_stand, test_wild_country_places.** What is not named here is free.

**test_site_kept: stopped on 83d5fa03 after 25 minutes (KE1 to KE6 so far green), superseded by 99718066 (request 1225_080434_worldgen), taken there. No verdict here.**

**test_place_bodies_stand on 83d5fa03: 145 of 152 (141 on 3b0d1ee1). Mended since: hermit_cottage and nomad_camp, all four rows; he gets in by keys at both, and gift and herd are done.** No SCRIPT ERROR, no fall, 16 kinds walked. The 7 red rows are the ones of 3b0d1ee1, nothing new:
- BS0 "16 of 77": the way of asking (all kinds at once), no fault.
- hillfort view (9.0 m short) and battlefield names, search, bury (8.4, 1.8 and 9.9 m short): GT3 has found both causes on batch 9 (RES_1225_060804_z-b9-stand_gt3.md): the way up the hillfort has no hook, and at the battlefield a rim half a metre high with something upright on either side of his line holds him at (768, 416).
- the camp ground's track and rest: done, answered and kept, only nothing of the body changes to be seen.

**test_wild_country_places is not run on 83d5fa03: superseded by 16d296f1 (request 1225_090401_worldgen, prod-worldgen-places), taken there.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies_stand | 83d5fa03 | **FAIL** rc=1 | 1983 | 5.4 | 0 |

**test_place_bodies_stand** @ 83d5fa03 (rc=1, 1983 s)
```
FAIL BS0 every kind asked for has a place in this country  [16 of 77]
FAIL BS3 hillfort view done at the thing, and seen  [9.0 m short, '' (his words: 'Climb up for the view') | Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. / after dark: Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. | changed false]
FAIL BS3 battlefield names done at the thing, and seen  [8.4 m short, '[@interact] Walk the old battlefield' (his words: 'Read the names and the signs') | Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. / after dark: Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. | changed false]
FAIL BS3 battlefield search done at the thing, and seen  [1.8 m short, '[@interact] Walk the old battlefield' (his words: 'Search the dead') | Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. | changed false]
FAIL BS3 battlefield bury done at the thing, and seen  [9.9 m short, '[@interact] Walk the old battlefield' (his words: 'Bury the dead you can') | Concentric earth banks on a hilltop, a rotted palisade. Bandits and realms have both used it. You learn of the drum left out for the thunder, about 140 m north of here. It is on your map now. | changed false]
FAIL BS3 site:camp_ground track done at the thing, and seen  [0.6 m short, '[@interact] Read the tracks' (his words: 'Read the tracks') | Many hooves and four cart wheels, all going one way: west, a walk of some 600 paces. The dung is dry on this side and green on that. | changed false]
FAIL BS3 site:camp_ground rest done at the thing, and seen  [0.7 m short, '[@interact] Sit by the cold hearth a while' (his words: 'Sit by the cold hearth a while') | Somebody sat here before you and wore the turf to a seat. It fits. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 107, "dropped": 100, "make_ms_max": 4089.976, "set_ms_max": 122.577, "faces": 33930 }]
```
