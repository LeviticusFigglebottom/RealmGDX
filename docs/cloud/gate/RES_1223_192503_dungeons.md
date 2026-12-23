# Result 1223_192503_dungeons (final, 19:52 UTC, by GT8)
- branch: claude/prod-ladders@0b08a929; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| ladders | 0 | 136 | 0 | 0 |
| ladders_plant_bare | 1 | 158 | 0 | 0 |

**ladders** (rc=0, 136 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.752, 0.0, -0.729492), move_dir (1.0, 0.0, 0.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA2 level 0: takes it true, reaches its end true, the key there leads to level 1, and out again true
   he stands at (0.000195, 0.0, 1.700012) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.009482, 0.128906, 0.792145), move_dir (-0.059244, 0.0, -0.998244); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA3 level 1: takes it true, reaches its end true, the key there leads to level 0
  [PASS] LA4 dropped a metre before it he stands at (0.000195, 0.0, 1.0) (up, aside, out), stays there true, takes it after true
   he stands at (2.750196, 0.0, -0.900024) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.750196, -0.00293, -0.434326), move_dir (0.000379, 0.0, 1.0); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA5 level 1: takes it true, reaches its end true, the key there leads to level 0, and out again true
   he stands at (0.000195, 0.0, 1.700195) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.008762, 0.219666, 0.756836), move_dir (-0.995156, 0.0, 0.09831); state 0, down false, yielded false, the ladder known true seen true
  [PASS] LA6 level 0: takes it true, reaches its end true, the key there leads to level 1
SUMMARY test_site_ladders: 6 passed, 0 failed
```

**ladders_plant_bare** (rc=1, 158 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (0.008228, -0.045929, 0.527344), move_dir (0.999574, 0.0, -0.0292); state 0, down false, yielded false, the ladder known false seen true
  [FAIL] LA2 level 0: takes it false, reaches its end true, the key there leads to level 1, and out again false
   he stands at (0.000195, 0.0, 1.700012) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.000939, 0.163086, 0.286072), move_dir (-0.102285, 0.0, -0.994755); state 0, down false, yielded false, the ladder known false seen true
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
   he stands at (2.750196, 0.0, -0.900024) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (0.000934, -0.085938, 0.52771), move_dir (0.054577, 0.0, 0.99851); state 0, down false, yielded false, the ladder known false seen true
  [FAIL] LA5 level 1: takes it false, reaches its end true, the key there leads to level 0, and out again false
   he stands at (0.000195, 0.0, 1.700195) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.000947, 0.041016, 0.285156), move_dir (-0.999665, 0.0, 0.025869); state 0, down false, yielded false, the ladder known false seen true
  [FAIL] LA6 level 0: takes it false, reaches its end false, the key there leads to level 1
SUMMARY test_site_ladders: 1 passed, 4 failed
```

Run on claude/prod-ladders 0b08a929, as the text asks.

**6 of 6 green, up and down, the Widow's Light too.** A tower counts its levels upward, so the way down from level 1 leads to level 0, as it should: LA5 and LA6 of b3aa7e76 were the test's, not the game's.
`--plant=bare`: LA2, LA3, LA5 and LA6 red, as asked. Final.


