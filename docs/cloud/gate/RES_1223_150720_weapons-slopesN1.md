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

**4 of 5 green.** test_another_ground: what f81463df lost when a journey was opened inside another one (the sellswords' camp) is mended. test_kept_ground was killed for memory in a first run beside three others and is green in this one, with two beside. test_home_land and test_every_script_loads green.

**test_out_of_the_water: 2 red, down from 4.** OW6 (the low ledges) is mended. Left, both in plate:
- OW2: one place still holds him for 60 s: (-64.4, 31.9) to (-61.7, 32.6), by the ferry's jetty, he ends at (-69.2, -4.0, 31.2) against a wall, on the bottom (0 leaps). The bank there is 0.40 under the water's level at first, then 0.60 to 0.99 over it.
- OW5: the shore refuses him for ten seconds at 5 places, 4 allowed.


