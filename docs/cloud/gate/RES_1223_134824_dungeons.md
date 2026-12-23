# Result 1223_134824_dungeons (part, 1 to come, 13:58 UTC, by GT8)
- branch: claude/prod-ladders@bc7332b0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| build_sewer_fey_hollow | 0 | 215 | 0 | 0 |
| ladders | 1 | 176 | 0 | 0 |
| ladders_plant_bare | 1 | 142 | 0 | 0 |

**build_sewer_fey_hollow** (rc=0, 215 s)
```
SUMMARY: 8/8 PASS, 0 FAIL
```

**ladders** (rc=1, 176 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (2.752, 0.0, -0.729492), move_dir (1.0, 0.0, 0.0)
  [PASS] LA2 level 0: takes it true, reaches its end true, the key there leads to level 1, and out again true
   he stands at (0.001241, -0.308594, 0.247559) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.00947, -0.335938, 0.223419), move_dir (0.149395, 0.0, -0.988778)
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
SUMMARY test_site_ladders: 2 passed, 1 failed
```

**ladders_plant_bare** (rc=1, 142 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] LA1 12 ladders; []
   he stands at (2.752, 0.0, -0.900391) of the ladder (up, aside, out), on the floor: true, high 2.75, top_out true
   after walking at it: (0.008228, -0.045929, 0.527344), move_dir (0.999574, 0.0, -0.0292)
  [FAIL] LA2 level 0: takes it false, reaches its end true, the key there leads to level 1, and out again false
   he stands at (0.000195, 0.0, 1.0) of the ladder (up, aside, out), on the floor: true, high 5.62, top_out false
   after walking at it: (0.000896, 0.0, 0.281616), move_dir (0.0, 0.0, -1.0)
  [FAIL] LA3 level 1: takes it false, reaches its end false, the key there leads to level 0
SUMMARY test_site_ladders: 1 passed, 2 failed
```

Run on claude/prod-ladders bc7332b0, as the text asks (the header names another branch). test_site_dungeon_builder and test_site_dungeon_walk do not exist there; test_site_dungeon_build of the two kinds with ladders (sewer, fey_hollow) builds and walks, and runs in their place. Added: `--plant=bare`.


