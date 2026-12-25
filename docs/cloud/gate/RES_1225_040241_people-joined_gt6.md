# Result 1225_040241_people-joined_gt6 (complete, by GT6)
- branch: claude/prod-people-places @ 6c50e647; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_every_script_loads, test_place_folk, test_place_folk_walk, test_land_dress, test_in_stocks, test_skirts, test_finished_houses, test_figures, test_cover, 04:04 UTC. **What is not named here is free.**

**test_skirts, 112 of 113; the cloth is better, the planted fault has gone too small.** Red is only "planted, thighs a fifth wider are caught": 5 mm, more than 6 wanted (test_skirts.gd:137); it was 14 mm on 5c76c3f2. The seven real rows beside it gained the same 7 to 11 mm: the thighs are now 14 to 21 mm inside the dress, 7 to 13 before. By reading that is 04205ae3 ("Under a skirt the thigh's head keeps within the cloth", figure_body.gd), not tried by taking it out. The plant wants more width (say 1.3), not the body a change.

**test_place_folk_walk, 19 of 23; no script error.** People and lands are green otherwise (FW1, FW2, the storm at two of three).
- **FW3 at all three places, and not yesterday's red:** now each does have a next spot and ends on it (0.00 m off), but he is there between two looks three frames apart: longest step 5.63 m of 5.6 (`spore_shrine`), 1.88 of 1.9 (`sulfur_vent`), 5.53 of 5.5 (`windmill`). So he is set there, not walked. Why:
  **The game never lets them walk; it is not the test.** The Chronicle's own tick stands on whole hours only (`chronicle.cpp`, `run_until`: "jump to the next hour"), and `ValleyPlaces.hour()` is that tick. So `PoiBodyStand.tend` sees 11.0, then 12.0 (traced: every step of the clock in two places was a whole hour or more), and `_leapt` is `> LEAP_H` = 0.4 h. Every change of hour is a leap, so `_tend_folk` goes the `straight` way: he is dropped and set down at the next spot, also while the player looks on. Two cures by reading: `LEAP_H` a little over 1 (I try 1.05, row "leap_from_1.05_h"), or `tend` gets the hour of the sky clock, which has the minutes.
- **FW8 `sulfur_vent`:** the sky at that place gave only rain to the asked storm; by `PoiSky.gone_in` rain sends nobody in, and he stayed, which is right. The row asks `and left` whatever the sky. On another spot of the same kind (traced) it was a storm, and he went and came back.
- **Tried: `LEAP_H := 1.05` cures FW3** (two places, 15 of 16): the scraper walks his 1.9 m with a longest step of 0.16 m, the miller his 5.5 m with 0.20 m, both end on the spot. Left is only FW8 at the one spot where the storm is rain; it was the windmill's turn there this time, so that goes with the place and not with the kind.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 6c50e647 | pass | 155 | 2.6 | 0 |
| test_place_folk | 6c50e647 | pass | 116 | 2.9 | 0 |
| test_place_folk_walk | 6c50e647 | **FAIL** rc=1 | 658 | 4.9 | 0 |
| test_land_dress | 6c50e647 | pass | 46 | 2.6 | 0 |
| test_in_stocks | 6c50e647 | pass | 48 | 2.6 | 0 |
| test_skirts | 6c50e647 | **FAIL** rc=1 | 141 | 2.6 | 0 |
| test_finished_houses | 6c50e647 | pass | 80 | 3.3 | 0 |
| test_figures | 6c50e647 | pass | 42 | 2.6 | 0 |
| test_cover | 6c50e647 | pass | 137 | 2.6 | 0 |
| test_place_folk_walk (traced) | 6c50e647 | **FAIL** rc=1 | 468 | 4.5 | 0 |
| test_place_folk_walk (leap_from_1.05_h) | 6c50e647 | **FAIL** rc=1 | 486 | 4.6 | 0 |

