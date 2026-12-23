# Result 1223_120502_dungeons (final, 12:15 UTC, by GT8)
- branch: claude/prod-ladders@0041a4d9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| build_sewer | 0 | 129 | 0 | 0 |
| ladders | 1 | 186 | 0 | 0 |
| ladders_plant_bare | 1 | 154 | 0 | 0 |

**build_sewer** (rc=0, 129 s)
```
SUMMARY: 4/4 PASS, 0 FAIL
```

**ladders** (rc=1, 186 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [FAIL] LA1 12 ladders; ["1/2 not free at (1117, 60, 760)", "2/2 not free at (75, 60, 52)"]
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.752, 0.0, -0.729492), move_dir (1.0, 0.0, 0.0)
  [PASS] LA2 level 0: takes it true, reaches its end true, the key there leads to level 1, and out again true
   he stands at (0.00843, -0.366211, 0.246826) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.001028, -0.418945, 0.221588), move_dir (0.185313, 0.0, -0.98268)
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
SUMMARY test_site_ladders: 1 passed, 2 failed
```

**ladders_plant_bare** (rc=1, 154 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [FAIL] LA1 12 ladders; ["1/2 not free at (1117, 60, 760)", "2/2 not free at (75, 60, 52)"]
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (0.008228, -0.045929, 0.527344), move_dir (0.999574, 0.0, -0.0292)
  [FAIL] LA2 level 0: takes it false, reaches its end true, the key there leads to level 1, and out again false
   he stands at (0.031631, -0.608398, 1.007477) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.000939, -0.564453, 0.222351), move_dir (0.246173, 0.0, -0.969226)
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
SUMMARY test_site_ladders: 0 passed, 3 failed
```

**The down ladder works now: LA2 is green** (taken, climbed to its end, out again), and the missing rungs are gone; the hero moves. With `--plant=bare` LA2 goes red, so the plant is caught there.

Still red: **LA1** "not free" in front of two of the twelve, 1/2 at (1117, 60, 760) and 2/2 at (75, 60, 52); **LA3** he does not take the ladder that leads up: walking at it he stops 0.22 m out from it, 0.42 m to the side of its middle (out 0.2216, aside -0.4189), on the floor. So he stands against something beside it, maybe the same that LA1 finds not free (not traced).


