# Result 1230_130628_perf-wake5_gt9 (complete, by GT9)
- branch: claude/prod-perf-wake @ 53aad3a8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 13:11 UTC; moved at 13:27 UTC to your newer a644a4cfdd (1230_131428_perf-wake6): test_pages_new_day, test_bodies_one_a_look, test_life_captive, test_town_inn_bed, test_place_bodies_stand.** test_defeat_frame and test_sleep_frame are GT5's there. test_every_script_loads had begun on 53aad3a804 and stands below.
- **test_place_bodies_stand on a644a4cfdd, 32 rows red, 2213 s: 31 are old by cause** (BS9 and BS11: the test does not wait until he is up in the saddle; BS5 "shelters"; BS0, BS3 and the oracle_cave as on other branches).
- **One is not seen elsewhere, and worth a look: BS2 gallows_hill, on foot by day.** He stands where he should (2.9 m short, as on nature's branch, where the row is green), but the HUD offers nothing: ''. The place itself stands (BS1 green), and a moment later both its acts are offered and done (BS3 green). So the words came late, not never. Two things of yours could do that, neither tried: a place's body begun one a look, the nearest first; or the key's words asked a piece a frame, for the row reads the HUD once, right after he has come. One run only: it may be chance. GT13 runs the suite on your newer 1df3ac74c8; the row to look for there is "BS2 gallows_hill".
- **The rest green:** test_every_script_loads (53aad3a804), test_pages_new_day, test_bodies_one_a_look, test_life_captive, test_town_inn_bed.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 53aad3a8 | pass | 209 | 3.1 | 0 |
| test_pages_new_day | a644a4cf | pass | 241 | 4.7 | 0 |
| test_bodies_one_a_look | a644a4cf | pass | 84 | 3.3 | 0 |
| test_life_captive | a644a4cf | pass | 480 | 4.8 | 0 |
| test_town_inn_bed | a644a4cf | pass | 516 | 5.5 | 0 |
| test_place_bodies_stand | a644a4cf | **FAIL** rc=1 | 2213 | 5.7 | 0 |

**test_place_bodies_stand** @ a644a4cf (rc=1, 2213 s)
```
FAIL BS0 every kind asked for has a place in this country  [16 of 77]
FAIL BS11 fairy_ring at a trot the key reins in and asks; the next one sets him down  ['[@interact] Step to the edge of the fairy ring' -> '[@interact] Dismount at the fairy ring', 0.0 m/s]
FAIL BS11 caravanserai at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the caravanserai', 0.0 m/s]
FAIL BS9 caravanserai from the saddle he reads where he is  ['']
FAIL BS11 shepherd_hut at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the shepherd's hut', 0.0 m/s]
FAIL BS9 shepherd_hut from the saddle he reads where he is  ['']
FAIL BS5 shepherd_hut after a load it stands as it was left  [{ "did_gift": 1999, "did_fold": 1999, "first_fold": 1999 } e0fcfe303380dc1c | { "did_fold": 1999, "did_gift": 1999, "first_fold": 1999, "shelters": 7995 } e0fcfe303380dc1c | floor 7.166; its spec occupied { "did": { "fold": 0, "gift": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autumn" } relief 3220232302 | occupied { "did": { "fold": 0, "gift": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": fal
FAIL BS11 hermit_cottage at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the hermit's cottage', 0.0 m/s]
FAIL BS9 hermit_cottage from the saddle he reads where he is  ['']
FAIL BS11 nomad_camp at a trot the key reins in and asks; the next one sets him down  ['[@interact] Approach the nomad camp' -> '', 0.3 m/s]
FAIL BS9 nomad_camp from the saddle he reads where he is  ['[@interact] Approach the nomad camp' | refused: []]
FAIL BS5 nomad_camp after a load it stands as it was left  [{ "did_gift": 2001, "did_herd": 2001, "first_herd": 2001 } 60ea5e5eae5371b8 | {  } 2abe3ca5eba8a324 | floor 23.750; its spec occupied { "did": { "gift": 0, "herd": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autumn" } relief 1356409028 | occupied { "did": {  }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autumn" } relief 1356409028]
FAIL BS2 oracle_cave on foot by day  [2.8 m short, '[@interact] Dismount at the oracle's cave']
FAIL BS11 oracle_cave at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the oracle's cave', 0.0 m/s]
FAIL BS9 oracle_cave from the saddle he reads where he is  ['']
FAIL BS2 gallows_hill on foot by day  [2.9 m short, '']
FAIL BS11 gallows_hill at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at gallows hill', 0.0 m/s]
FAIL BS9 gallows_hill from the saddle he reads where he is  ['']
FAIL BS11 kurgan at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the kurgan' -> '[@interact] Dismount at the kurgan', 0.0 m/s]
FAIL BS9 kurgan from the saddle he reads where he is  ['']
FAIL BS11 hillfort at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the hillfort', 0.0 m/s]
FAIL BS9 hillfort from the saddle he reads where he is  ['']
FAIL BS3 battlefield names done at the thing, and seen  [8.2 m short, '[@interact] Walk the old battlefield' (his words: 'Read the names and the signs') | From up here you see the roads, the smoke of the town, the dark of the woods. (Far sight: you know where to look: places near are on your map.) / after dark: From up here you see the roads, the smoke of the town, the dark of the woods. (Far sight: you know where to look: places near are on your map.) | changed false]
FAIL BS3 battlefield search done at the thing, and seen  [2.3 m short, '[@interact] Walk the old battlefield' (his words: 'Search the dead') | From up here you see the roads, the smoke of the town, the dark of the woods. (Far sight: you know where to look: places near are on your map.) | changed false]
FAIL BS11 battlefield at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the old battlefield', 0.0 m/s]
FAIL BS9 battlefield from the saddle he reads where he is  ['']
FAIL BS11 plague_pit at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the plague pit', 0.0 m/s]
FAIL BS9 plague_pit from the saddle he reads where he is  ['']
FAIL BS11 mausoleum_row at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the mausoleum row', 0.0 m/s]
FAIL BS9 mausoleum_row from the saddle he reads where he is  ['']
FAIL BS3 site:camp_ground track done at the thing, and seen  [0.7 m short, '[@interact] Read the tracks' (his words: 'Read the tracks') | Many hooves and four cart wheels, all going one way: west, a walk of some 600 paces. The dung is dry on this side and green on that. | changed false]
FAIL BS3 site:camp_ground rest done at the thing, and seen  [0.6 m short, '[@interact] Sit by the cold hearth a while' (his words: 'Sit by the cold hearth a while') | Somebody sat here before you and wore the turf to a seat. It fits. | changed false]
FAIL BS11 site:camp_ground at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the empty camp ground', 0.0 m/s]
FAIL BS9 site:camp_ground from the saddle he reads where he is  ['']
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 107, "dropped": 100, "make_ms_max": 6322.923, "set_ms_max": 235.348, "faces": 33930 }]
```
