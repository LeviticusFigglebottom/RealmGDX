# Result 1224_181952_dungeons (part, 1 to come, 20:58 UTC, by GT8)
- branch: claude/prod-hands-torch@a7a073fd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| again_quiet_test_site_puzzles | PASS | 0 | 127 | 0 | 0 |
| byhand_pure | PASS | 0 | 681 | 0 | 0 |
| signal_fit | PASS | 0 | 85 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 219 | 0 | 0 |
| test_site_puzzles | **FAIL** | 1 | 194 | 0 | 0 |
| test_torch_at_brazier | PASS | 0 | 218 | 0 | 1 |
| toolchain | PASS | 0 | 51 | 0 | 0 |

**again_quiet_test_site_puzzles** (rc=0, 127 s)
```
  [PASS] [T1] runtime under 90 s -- 64628 ms
=== 25 passed, 0 failed ===
```

**byhand_pure** (rc=0, 681 s)
```
PASS lines: 23
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 23/23 PASS, 0 FAIL
```

**signal_fit** (rc=0, 85 s)
```
62 passed in 4.87s
```

**test_every_script_loads** (rc=0, 219 s)
```
```

**test_site_puzzles** (rc=1, 194 s)
```
  [FAIL] [T1] runtime under 90 s -- 97951 ms
=== 24 passed, 1 failed ===
(tail)
  [PASS] [F2] planted: a clue behind its own puzzle is rejected (the honest one passes) -- L0R03 behind L0R02: ["CLUE_BEHIND_PUZZLE:t_seal:L0R03"]
  [PASS] [F3] planted: a main-way puzzle without another way is rejected -- ["SPINE_NO_ALT:t_plates"]
  [PASS] [F4] planted: a puzzle whose only skips need an item is rejected -- ["NO_SKIP:t_beam"]
  [PASS] [S12] 3320 throws of 12 models: each starts unsolved and has a way -- []
  [PASS] [F12] planted: two linked rings, one of them moved alone, are rejected (167 of the throws would be so) -- ["NO_LOGIC_WAY:t_dials"]
  sample: The ancestors' niches | grade 2 | room L1R01 | clue in L0R00: An inscription: 'Seorric, child of Eachann, laid beside the one who bore them.' | clue in L0R04: An inscription: 'Ciaread, child of Somhairle, laid beside the one who bore them.' | clue in L0R04: An inscription: 'Eachann, child 
  [FAIL] [T1] runtime under 90 s -- 97951 ms
=== 24 passed, 1 failed ===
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

**toolchain** (rc=0, 51 s)
```
```

test_site_puzzles: the one red row of the first run is T1, its own runtime limit (97951 ms against 90000) with three other suites beside it on 4 cores. **Nearly alone (again_quiet) it is green, 64628 ms: load, not the branch.** So all of the request is green.

