# Result 1223_132354_weapons-slopes2 (final)
- branch: claude/prod-slopes-keep @ 5f029402; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 5 pass, 5 red; SCRIPT ERROR 0

**Final on 5f029402: five of eight green (kept_ground, z_belorgard_fit, grounded_props, waystone_stones, review_props_travel). Red: another_ground (mostly order), out_of_the_water (the five rows of batch 3), every_place_stands (works_rampart, tax_notice, stocks float on some grounds). Newer commits of the branch are asked in 1223_143221_weapons-slopes8.**

**test_another_ground: red in one row, "369 differ", and by what it prints most of that is order, not place.** `AiDirector.nav.boxes[71]` to `[75]` hold the same five centres in both openings, only in another order; the rows of `_corners` and `_open` printed below follow from those boxes. The test compares by index; compared as a set these would fall away. Apart from them only the camera is printed (its pivot 0.10 m lower, `_tp_pivot_pos`). It prints 40 of the 369, the others were not seen. Whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
ok   the old journey is opened inside the running new one
ok   10487 places are held outside the world, 7744 of them the same at every opening
FAIL and the same when it is opened inside another journey: 369 differ
     /PlayerController~1._tp_pivot_pos  (-50.75, 8.122025, 135.75), by itself (-50.75, 8.222, 135.75)
     /PlayerController~1/PlayerCamera~1:here  (-50.75, 8.122025, 135.75), by itself (-50.75, 8.222, 135.75)
     /PlayerController~1/PlayerCamera~1/Camera3D~1:here  (-50.7502, 8.241988, 136.2402), by itself (-52.60816, 8.714105, 136.5188)
     /AiDirector~1.nav.boxes[71][c]  (13.08751, 0.0, -8.437011), by itself (23.46356, 0.0, 30.24754)
     /AiDirector~1.nav.boxes[71][ax]  (0.416401, 0.0, 0.909181), by itself (-0.640184, 0.0, -0.768221)
     /AiDirector~1.nav.boxes[71][az]  (-0.909181, 0.0, 0.416401), by itself (0.768221, 0.0, -0.640184)
     /AiDirector~1.nav.boxes[72][c]  (-11.05727, 0.0, 12.47755), by itself (20.77478, 0.0, 27.02102)
     /AiDirector~1.nav.boxes[73][c]  (23.46356, 0.0, 30.24754), by itself (18.08601, 0.0, 23.79449)
     /AiDirector~1.nav.boxes[74][c]  (20.77478, 0.0, 27.02102), by itself (13.08751, 0.0, -8.437011)
     /AiDirector~1.nav.boxes[74][ax]  (-0.640184, 0.0, -0.768221), by itself (0.416401, 0.0, 0.909181)
     /AiDirector~1.nav.boxes[74][az]  (0.768221, 0.0, -0.640184), by itself (-0.909181, 0.0, 0.416401)
     /AiDirector~1.nav.boxes[75][c]  (18.08601, 0.0, 23.79449), by itself (-11.05727, 0.0, 12.47755)
     /AiDirector~1.nav._corners[284]  (13.99423, 0.0, -11.89073), by itself (22.70974, 0.0, 33.65813)
     /AiDirector~1.nav._corners[285]  (9.880181, 0.0, -10.00652), by itself (26.95416, 0.0, 30.12111)
     /AiDirector~1.nav._corners[286]  (16.29484, 0.0, -6.867505), by itself (19.97295, 0.0, 30.37398)
     /AiDirector~1.nav._corners[287]  (12.1808, 0.0, -4.983291), by itself (24.21737, 0.0, 26.83696)
     /AiDirector~1.nav._corners[288]  (-10.62731, 0.0, 14.57014), by itself (20.02097, 0.0, 30.4316)
     /AiDirector~1.nav._corners[289]  (-8.925777, 0.0, 12.6208), by itself (24.26539, 0.0, 26.89458)
     /AiDirector~1.nav._corners[290]  (-13.18877, 0.0, 12.33431), by itself (17.28418, 0.0, 27.14745)
     /AiDirector~1.nav._corners[291]  (-11.48723, 0.0, 10.38497), by itself (21.5286, 0.0, 23.61043)
     /AiDirector~1.nav._corners[292]  (22.70974, 0.0, 33.65813), by itself (17.33219, 0.0, 27.20507)
     /AiDirector~1.nav._corners[293]  (26.95416, 0.0, 30.12111), by itself (21.57662, 0.0, 23.66805)
     /AiDirector~1.nav._corners[294]  (19.97295, 0.0, 30.37398), by itself (14.5954, 0.0, 23.92092)
     /AiDirector~1.nav._corners[295]  (24.21737, 0.0, 26.83696), by itself (18.83983, 0.0, 20.38391)
     /AiDirector~1.nav._corners[296]  (20.02097, 0.0, 30.4316), by itself (13.99423, 0.0, -11.89073)
     /AiDirector~1.nav._corners[297]  (24.26539, 0.0, 26.89458), by itself (9.880181, 0.0, -10.00652)
     /AiDirector~1.nav._corners[298]  (17.28418, 0.0, 27.14745), by itself (16.29484, 0.0, -6.867505)
     /AiDirector~1.nav._corners[299]  (21.5286, 0.0, 23.61043), by itself (12.1808, 0.0, -4.983291)
     /AiDirector~1.nav._corners[300]  (17.33219, 0.0, 27.20507), by itself (-10.62731, 0.0, 14.57014)
     /AiDirector~1.nav._corners[301]  (21.57662, 0.0, 23.66805), by itself (-8.925777, 0.0, 12.6208)
     /AiDirector~1.nav._corners[302]  (14.5954, 0.0, 23.92092), by itself (-13.18877, 0.0, 12.33431)
     /AiDirector~1.nav._corners[303]  (18.83983, 0.0, 20.38391), by itself (-11.48723, 0.0, 10.38497)
     /AiDirector~1.nav._open[255]  (13.99423, 0.0, -11.89073), by itself (22.70974, 0.0, 33.65813)
     /AiDirector~1.nav._open[256]  (9.880181, 0.0, -10.00652), by itself (26.95416, 0.0, 30.12111)
     /AiDirector~1.nav._open[257]  (16.29484, 0.0, -6.867505), by itself (19.97295, 0.0, 30.37398)
     /AiDirector~1.nav._open[258]  (12.1808, 0.0, -4.983291), by itself (24.21737, 0.0, 26.83696)
     /AiDirector~1.nav._open[259]  (-10.62731, 0.0, 14.57014), by itself (20.02097, 0.0, 30.4316)
     /AiDirector~1.nav._open[260]  (-8.925777, 0.0, 12.6208), by itself (24.26539, 0.0, 26.89458)
     /AiDirector~1.nav._open[261]  (-13.18877, 0.0, 12.33431), by itself (17.28418, 0.0, 27.14745)
     /AiDirector~1.nav._open[262]  (-11.48723, 0.0, 10.38497), by itself (21.5286, 0.0, 23.61043)
