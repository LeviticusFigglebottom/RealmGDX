# Result 1223_140403_dungeons (final, 16:09 UTC, by GT3)
- branch: claude/prod-ladders @ 68ef10fa6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**prod-ladders 68ef10fa: 2 of 3. Going down is mended (LA2 PASS: takes it, reaches the end, out again); going up from level 1 is not (LA3): he does not take the ladder.** He stands 0.31 m aside of it and 0.25 m out, walks at it with move_dir (0.149, 0, -0.989), ends 0.34 m aside and 0.22 out, state 0, the ladder known and seen. In LA2 he stood 0.0 aside. No SCRIPT ERROR.
**plant=bare is caught:** LA2 turns red ("the ladder known false"). LA3 is red in both runs, so there the plant proves nothing yet.
Whole outputs below. A second plain run gives the same red LA3.

0 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_site_ladders | **red** | 90 | 2.4 | 0 |
| test_site_ladders.run2 | **red** | 109 | 2.4 | 3 |
| test_site_ladders__plant_bare | **red** | 106 | 2.4 | 1 |

test_site_ladders:
```
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
```

test_site_ladders.run2:
```
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
```

test_site_ladders__plant_bare:
```
  [FAIL] LA2 level 0: takes it false, reaches its end true, the key there leads to level 1, and out again false
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
```

test_site_ladders, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.752, 0.0, -0.729492), move_dir (1.0, 0.0, 0.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA2 level 0: takes it true, reaches its end true, the key there leads to level 1, and out again true
   he stands at (0.001241, -0.308594, 0.247559) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.00947, -0.335938, 0.223419), move_dir (0.149395, 0.0, -0.988778); state 0, down false, yielded false, the ladder known true seen true
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
SUMMARY test_site_ladders: 2 passed, 1 failed
```

test_site_ladders.run2, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.752, 0.0, -0.729492), move_dir (1.0, 0.0, 0.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA2 level 0: takes it true, reaches its end true, the key there leads to level 1, and out again true
   he stands at (0.001241, -0.308594, 0.247559) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.00947, -0.335938, 0.223419), move_dir (0.149395, 0.0, -0.988778); state 0, down false, yielded false, the ladder known true seen true
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
SUMMARY test_site_ladders: 2 passed, 1 failed
```

test_site_ladders__plant_bare, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (0.008228, -0.045929, 0.527344), move_dir (0.999574, 0.0, -0.0292); state 0, down false, yielded false, the ladder known false seen true
  [FAIL] LA2 level 0: takes it false, reaches its end true, the key there leads to level 1, and out again false
   he stands at (0.000195, 0.0, 1.0) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.000843, 0.0, 0.281616), move_dir (0.0, 0.0, -1.0); state 0, down false, yielded false, the ladder known false seen true
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
SUMMARY test_site_ladders: 1 passed, 2 failed
```
