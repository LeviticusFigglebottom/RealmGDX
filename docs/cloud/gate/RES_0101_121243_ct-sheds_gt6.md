# Result 0101_121243_ct-sheds_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-ct-sheds @ c608a1ef; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **9 pass, 9 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

taken by GT6: suites test_every_script_loads, test_outbuildings, test_place_bodies, test_place_bodies_walk, test_place_bodies_stand, test_place_finds, test_place_signs, test_places_apart, test_we_places, test_we_hamlet_sky_journey, test_w_bridges, test_valley_grounding, test_finished_houses, 15:05 UTC. **What is not named here is free.**

**So far five green: every_script_loads, outbuildings, place_signs, places_apart, finished_houses. Two red, both OLDER: red word for word on 662c16fb, your base, asked just now.**
- **test_place_bodies_walk, 640 of 643, only the frozen ship:** he does not get in by her way (stops at (0.0, 0.7, 0.9), wanted (0.0, 0.9, -1.3)), nor again when all is done there, nor up to the search where the land falls away. Asked for that place alone it is four rows (one more, seed 11, he does not come out), the same four on both commits. For Y, whose ship it is (1e0e80cdf0 and after).
- **test_place_finds, 3 of 4:** FI2, in the ruined tower one find is told "0.2 m off, at 6.50 over 0.12": so it lies some 6.4 m above its deed, as I read it. Since when was not looked for.
**None of your sheds is in either.**
- **test_place_bodies, 842 of 843:** PB2, the cliff dwellings take 2.9 and 3.9 s to be made where 2.5 are allowed; the sizes are as ever. OLDER: the same row stands in four runs on the hub with 2.5 to 3.2 s, always with other games beside. A measure of this machine, no shed in it.

**test_place_bodies_stand on c608a1ef: 24 red rows; whose they are is being asked: the whole suite runs on 662c16fb now (20 minutes), and the two are set side by side here.** Most are BS11 and BS9, the key from the saddle, at nearly every place asked. Besides, green: we_places, we_hamlet_sky_journey, w_bridges.

**test_place_bodies_stand: OLDER, nothing of yours. c608a1ef has 24 red rows, your base 662c16fb 25, and 22 of them are the same.** Only on c608a1ef stood two: the wayside shrine after a load (BS5, its deeds forgotten) and the grotto on foot by day (BS2, 2.9 m short). Asked once more on c608a1ef both are green, so they come by chance; the base has its own such (shepherd_hut BS5, hillfort BS9 and BS11). What is red every time is the key from the saddle (BS9, BS11) at nearly every place asked, and BS0, that only 11 of the 77 kinds have a place in the country of that test.
(The repeat is through: 27 red rows, of the same kinds. The shepherd's hut, which is one of yours, has BS5 red in it, on the base it had it in the whole run: after a load the place knows one thing more than before, `"shelters"`. So that is older too, and the same row stood in PERF's runs of 30 December.)
**This list is complete: nine of 13 green; the four red ones (place_bodies, bodies_walk, bodies_stand, place_finds) are red on your base or on older commits by the same rows.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | c608a1ef | pass | 146 | 3.8 | 0 |
| test_outbuildings | c608a1ef | pass | 70 | 3.8 | 0 |
| test_place_bodies | c608a1ef | **FAIL** rc=1 | 1407 | 4.3 | 0 |
| test_place_bodies_walk [--fixed-fps 60] | c608a1ef | **FAIL** rc=1 | 753 | 3.9 | 0 |
| test_place_bodies_stand | c608a1ef | **FAIL** rc=1 | 1174 | 6.5 | 0 |
| test_place_finds | c608a1ef | **FAIL** rc=1 | 84 | 3.8 | 0 |
| test_place_signs | c608a1ef | pass | 48 | 3.8 | 0 |
| test_places_apart | c608a1ef | pass | 167 | 3.8 | 0 |
| test_we_places | c608a1ef | pass | 295 | 3.9 | 0 |
| test_we_hamlet_sky_journey | c608a1ef | pass | 1018 | 5.9 | 0 |
| test_w_bridges | c608a1ef | pass | 94 | 3.8 | 0 |
| test_valley_grounding | c608a1ef | pass | 128 | 5.0 | 0 |
| test_finished_houses | c608a1ef | pass | 72 | 4.2 | 0 |
| test_place_bodies_walk -- kinds=frozen_ship (the_base) [--fixed-fps 60] | 662c16fb | **FAIL** rc=1 | 78 | 3.9 | 0 |
| test_place_bodies_walk -- kinds=frozen_ship (that_place_alone) [--fixed-fps 60] | c608a1ef | **FAIL** rc=1 | 84 | 3.9 | 0 |
| test_place_finds (the_base) | 662c16fb | **FAIL** rc=1 | 88 | 3.8 | 0 |
| test_place_bodies_stand (the_base) | 662c16fb | **FAIL** rc=1 | 1196 | 6.2 | 0 |
| test_place_bodies_stand -- kinds=wayshrine,waterfall_grotto,shepherd_hut,hillfort (those_four_again) | c608a1ef | **FAIL** rc=1 | 1297 | 6.4 | 0 |

