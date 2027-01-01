# Result 0101_114037_worldgen-a2-p4_gt3 (FINAL, 11:55 UTC, by GT3)
- branch: claude/prod-worldgen-five-try45-p4 @ 5660902cb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**census: zz_census.gd does not load on 5660902cb9**: `Parse Error: There is already a variable named "places" declared in this scope`, zz_census.gd:23, so neither count ran and test_every_script_loads is red in ES0 by the same file (4412 scripts load besides).

**Every line, whole, of the runs that have ended:**

census_scan
```
SCRIPT ERROR: Parse Error: There is already a variable named "places" declared in this scope.
ERROR: Failed to load script "res://world/settlement/tools/zz_census.gd" with error "Parse error".
```

census_two
```
SCRIPT ERROR: Parse Error: There is already a variable named "places" declared in this scope.
ERROR: Failed to load script "res://world/settlement/tools/zz_census.gd" with error "Parse error".
```

0 pass, 2 not; SCRIPT ERROR lines 2; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| census_scan | **red** | 2 | 0 | 2 |
| census_two | **red** | 2 | 0 | 2 |

census_scan:
```
SCRIPT ERROR: Parse Error: There is already a variable named "places" declared in this scope.
```

census_two:
```
SCRIPT ERROR: Parse Error: There is already a variable named "places" declared in this scope.
```