ok   planted: the stable where the other ground had it is found
SUMMARY 1 FAILED
WARNING: 610 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_out_of_the_water: the same five rows red as on batch 3 (31a91c20), to the coordinate; batch 1 (5bd352fb) has none of them** (1223_124307_weapons-slopes-base).
- Two of the five are one place: in plate he sinks to the bed near (-69.5, -4.27, 28.6) and stays there. OW7 (from (-76, 22) toward (-54, 43)): "the edge lies 0.60 over the water, within his reach and yet refused"; OW2 HELD from (-64.4, 31.9), 60 s, ends at (-69.17, -4.0, 29.21), "the bank over the water ... -0.40 0.60 0.60 0.71 0.75": a step of a metre at once, from 0.40 under to 0.60 over.
- OW5 in plate: 5 places refuse him for ten seconds (4 allowed). OW6: he stands dry on a low ledge and no further at 1 place, in cloth and in plate (0 allowed).
- In cloth nobody is held.

**test_every_place_stands: cut at the limit of 1500 s after 9 of its 20 grounds (over two minutes a ground here); 32 rows green, 5 red up to there.** On every one of the nine no finder gives up, all 21 things, the four plots and the stable stand, and the ferry's landing is at (-56.67, -1.0, 27.99). Red is only "each on the ground, none floats":

| home land | floats |
|---|---|
| 7 | tax_notice, works_rampart |
| 42 | tax_notice, works_rampart |
| 55120011 | tax_notice, works_rampart, stocks |
| 1700000321 | works_rampart |
| 2 | works_rampart |
| 1, 918273, 1075298205, 3 | nothing |

The other grounds, run in two halves (local copies of the test with the list split). There too every finder finds its place and the ferry has its landing; what floats:

