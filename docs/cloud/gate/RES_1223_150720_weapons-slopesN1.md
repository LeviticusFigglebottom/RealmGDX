# Result 1223_150720_weapons-slopesN1 (final, 15:34 UTC, by GT8)
- branch: claude/prod-slopes-keep@dc2e9abb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_another_ground | 0 | 469 | 0 | 1 |
| test_every_script_loads | 0 | 258 | 0 | 0 |
| test_home_land | 0 | 1061 | 0 | 1 |
| test_kept_ground | 0 | 284 | 0 | 1 |
| test_out_of_the_water | 2 | 1117 | 0 | 1 |

**test_another_ground** (rc=0, 469 s)
```
SUMMARY PASS
```

**test_every_script_loads** (rc=0, 258 s)
```
```

**test_home_land** (rc=0, 1061 s)
```
SUMMARY PASS
```

**test_kept_ground** (rc=0, 284 s)
```
SUMMARY PASS
```

**test_out_of_the_water** (rc=2, 1117 s)
```
  [FAIL] OW5 :: in plate at 5, 4 at most
  [FAIL] OW2 :: 54 places in plate, 1 hold him, the longest 60.0 s, 42 leaps
(tail)
     LOW LEDGE (-131.6, 240.6) to (-130.1, 240.6), 0 kg, dry after ten seconds but no further that way: at (-130.38, -1.25, 240.6), 0.35 over the water
  [PASS] OW6 :: planted: a ledge 0.35 m over the water before that wall is told as a low ledge
  [FAIL] OW2 :: 54 places in plate, 1 hold him, the longest 60.0 s, 42 leaps
  [PASS] OW3 :: the reliquary's basin at (8174.2, 0.8, -18.8), 0 kg: out after 1.4 s, 1 leaps, at (8173.79, 1.51, -15.11), the water 1.42
  [PASS] OW3 :: the reliquary's basin at (8174.2, 0.8, -18.8), 45 kg: out after 1.4 s, 1 leaps, at (8173.79, 1.51, -15.08), the water 1.42
OUT OF THE WATER: 2 FAILED
WARNING: 122 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_another_ground: green;** what f81463df lost when a journey was opened inside another one (the sellswords' camp) is mended. test_every_script_loads green. test_kept_ground was killed by the kernel for memory beside three others (rc 137, no verdict) and runs again almost alone.


