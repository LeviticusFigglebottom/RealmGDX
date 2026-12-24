# Result 1224_181952_dungeons (part, 2 to come, 18:32 UTC, by GT8)
- branch: claude/prod-hands-torch@a7a073fd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| signal_fit | 0 | 85 | 0 | 0 |
| test_every_script_loads | 0 | 219 | 0 | 0 |
| test_torch_at_brazier | 0 | 218 | 0 | 1 |

**signal_fit** (rc=0, 85 s)
```
62 passed in 4.87s
```

**test_every_script_loads** (rc=0, 219 s)
```
```

**test_torch_at_brazier** (rc=0, 218 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Fenunmere" at (-320, -520): timber, green round timber_yard, 8 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (640, -260): grain, street round green, 20 buildings, clanfolk, birch_hills
region settlement hamlet_3 "Belofell" at (100, -720): fish, cross round well_square, 20 buildings, clanfolk, mixed_forest
  [PASS] TB1 nothing in the hand: the use key lights it -- [@interact] Strike a light to it
  [PASS] TB2 planted: a blade with no torch burning lights nothing -- swung true
  [PASS] TB3 the torch lit by its key: he lights it from the torch -- torch true, [@interact] Light it from your torch
  [PASS] TB4 with the torch burning his swing lights it -- swung true
  [PASS] TB5 the torch put out: the old words, and his swing lights nothing -- [@interact] Strike a light to it
SUMMARY: 5/5 PASS, 0 FAIL
WARNING: 300 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

