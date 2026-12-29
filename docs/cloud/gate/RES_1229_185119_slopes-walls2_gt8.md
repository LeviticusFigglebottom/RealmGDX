# Result 1229_185119_slopes-walls2_gt8 (final, 29 December 19:03 UTC, by GT8)
- branch: claude/prod-slopes-r29@4498dd1c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

Taken whole by GT8, 18:53 UTC.

test_rock_in_country: one row red, RC1: 1 corner of 7569 is out of any block's reach (1.02 m over the ground at the most). The other rows are green, 0 SCRIPT ERROR (40,328 on 4e03d2bd, 1229_183415, are gone).

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 158 | 0 | 0 |
| test_nature | PASS | 0 | 150 | 0 | 0 |
| test_rock_body | PASS | 0 | 44 | 0 | 0 |
| test_rock_in_country | **FAIL** | 1 | 252 | 0 | 1 |

**test_every_script_loads** (rc=0, 158 s)
```
```

**test_nature** (rc=0, 150 s)
```
FAILS 0
```

**test_rock_body** (rc=0, 44 s)
```
```

**test_rock_in_country** (rc=1, 252 s)
```
FAIL RC1 7569 corners of beds within 60 m of the hill, 1 where no block can reach (1.02 m over the ground at the most, 3.66 m under it); planted, twice as high: 7569
test_rock_in_country: 1 FAILED
WARNING: 2829 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
ValleyWorld arrival: Actor1001 held at (188.26, 6.33, 398.08) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (188.26, 6.33, 398.08) after 7.0 s
ok   RC3 on ground 3 the hill stands and has 0 squares of beds
test_rock_in_country: 1 FAILED
WARNING: 2829 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
