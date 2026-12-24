# Result 1224_012534_dungeons (part, 8 to come, 01:32 UTC, by GT8)
- branch: claude/prod-ladders@4d40e5dd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| lambda_lint | 0 | 7 | 0 | 0 |
| op_lint | 0 | 157 | 0 | 0 |
| test_site_ladders | 0 | 122 | 0 | 0 |

**lambda_lint** (rc=0, 7 s)
```
6 passed in 3.84s
```

**op_lint** (rc=0, 157 s)
```
78 passed in 43.77s
```

**test_site_ladders** (rc=0, 122 s)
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

op_lint and lambda_lint: their own tests, then the check, as the gates of data_tools_ci.sh have them.