| home land | ground | floats |
|---|---|---|
| 99 | 2 | nothing |
| 512 | 2 | tax_notice, works_rampart, stocks |
| 7001 | 2 | tax_notice, works_rampart, stocks |
| 20261223 | 2 | nothing |
| 31337 | 2 | tax_notice, works_rampart |
| 1933379175 | 2 | works_rampart |
| 1 | 1 | nothing |
| 4242424 | 2 | nothing |
| 88888888 | 2 | tax_notice, works_rampart, stocks |
| 123456789 | 2 | tax_notice, works_rampart |
| 987654321 | 2 | nothing |
| 2000000011 | 2 | tax_notice, works_rampart |
| 719970635 | 2 | tax_notice, works_rampart |
| 1 | 1 | nothing |

(The first of a half without a number in the list is the rolled one; "ground 1" is the ground from before the natural slopes: nothing floats on it.) The planted row is green in both halves.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_grounded_props | - | PASS | 93 | 3.2 | 0 | 122 | 5f029402 |
| test_another_ground | - | RED (exit 1) | 349 | 3.7 | 0 | 610 | 5f029402 |
| test_kept_ground | - | PASS | 218 | 3.5 | 0 | 366 | 5f029402 |
| test_review_props_travel | - | PASS | 154 | 3.3 | 0 | 122 | 5f029402 |
| test_waystone_stones | - | PASS | 120 | 3.3 | 0 | 122 | 5f029402 |
| test_out_of_the_water | - | RED (exit 5) | 1032 | 3.3 | 0 | 122 | 5f029402 |
| test_z_belorgard_fit | - | PASS | 784 | 3.1 | 0 | 122 | 5f029402 |
| test_every_place_stands | - | TIME LIMIT | 1501 | 3.6 | 0 | - | 5f029402 |
| every_place_stands_lands_10_to_14 | - | RED (exit 1) | 1388 | 3.6 | 0 | 122 | 5f029402 |
| every_place_stands_lands_15_to_19 | - | RED (exit 1) | 1687 | 3.5 | 0 | 122 | 5f029402 |

test_another_ground, the failing lines:
```
FAIL and the same when it is opened inside another journey: 369 differ
SUMMARY 1 FAILED
```

test_out_of_the_water, the failing lines:
```
  [FAIL] OW7 :: QA's place 7, from (-76, 22) toward (-54, 43), 45 kg: held, at (-69.54, -4.27, 28.56); at ten seconds (-69.54, -4.27, 28.56): the edge lies 0.60 over the water, within his reach and yet refused
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 1 places, 0 at most
  [FAIL] OW5 :: in plate at 5, 4 at most
  [FAIL] OW6 :: in plate at 1, 0 at most
  [FAIL] OW2 :: 54 places in plate, 1 hold him, the longest 60.0 s, 41 leaps
```

test_every_place_stands, the failing lines:
```
FAIL home land 7 of ground 2: each on the ground, none floats ["tax_notice", "works_rampart"]
FAIL home land 42 of ground 2: each on the ground, none floats ["tax_notice", "works_rampart"]
FAIL home land 55120011 of ground 2: each on the ground, none floats ["tax_notice", "works_rampart", "stocks"]
FAIL home land 1700000321 of ground 2: each on the ground, none floats ["works_rampart"]
FAIL home land 2 of ground 2: each on the ground, none floats ["works_rampart"]
```

every_place_stands_lands_10_to_14, the failing lines:
```
FAIL home land 512 of ground 2: each on the ground, none floats ["tax_notice", "works_rampart", "stocks"]
FAIL home land 7001 of ground 2: each on the ground, none floats ["tax_notice", "works_rampart", "stocks"]
FAIL home land 31337 of ground 2: each on the ground, none floats ["tax_notice", "works_rampart"]
FAIL home land 1933379175 of ground 2: each on the ground, none floats ["works_rampart"]
SUMMARY 4 FAILED
```

every_place_stands_lands_15_to_19, the failing lines:
```
FAIL home land 88888888 of ground 2: each on the ground, none floats ["tax_notice", "works_rampart", "stocks"]
FAIL home land 123456789 of ground 2: each on the ground, none floats ["tax_notice", "works_rampart"]
FAIL home land 2000000011 of ground 2: each on the ground, none floats ["tax_notice", "works_rampart"]
FAIL home land 719970635 of ground 2: each on the ground, none floats ["tax_notice", "works_rampart"]
SUMMARY 4 FAILED
```