**test_place_folk_walk** @ 6c50e647 (rc=1, 658 s)
```
FAIL FW3 spore_shrine he goes to his next work on foot and gets there  [at 17.00 from person:keeper (355.5369, 18.36467, 3.911927) to work (356.533, 18.23967, 9.452474): 5.6 m walked, longest step 5.63 m, ends 0.00 m off]
FAIL FW8 sulfur_vent a storm sends him in, and he comes back out  [storm: rain, stayed]
FAIL FW3 sulfur_vent he goes to his next work on foot and gets there  [at 12.00 from work (-414.3114, 9.312743, 308.1579) to person:scraper (-416.0114, 9.187743, 307.3579): 1.9 m walked, longest step 1.88 m, ends 0.00 m off]
FAIL FW3 windmill he goes to his next work on foot and gets there  [at 11.50 from person:miller (100.8786, 5.550738, 516.7486) to watch (95.56767, 5.550738, 518.299): 5.5 m walked, longest step 5.53 m, ends 0.00 m off]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 21, "dropped": 15, "make_ms_max": 3283.033, "set_ms_max": 54.912, "faces": 46350 }]
```

**test_skirts** @ 6c50e647 (rc=1, 141 s)
```
    x planted, thighs a fifth wider are caught (5 mm)
SKIRTS: 113 checks, 1 failed
```

**test_place_folk_walk (traced)** @ 6c50e647 (rc=1, 468 s)
```
FAIL FW3 sulfur_vent he goes to his next work on foot and gets there  [at 12.00 from work (352.3406, 18.07632, 8.400024) to person:scraper (350.4639, 18.07632, 8.48856): 1.9 m walked, longest step 1.88 m, ends 0.00 m off]
FAIL FW8 windmill a storm sends him in, and he comes back out  [storm: rain, stayed]
FAIL FW3 windmill he goes to his next work on foot and gets there  [at 11.50 from person:miller (-416.1114, 9.36959, 310.1579) to watch (-410.6114, 9.36959, 310.7579): 5.5 m walked, longest step 5.53 m, ends 0.00 m off]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 17, "dropped": 8, "make_ms_max": 2500.423, "set_ms_max": 62.807, "faces": 46350 }]
```

test_place_folk_walk (traced) @ 6c50e647, lines asked for:
```
  GT6 clock 12.0 -> 15.0
  GT6 clock 15.0 -> 9.0
  GT6 straight wc:gallows_hill:352_10 leapt false met false hour 9.0
  GT6 sent wc:gallows_hill:352_10/scraper 3.10214328765869 m
  GT6 sent wc:gallows_hill:352_10/scraper 0.30836707353592 m
PASS FW8 sulfur_vent a storm sends him in, and he comes back out  [storm: storm, went]
  GT6 clock 9.0 -> 11.0
  GT6 straight wc:gallows_hill:352_10 leapt true met true hour 11.0
  GT6 clock 11.0 -> 12.0
  GT6 straight wc:gallows_hill:352_10 leapt true met true hour 12.0
FAIL FW3 sulfur_vent he goes to his next work on foot and gets there  [at 12.00 from work (352.3406, 18.07632, 8.400024) to person:scraper (350.4639, 18.07632, 8.48856): 1.9 m walked, longest step 1.88 m, ends 0.00 m off]
  GT6 clock 12.0 -> 2.0
  GT6 straight wc:gallows_hill:352_10 leapt true met true hour 2.0
  GT6 clock 2.0 -> 9.0
  GT6 straight wc:gallows_hill:352_10 leapt true met true hour 9.0
  GT6 clock 9.0 -> 2.0
  GT6 straight wc:gallows_hill:352_10 leapt true met true hour 2.0
  GT6 clock 2.0 -> 9.0
  GT6 straight wc:gallows_hill:352_10 leapt true met true hour 9.0
  GT6 straight wc:hillfort:-414_306 leapt false met false hour 9.0
FAIL FW8 windmill a storm sends him in, and he comes back out  [storm: rain, stayed]
  GT6 clock 9.0 -> 11.0
  GT6 straight wc:hillfort:-414_306 leapt true met true hour 11.0
  GT6 clock 11.0 -> 12.0
  GT6 straight wc:hillfort:-414_306 leapt true met true hour 12.0
FAIL FW3 windmill he goes to his next work on foot and gets there  [at 11.50 from person:miller (-416.1114, 9.36959, 310.1579) to watch (-410.6114, 9.36959, 310.7579): 5.5 m walked, longest step 5.53 m, ends 0.00 m off]
  GT6 clock 12.0 -> 2.0
  GT6 straight wc:hillfort:-414_306 leapt true met true hour 2.0
  GT6 clock 2.0 -> 9.0
  GT6 straight wc:hillfort:-414_306 leapt true met true hour 9.0
  GT6 clock 9.0 -> 2.0
  GT6 straight wc:hillfort:-414_306 leapt true met true hour 2.0
  GT6 clock 2.0 -> 9.0
  GT6 straight wc:hillfort:-414_306 leapt true met true hour 9.0
```

