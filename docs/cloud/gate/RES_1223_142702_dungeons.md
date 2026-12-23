# Result 1223_142702_dungeons (part, 1 to come, 14:34 UTC, by GT8)
- branch: claude/prod-ladders@24682fd3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| ladders | 1 | 161 | 0 | 0 |
| ladders_owed | 1 | 113 | 0 | 0 |
| ladders_plantbare | 1 | 125 | 0 | 0 |

**ladders** (rc=1, 161 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.752, 0.0, -0.729492), move_dir (1.0, 0.0, 0.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA2 level 0: takes it true, reaches its end true, the key there leads to level 1, and out again true
   he stands at (0.008549, -0.533203, 0.228271) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.000922, -0.333984, 0.223297), move_dir (0.214165, 0.0, -0.976797); state 0, down false, yielded false, the ladder known true seen true
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
  [PASS] LA4 dropped a metre before it he stands at (0.000195, 0.0, 1.0) (up, aside, out), stays there true, takes it after true
SUMMARY test_site_ladders: 2 passed, 1 failed
```

**ladders_owed** (rc=1, 113 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.752, 0.0, -0.729492), move_dir (1.0, 0.0, 0.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA2 level 0: takes it true, reaches its end true, the key there leads to level 1, and out again true
   he stands at (0.008549, -0.533203, 0.228271) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.000922, -0.333984, 0.223297), move_dir (0.214165, 0.0, -0.976797); state 0, down false, yielded false, the ladder known true seen true
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
  [PASS] LA4 dropped a metre before it he stands at (0.000195, 0.0, 1.0) (up, aside, out), stays there true, takes it after true
SUMMARY test_site_ladders: 3 passed, 1 failed
```

**ladders_plantbare** (rc=1, 125 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (0.008228, -0.045929, 0.527344), move_dir (0.999574, 0.0, -0.0292); state 0, down false, yielded false, the ladder known false seen true
  [FAIL] LA2 level 0: takes it false, reaches its end true, the key there leads to level 1, and out again false
   he stands at (0.000195, 0.0, 1.700012) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.000939, 0.163086, 0.286072), move_dir (-0.102285, 0.0, -0.994755); state 0, down false, yielded false, the ladder known false seen true
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
SUMMARY test_site_ladders: 1 passed, 2 failed
```

Run on claude/prod-ladders 24682fd3, as the text asks.

LA1, LA2 green; LA3 still red; **LA4, expected red with --owed, is green** (dropped a metre before it he stays there and takes it after). `--plant=bare`: LA2 red as asked. A copy of the test with more prints runs next (trace_of_LA3) to see what keeps him off in LA3.


