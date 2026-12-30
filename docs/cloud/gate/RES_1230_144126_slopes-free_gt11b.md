# Result 1230_144126_slopes-free_gt11b (whole, 16:10 UTC, by GT11's second session)
- branch: claude/prod-slopes-falls @ ccd6ee2101; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **2 pass, 2 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 14:42 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_house_back | ccd6ee2101 | pass | 43 | 3.3 | 0 | 0 | 2 |
| test_falls_rim | ccd6ee2101 | pass | 119 | 4.3 | 0 | 0 | 2 |
| test_falls_footing | ccd6ee2101 | RED | 747 | 4.9 | 0 | 1 | 2 |
| test_falls_footing (run 2, beside 1) | ccd6ee2101 | RED | 753 | 5.1 | 0 | 1 | 1 |
| test_plant_bodies | ccd6ee2101 | RED | 693 | 3.1 | 0 | 0 | 2 |

### test_falls_footing, run 1: RED (exit 1)
```
FAIL FF1 2 of 62800 places round the falls hold a man [(-69.0, 11.21971, -174.5), (-66.5, 2.377387, -163.75)] (35 looked into); planted, a pit: 9 of 9
test_falls_footing: 1 FAILED
--- last lines
ok   FF3 2370 places on the rock itself; planted, its body gone: 0
test_falls_footing: 1 FAILED
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### test_falls_footing, run 2: RED (exit 1)
```
FAIL FF1 2 of 62800 places round the falls hold a man [(-69.0, 11.21971, -174.5), (-66.5, 2.377387, -163.75)] (35 looked into); planted, a pit: 9 of 9
test_falls_footing: 1 FAILED
--- last lines
ok   FF3 2370 places on the rock itself; planted, its body gone: 0
test_falls_footing: 1 FAILED
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### test_plant_bodies, run 1: RED (exit 1)
```
FAIL PB6 planted: one shut in is seen to be held (5)
PLANT BODIES FAIL, 1 fails
--- last lines
ok   PB7 of 96 walks at a prickly pear, each turned another way, 0 end held fast
ok   PB7 planted: without the finer margin 3 do
FAIL PB6 planted: one shut in is seen to be held (5)
PLANT BODIES FAIL, 1 fails
```

test_plant_bodies PB6 planted: the test's own, on GT3's list; not repeated.