**test_place_folk_walk (leap_from_1.05_h)** @ 6c50e647 (rc=1, 486 s)
```
FAIL FW8 windmill a storm sends him in, and he comes back out  [storm: rain, stayed]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 17, "dropped": 8, "make_ms_max": 2336.412, "set_ms_max": 78.493, "faces": 46350 }]
```

test_place_folk_walk (leap_from_1.05_h) @ 6c50e647, lines asked for:
```
  GT6 clock 12.0 -> 15.0
  GT6 clock 15.0 -> 9.0
  GT6 straight wc:gallows_hill:352_10 leapt false met false hour 9.0
PASS FW8 sulfur_vent a storm sends him in, and he comes back out  [storm: storm, went]
  GT6 clock 9.0 -> 11.0
  GT6 straight wc:gallows_hill:352_10 leapt true met true hour 11.0
  GT6 clock 11.0 -> 12.0
PASS FW3 sulfur_vent he goes to his next work on foot and gets there  [at 12.00 from work (352.3406, 18.07632, 8.400024) to person:scraper (350.4639, 18.07632, 8.48856): 1.9 m walked, longest step 0.16 m, ends 0.00 m off]
  GT6 clock 12.0 -> 2.0
  GT6 straight wc:gallows_hill:352_10 leapt true met true hour 2.0
  GT6 clock 2.0 -> 9.0
  GT6 straight wc:gallows_hill:352_10 leapt true met true hour 9.0
  GT6 clock 9.0 -> 2.0
  GT6 straight wc:gallows_hill:352_10 leapt true met true hour 2.0
  GT6 clock 2.0 -> 9.0
  GT6 straight wc:gallows_hill:352_10 leapt true met true hour 9.0
  GT6 straight wc:hillfort:-414_306 leapt false met false hour 9.0
FAIL FW8 windmill a storm sends him in, and he comes back out  [storm: rain, stayed]
  GT6 clock 9.0 -> 11.0
  GT6 straight wc:hillfort:-414_306 leapt true met true hour 11.0
  GT6 clock 11.0 -> 12.0
PASS FW3 windmill he goes to his next work on foot and gets there  [at 11.50 from person:miller (-416.1114, 9.36959, 310.1579) to watch (-410.6114, 9.36959, 310.7579): 5.5 m walked, longest step 0.20 m, ends 0.00 m off]
  GT6 clock 12.0 -> 2.0
  GT6 straight wc:hillfort:-414_306 leapt true met true hour 2.0
  GT6 clock 2.0 -> 9.0
  GT6 straight wc:hillfort:-414_306 leapt true met true hour 9.0
  GT6 clock 9.0 -> 2.0
  GT6 straight wc:hillfort:-414_306 leapt true met true hour 2.0
  GT6 clock 2.0 -> 9.0
  GT6 straight wc:hillfort:-414_306 leapt true met true hour 9.0
```
