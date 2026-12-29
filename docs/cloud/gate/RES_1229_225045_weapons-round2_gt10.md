# Result 1229_225045_weapons-round2_gt10 (part, 5 to come, by GT10)
- branch: claude/prod-weapons-round2-1229 @ 13c50cfa; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 5 red, 5 to come**; SCRIPT ERROR lines: 7; leak or orphan lines: 1

1 name(s) not on the branch, not run.

**Taken by GT10, 23:39 UTC: all seven suites.** A red runs once more, then on 86ae59887d.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_wind_mercy_lock [--fixed-fps 60] | 13c50cfa | **FAIL** rc=1 | 66 | 3.2 | 0 |
| test_throwing [--fixed-fps 60] | 13c50cfa | pass | 148 | 4.6 | 0 |
| test_fix_defeat | 13c50cfa | **FAIL** rc=1 | 2 | 0.0 | 2 |
| test_defeat_frame | 13c50cfa | **FAIL** rc=1 | 233 | 4.8 | 0 |
| test_every_script_loads | 13c50cfa | **FAIL** rc=1 | 108 | 3.2 | 5 |
| test_wind_mercy_lock (once more) [--fixed-fps 60] | 13c50cfa | **FAIL** rc=1 | 72 | 3.2 | 0 |
| test_wind_mercy_lock (base) | 86ae5988 | **NOT RUN** | 0 |  | 0 |

**test_wind_mercy_lock [--fixed-fps 60]** @ 13c50cfa (rc=1, 66 s)
```
  FAIL MD8: tp, fell (0.0, 0.0, -1.0), a table between, its edge, 0.8 m off: 2 of 3 cuts on him ["MISS may true, blade within 0.02, he stands 0.51 off", "on may true, blade within 0.18, he stands 0.57 off"]
  FAIL MD8: tp, fell (0.0, 0.0, -1.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.22, he stands 1.26 off"]
  FAIL MD8: tp, fell (-1.0, 0.0, 0.0), a table between, its edge, 0.8 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.27, he stands 1.41 off", "MISS may true, blade within 0.26, he stands 1.41 off", "MISS may true, blade within 0.27, he stands 1.41 off"]
  FAIL MD8: tp, fell (-1.0, 0.0, 0.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.26, he stands 1.35 off"]
  FAIL MD8: fp, fell (0.0, 0.0, -1.0), a table between, its edge, 0.8 m off: 2 of 3 cuts on him ["MISS may true, blade within 0.02, he stands 0.51 off", "on may true, blade within 0.10, he stands 0.57 off"]
  FAIL MD8: fp, fell (0.0, 0.0, -1.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.22, he stands 1.26 off"]
  FAIL MD8: fp, fell (-1.0, 0.0, 0.0), a table left, 1.2 m off: 2 of 3 cuts on him ["on may true, blade within 0.46, he stands 1.63 off", "on may true, blade within 0.46, he stands 1.63 off", "MISS may true, blade within 0.46, he stands 1.63 off"]
  FAIL MD8: fp, fell (-1.0, 0.0, 0.0), a table between, its edge, 0.8 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.26, he stands 1.41 off", "MISS may true, blade within 0.26, he stands 1.41 off", "MISS may true, blade within 0.27, he stands 1.41 off"]
  FAIL MD8: fp, fell (-1.0, 0.0, 0.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.26, he stands 1.35 off"]
WIND MERCY LOCK: 91 checks, 9 failed
```

**test_fix_defeat** @ 13c50cfa (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
```

**test_defeat_frame** @ 13c50cfa (rc=1, 233 s)
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 121 ms, clock 245 ms, an hour's step 4.1 ms]
```

**test_every_script_loads** @ 13c50cfa (rc=1, 108 s)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/life/test_fix_defeat.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/life/test_fix_defeat.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/life/test_fix_defeat.gd".
FAIL ES0 3669 scripts load  [res://tests/life/test_fix_defeat.gd, res://tests/life/test_life_captive.gd, res://tests/life/test_life_dungeon_defeat.gd, res://tests/life/test_life_permadeath.gd]
```

**test_wind_mercy_lock (once more) [--fixed-fps 60]** @ 13c50cfa (rc=1, 72 s)
```
  FAIL MD8: tp, fell (0.0, 0.0, -1.0), a table between, its edge, 0.8 m off: 2 of 3 cuts on him ["MISS may true, blade within 0.02, he stands 0.51 off", "on may true, blade within 0.18, he stands 0.57 off"]
  FAIL MD8: tp, fell (0.0, 0.0, -1.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.22, he stands 1.26 off"]
  FAIL MD8: tp, fell (-1.0, 0.0, 0.0), a table between, its edge, 0.8 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.27, he stands 1.41 off", "MISS may true, blade within 0.26, he stands 1.41 off", "MISS may true, blade within 0.27, he stands 1.41 off"]
  FAIL MD8: tp, fell (-1.0, 0.0, 0.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.26, he stands 1.35 off"]
  FAIL MD8: fp, fell (0.0, 0.0, -1.0), a table between, its edge, 0.8 m off: 2 of 3 cuts on him ["MISS may true, blade within 0.02, he stands 0.51 off", "on may true, blade within 0.10, he stands 0.57 off"]
  FAIL MD8: fp, fell (0.0, 0.0, -1.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.20, he stands 1.26 off", "MISS may true, blade within 0.22, he stands 1.26 off"]
  FAIL MD8: fp, fell (-1.0, 0.0, 0.0), a table left, 1.2 m off: 2 of 3 cuts on him ["on may true, blade within 0.46, he stands 1.63 off", "on may true, blade within 0.46, he stands 1.63 off", "MISS may true, blade within 0.46, he stands 1.63 off"]
  FAIL MD8: fp, fell (-1.0, 0.0, 0.0), a table between, its edge, 0.8 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.26, he stands 1.41 off", "MISS may true, blade within 0.26, he stands 1.41 off", "MISS may true, blade within 0.27, he stands 1.41 off"]
  FAIL MD8: fp, fell (-1.0, 0.0, 0.0), a table between, its edge, 1.2 m off: 0 of 3 cuts on him ["MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.25, he stands 1.35 off", "MISS may true, blade within 0.26, he stands 1.35 off"]
WIND MERCY LOCK: 91 checks, 9 failed
```

**test_wind_mercy_lock (base)** @ 86ae5988 (rc=-2, 0 s)
```
no such suite on this commit
```