**test_place_bodies** @ c608a1ef (rc=1, 1407 s)
```
FAIL PB2 cliff_dwellings: grows within its bounds  [seed 1: near 61496, far 8166, walls 19124, 2922 ms, seed 2: near 4420, far 994, walls 11844, 3942 ms]
```

**test_place_bodies_walk [--fixed-fps 60]** @ c608a1ef (rc=1, 753 s)
```
FAIL PW6 frozen_ship up to it where the land falls away  [act:search, stopped at (0.4, 1.6, -0.3)]
FAIL PW3 frozen_ship 112 in by its way and out again  [in, at (0.0, 0.7, 0.9), wanted (0.0, 0.9, -1.3)]
FAIL PW7 frozen_ship 112 in by its way when all is done that can be done there  [at (0.0, 0.7, 0.9), wanted (0.0, 0.9, -1.3)]
```

**test_place_bodies_stand** @ c608a1ef (rc=1, 1174 s)
```
FAIL BS0 every kind asked for has a place in this country  [11 of 77]
FAIL BS3 wayshrine offer done at the thing, and seen  [0.7 m short, '[@interact] Take a light from the lamp' (his words: 'Leave an offering and trim the lamp (2 copper)') | The moon is nearly full. You make out the Tide-Drifter among the stars, and will know it again. | changed false]
FAIL BS11 wayshrine at a trot the key reins in and asks; the next one sets him down  ['[@interact] Kneel at the wayside shrine' -> '', 0.3 m/s]
FAIL BS9 wayshrine from the saddle he reads where he is  ['[@interact] Kneel at the wayside shrine' | refused: []]
FAIL BS5 wayshrine after a load it stands as it was left  [{ "mo_tale": 1, "did_stars": 1996, "did_pray": 1996, "first_pray": 1996 } 720957d4b35892f4 | {  } e141f91e50791567 | floor 9.250; its spec intact { "did": { "pray": 0, "stars": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false, "found": { "pray": true } } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autumn" } relief 2708827327 | intact { "did": {  }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "se
FAIL BS2 waterfall_grotto on foot by day  [2.9 m short, '[@interact] Rein in at the waterfall grotto']
FAIL BS11 waterfall_grotto at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
FAIL BS9 waterfall_grotto from the saddle he reads where he is  ['']
FAIL BS11 standing_stones at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the standing stones', 0.0 m/s]
FAIL BS9 standing_stones from the saddle he reads where he is  ['']
FAIL BS4 resonance_spire its people keep their hours  [0 of 1 by day, 0 of 0 at 23:00]
FAIL BS11 windmill at a trot the key reins in and asks; the next one sets him down  ['[@interact] Call at the windmill' -> '', 0.0 m/s]
FAIL BS3 shepherd_hut fold done at the thing, and seen  [0.7 m short, '[@interact] Offer to bring the flock in' (his words: 'Help fold the flock (3 copper)') | She tells you where the wolves crossed last night and where the deer lie up. (Shepherd's eye: you know where to look: places near are on your map.) / after dark: She tells you where the wolves crossed last night and where the deer lie up. (Shepherd's eye: you know where to look: places near are on your map.) | changed false]
FAIL BS11 shepherd_hut at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.3 m/s]
FAIL BS9 shepherd_hut from the saddle he reads where he is  ['']
FAIL BS11 hermit_cottage at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the hermit's cottage', 0.0 m/s]
FAIL BS9 hermit_cottage from the saddle he reads where he is  ['']
FAIL BS11 witch_hut at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the witch's hut', 0.0 m/s]
FAIL BS9 witch_hut from the saddle he reads where he is  ['']
FAIL BS4 witch_hut its people keep their hours  [0 of 1 by day, 0 of 1 at 23:00]
FAIL BS11 gallows_hill at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at gallows hill', 0.0 m/s]
FAIL BS9 gallows_hill from the saddle he reads where he is  ['']
FAIL BS11 battlefield at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
FAIL BS9 battlefield from the saddle he reads where he is  ['']
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 79, "dropped": 72, "make_ms_max": 4182.614, "set_ms_max": 109.504, "faces": 18640 }]
```

