# Result 1225_180555_weapons_gt8 (final, 18:50 UTC, by GT8)
- branch: claude/prod-weapons-probe@e4be2fe9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_feather_film | PASS | 0 | 296 | 0 | 1 |

**test_feather_film** (rc=0, 296 s)
```
  [FAIL] numbers only: FEATHER weak 20 m: carried 0.00 m, on the screen by (0.0, 0.0), seen false
  [FAIL] numbers only: FEATHER weak 20 m: carried 2.06 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 40 m: carried 1.98 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 40 m: carried 2.07 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 70 m: carried 1.97 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 70 m: carried 2.06 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 20 m: carried 7.91 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 20 m: carried 8.26 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 40 m: carried 7.94 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 40 m: carried 8.27 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 70 m: carried 7.91 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 70 m: carried 8.23 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 20 m: carried 1.97 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 40 m: carried 1.98 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 70 m: carried 1.97 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 20 m: carried 7.91 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 40 m: carried 7.94 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 70 m: carried 7.91 m, on the screen by (0.0, 0.0), seen true
```

**Taken by GT8, 18:10 UTC: test_feather_film.** What is not named here is not mine.

**The lines it prints, all of them "numbers only", so FAIL is no verdict here:**
```
  [FAIL] numbers only: FEATHER weak 20 m: carried 0.00 m, on the screen by (0.0, 0.0), seen false
  [FAIL] numbers only: FEATHER weak 20 m: carried 2.06 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 40 m: carried 1.98 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 40 m: carried 2.07 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 70 m: carried 1.97 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 70 m: carried 2.06 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 20 m: carried 7.91 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 20 m: carried 8.26 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 40 m: carried 7.94 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 40 m: carried 8.27 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 70 m: carried 7.91 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 70 m: carried 8.23 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 20 m: carried 1.97 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 40 m: carried 1.98 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER weak 70 m: carried 1.97 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 20 m: carried 7.91 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 40 m: carried 7.94 m, on the screen by (0.0, 0.0), seen true
  [FAIL] numbers only: FEATHER strong 70 m: carried 7.91 m, on the screen by (0.0, 0.0), seen true
```

