# Result 1223_115202_dungeons (final, 12:00 UTC, by GT8)
- branch: claude/prod-ladders@fc5ff836; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| again_line_climb | 1 | 49 | 0 | 0 |
| again_line_climb_fixed60 | 1 | 4 | 0 | 0 |
| build_fey_hollow | 0 | 140 | 0 | 0 |
| build_sewer | 0 | 114 | 0 | 0 |
| ladders | 1 | 205 | 0 | 0 |
| ladders_plant_bare | 1 | 168 | 0 | 0 |
| line_climb | 1 | 74 | 0 | 0 |

**again_line_climb** (rc=1, 49 s)
```
  [FAIL] LC5 :: he hangs there with the stick let go (2.23, 2.43)
LINE CLIMB: FAIL (16 of 17)
(tail)
  [PASS] LC8 :: set down beside it in the air he has it (2.07)
  [PASS] LC6 :: the rope: 2.24 m up, wind 100 to 81
  [PASS] LC6 :: without wind he goes up no more: 2.24, then 1.81
  [PASS] LC7 :: cut under him he stays (true), cut over him he falls (0.00)
  [PASS] LC7 :: burned through at 5.00 m; kept: 5.00
  [PASS] LC9 :: a floor over it: he stops at 1.38
  [PASS] LC10 :: planted, without the rule he is at 0.00
LINE CLIMB: FAIL (16 of 17)
```

**again_line_climb_fixed60** (rc=1, 4 s)
```
  [FAIL] LC5 :: he hangs there with the stick let go (2.23, 2.43)
LINE CLIMB: FAIL (16 of 17)
(tail)
  [PASS] LC8 :: set down beside it in the air he has it (2.07)
  [PASS] LC6 :: the rope: 2.24 m up, wind 100 to 81
  [PASS] LC6 :: without wind he goes up no more: 2.24, then 1.81
  [PASS] LC7 :: cut under him he stays (true), cut over him he falls (0.00)
  [PASS] LC7 :: burned through at 5.00 m; kept: 5.00
  [PASS] LC9 :: a floor over it: he stops at 1.38
  [PASS] LC10 :: planted, without the rule he is at 0.00
LINE CLIMB: FAIL (16 of 17)
```

**build_fey_hollow** (rc=0, 140 s)
```
SUMMARY: 4/4 PASS, 0 FAIL
```

**build_sewer** (rc=0, 114 s)
```
SUMMARY: 4/4 PASS, 0 FAIL
```

**ladders** (rc=1, 205 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [FAIL] LA1 12 ladders; ["0/1 a rung missing at (364, 52, 53)", "0/2 a rung missing at (682, 52, 166)", "1/1 a rung missing at (46, 52, 82)", "1/2 a rung missing at (1117, 52, 759)", "2/1 a rung missing at (880, 52, 449)", "2/2 a rung missing at (75, 52, 51)"]
   he stands at (2.85, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: false, high 2.75, top_out true
   after walking at it: (2.85, 0.0, -0.900391), move_dir (1.0, 0.0, 0.0)
  [FAIL] LA2 level 0: takes it false, reaches its end false, the key there leads to level 1, and out again false
   he stands at (0.1, 0.0, 1.0) of the ladder (up, aside, out), on the floor: false, high 5.62, top_out false
   after walking at it: (0.1, 0.0, 1.0), move_dir (0.0, 0.0, -1.0)
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
SUMMARY test_site_ladders: 0 passed, 3 failed
```

**ladders_plant_bare** (rc=1, 168 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [FAIL] LA1 12 ladders; ["0/1 a rung missing at (364, 52, 53)", "0/2 a rung missing at (682, 52, 166)", "1/1 a rung missing at (46, 52, 82)", "1/2 a rung missing at (1117, 52, 759)", "2/1 a rung missing at (880, 52, 449)", "2/2 a rung missing at (75, 52, 51)"]
   he stands at (2.85, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: false, high 2.75, top_out true
   after walking at it: (2.85, 0.0, -0.900391), move_dir (1.0, 0.0, 0.0)
  [FAIL] LA2 level 0: takes it false, reaches its end false, the key there leads to level 1, and out again false
   he stands at (0.1, 0.0, 1.0) of the ladder (up, aside, out), on the floor: false, high 5.62, top_out false
   after walking at it: (0.1, 0.0, 1.0), move_dir (0.0, 0.0, -1.0)
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
SUMMARY test_site_ladders: 0 passed, 3 failed
```

**line_climb** (rc=1, 74 s)
```
  [FAIL] LC5 :: he hangs there with the stick let go (2.23, 2.43)
LINE CLIMB: FAIL (16 of 17)
(tail)
  [PASS] LC8 :: set down beside it in the air he has it (2.07)
  [PASS] LC6 :: the rope: 2.24 m up, wind 100 to 81
  [PASS] LC6 :: without wind he goes up no more: 2.24, then 1.81
  [PASS] LC7 :: cut under him he stays (true), cut over him he falls (0.00)
  [PASS] LC7 :: burned through at 5.00 m; kept: 5.00
  [PASS] LC9 :: a floor over it: he stops at 1.38
  [PASS] LC10 :: planted, without the rule he is at 0.00
LINE CLIMB: FAIL (16 of 17)
```

**LA1 is red in both runs** (first lines out): one rung is missing in each of the six shafts, always at y 52, that is where the shaft leaves its level.

**test_line_climb LC5** (one check of 17): with the stick let go he goes on from 2.23 to 2.43 m, and the check allows less than 0.2 m. That is at the edge of the bound, not a slide. All three runs give the same two numbers (one at `--fixed-fps 60`), so it is the branch and not the load. claude/one 022f03905 has no such suite, so there is no base to compare with; it came with claude/prod-motion-swim 382f325d0.

**LA2 and LA3 are red in the plain run as well, on the same lines as with `--plant=bare`,** so the plant proves nothing yet. In both runs the body does not move at all: "he stands at" and "after walking at it" are the same to the last digit, though move_dir is set, and "on the floor: false" with no fall either. That looks like a body that is not being stepped in this test (or held fast), rather than a ladder he fails to take. Seen in the output only, not traced further.