**test_place_finds** @ c608a1ef (rc=1, 84 s)
```
FAIL FI2 it lies within reach of its deed: 69 finds  [ruined_tower: 0.2 m off, at 6.50 over 0.12]
```

**test_place_bodies_walk -- kinds=frozen_ship (the_base) [--fixed-fps 60]** @ 662c16fb (rc=1, 78 s)
```
FAIL PW3 frozen_ship 11 in by its way and out again  [out, at (2.0, 1.0, -2.1), wanted (0.0, 0.9, -2.3)]
FAIL PW6 frozen_ship up to it where the land falls away  [act:search, stopped at (0.4, 1.7, -0.3)]
FAIL PW3 frozen_ship 112 in by its way and out again  [in, at (0.0, 0.7, 0.9), wanted (0.0, 0.9, -1.3)]
FAIL PW7 frozen_ship 112 in by its way when all is done that can be done there  [at (0.0, 0.7, 0.9), wanted (0.0, 0.9, -1.3)]
```

**test_place_bodies_walk -- kinds=frozen_ship (that_place_alone) [--fixed-fps 60]** @ c608a1ef (rc=1, 84 s)
```
FAIL PW3 frozen_ship 11 in by its way and out again  [out, at (2.0, 1.0, -2.1), wanted (0.0, 0.9, -2.3)]
FAIL PW6 frozen_ship up to it where the land falls away  [act:search, stopped at (0.4, 1.7, -0.3)]
FAIL PW3 frozen_ship 112 in by its way and out again  [in, at (0.0, 0.7, 0.9), wanted (0.0, 0.9, -1.3)]
FAIL PW7 frozen_ship 112 in by its way when all is done that can be done there  [at (0.0, 0.7, 0.9), wanted (0.0, 0.9, -1.3)]
```

**test_place_finds (the_base)** @ 662c16fb (rc=1, 88 s)
```
FAIL FI2 it lies within reach of its deed: 69 finds  [ruined_tower: 0.2 m off, at 6.50 over 0.12]
```

**test_place_bodies_stand (the_base)** @ 662c16fb (rc=1, 1196 s)
```
FAIL BS0 every kind asked for has a place in this country  [11 of 77]
FAIL BS3 wayshrine offer done at the thing, and seen  [0.7 m short, '[@interact] Take a light from the lamp' (his words: 'Leave an offering and trim the lamp (2 copper)') | The moon is nearly full. You make out the Tide-Drifter among the stars, and will know it again. | changed false]
FAIL BS11 wayshrine at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
FAIL BS9 wayshrine from the saddle he reads where he is  ['']
FAIL BS11 waterfall_grotto at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
FAIL BS9 waterfall_grotto from the saddle he reads where he is  ['']
FAIL BS11 standing_stones at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the standing stones', 0.0 m/s]
FAIL BS9 standing_stones from the saddle he reads where he is  ['']
FAIL BS4 resonance_spire its people keep their hours  [0 of 1 by day, 0 of 0 at 23:00]
FAIL BS11 windmill at a trot the key reins in and asks; the next one sets him down  ['[@interact] Call at the windmill' -> '', 0.0 m/s]
FAIL BS3 shepherd_hut fold done at the thing, and seen  [0.7 m short, '[@interact] Offer to bring the flock in' (his words: 'Help fold the flock (3 copper)') | She tells you where the wolves crossed last night and where the deer lie up. (Shepherd's eye: you know where to look: places near are on your map.) / after dark: She tells you where the wolves crossed last night and where the deer lie up. (Shepherd's eye: you know where to look: places near are on your map.) | changed false]
FAIL BS11 shepherd_hut at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
FAIL BS9 shepherd_hut from the saddle he reads where he is  ['']
FAIL BS5 shepherd_hut after a load it stands as it was left  [{ "mo_tale": 0, "did_gift": 2000 } a4ab5df6f26e09b5 | { "did_gift": 2000, "mo_tale": 0, "shelters": 8002 } a4ab5df6f26e09b5 | floor 10.250; its spec occupied { "did": { "gift": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autumn" } relief 3257326777 | occupied { "did": { "gift": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autum
FAIL BS11 hermit_cottage at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the hermit's cottage', 0.0 m/s]
FAIL BS9 hermit_cottage from the saddle he reads where he is  ['']
FAIL BS11 witch_hut at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the witch's hut', 0.0 m/s]
FAIL BS9 witch_hut from the saddle he reads where he is  ['']
FAIL BS4 witch_hut its people keep their hours  [0 of 1 by day, 0 of 1 at 23:00]
FAIL BS11 gallows_hill at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at gallows hill', 0.0 m/s]
FAIL BS9 gallows_hill from the saddle he reads where he is  ['']
FAIL BS11 hillfort at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the hillfort', 0.0 m/s]
FAIL BS9 hillfort from the saddle he reads where he is  ['']
FAIL BS11 battlefield at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the old battlefield', 0.0 m/s]
FAIL BS9 battlefield from the saddle he reads where he is  ['']
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 77, "dropped": 70, "make_ms_max": 4154.011, "set_ms_max": 115.797, "faces": 18640 }]
```

