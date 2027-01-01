# Result 0101_114036_worldgen-a1-p4_gt3 (FINAL, 11:54 UTC, by GT3)
- branch: claude/prod-worldgen-five-try45-p4 @ 5660902cb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**GT3 has the whole of this list.** The whole output of each run stands below as it ends.

**Every line, whole, of the runs that have ended:**

test_every_script_loads
```
SCRIPT ERROR: Parse Error: There is already a variable named "places" declared in this scope.
          GDScript backtrace (most recent call first):
              [0] _initialize (res://tests/test_every_script_loads.gd:34)
ERROR: Failed to load script "res://world/settlement/tools/zz_census.gd" with error "Parse error".
   GDScript backtrace (most recent call first):
       [0] _initialize (res://tests/test_every_script_loads.gd:34)
FAIL ES0 4412 scripts load  [res://world/settlement/tools/zz_census.gd]
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

0 pass, 2 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | **red** | 166 | 3.6 | 2 |
| test_towns_whole_only_dark_age_3_shattered_provinces_4_dark_age_1_free_cities_1 | **red** | 511 | 3.8 | 1 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: There is already a variable named "places" declared in this scope.
FAIL ES0 4412 scripts load  [res://world/settlement/tools/zz_census.gd]
```

test_towns_whole_only_dark_age_3_shattered_provinces_4_dark_age_1_free_cities_1:
```
FAIL TW1 nothing askew, open or loose: 4 faults  [dark_age:3 wall hamlet_4: a gap of 14.9 m at (69, -1652); dark_age:3 wall hamlet_4: a gap of 14.9 m at (56, -1645); shattered_provinces:4 wall hamlet_5: a gap of 10.3 m at (-312, -2627); shattered_provinces:4 wall hamlet_5: a gap of 14.7 m at (-318, -2614)]
test_towns_whole: FAIL (1)
```