**test_place_bodies_stand -- kinds=wayshrine,waterfall_grotto,shepherd_hut,hillfort (those_four_again)** @ c608a1ef (rc=1, 1297 s)
```
FAIL BS0 every kind asked for has a place in this country  [11 of 77]
FAIL BS3 wayshrine offer done at the thing, and seen  [0.7 m short, '[@interact] Take a light from the lamp' (his words: 'Leave an offering and trim the lamp (2 copper)') | The moon is nearly full. You make out the Tide-Drifter among the stars, and will know it again. | changed false]
FAIL BS11 wayshrine at a trot the key reins in and asks; the next one sets him down  ['[@interact] Kneel at the wayside shrine' -> '', 0.0 m/s]
FAIL BS9 wayshrine from the saddle he reads where he is  ['[@interact] Kneel at the wayside shrine']
FAIL BS11 waterfall_grotto at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
FAIL BS9 waterfall_grotto from the saddle he reads where he is  ['']
FAIL BS11 standing_stones at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the standing stones', 0.0 m/s]
FAIL BS9 standing_stones from the saddle he reads where he is  ['']
FAIL BS3 resonance_spire rest done at the thing, and seen  [0.6 m short, '' (his words: 'Sit a while and rest') | You sit until your breath is slow. Your hurts ache less. Your teeth have been humming for some time before you find out why. You are leaning on a splinter of it. | changed true]
FAIL BS11 resonance_spire at a trot the key reins in and asks; the next one sets him down  ['[@interact] Rein in at the resonance spire' -> '[@interact] Dismount at the resonance spire', 0.0 m/s]
FAIL BS9 resonance_spire from the saddle he reads where he is  ['']
FAIL BS4 resonance_spire its people keep their hours  [0 of 1 by day, 0 of 0 at 23:00]
FAIL BS11 windmill at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the windmill', 0.0 m/s]
FAIL BS3 shepherd_hut fold done at the thing, and seen  [0.7 m short, '[@interact] Offer to bring the flock in' (his words: 'Help fold the flock (3 copper)') | She tells you where the wolves crossed last night and where the deer lie up. (Shepherd's eye: you know where to look: places near are on your map.) / after dark: She tells you where the wolves crossed last night and where the deer lie up. (Shepherd's eye: you know where to look: places near are on your map.) | changed false]
FAIL BS11 shepherd_hut at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the shepherd's hut', 0.0 m/s]
FAIL BS9 shepherd_hut from the saddle he reads where he is  ['']
FAIL BS5 shepherd_hut after a load it stands as it was left  [{ "mo_tale": 0, "did_gift": 2000 } 81411f02b9845a12 | { "did_gift": 2000, "mo_tale": 0, "shelters": 8002 } 81411f02b9845a12 | floor 10.250; its spec occupied { "did": { "gift": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autumn" } relief 3257326777 | occupied { "did": { "gift": 0 }, "tended": false, "laid": false, "looted": false, "cleared": false } { "war": false, "famine": false, "prosperity": 1.0, "years": -1, "season": "autum
FAIL BS11 hermit_cottage at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the hermit's cottage', 0.3 m/s]
FAIL BS9 hermit_cottage from the saddle he reads where he is  ['']
FAIL BS11 witch_hut at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at the witch's hut', 0.0 m/s]
FAIL BS9 witch_hut from the saddle he reads where he is  ['']
FAIL BS4 witch_hut its people keep their hours  [0 of 1 by day, 0 of 1 at 23:00]
FAIL BS11 gallows_hill at a trot the key reins in and asks; the next one sets him down  ['' -> '[@interact] Dismount at gallows hill', 0.0 m/s]
FAIL BS9 gallows_hill from the saddle he reads where he is  ['']
FAIL BS3 battlefield search done at the thing, and seen  [0.7 m short, '' (his words: 'Search the dead') | Under a broken shield you find a rusted blade. | changed true]
FAIL BS11 battlefield at a trot the key reins in and asks; the next one sets him down  ['' -> '', 0.0 m/s]
FAIL BS9 battlefield from the saddle he reads where he is  ['']
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 77, "dropped": 70, "make_ms_max": 4264.957, "set_ms_max": 89.646, "faces": 18640 }]
```
