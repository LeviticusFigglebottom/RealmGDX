# Result 1230_113653_slopes-falls-look2_gt11b (whole, 13:01 UTC, by GT11's second session)
- branch: claude/prod-slopes-falls @ 2d1d54e485; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **2 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 11:37 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_valley_ground | 2d1d54e485 | pass | 173 | 3.1 | 0 | 0 | 2 |
| test_falls_rim | 2d1d54e485 | pass | 137 | 4.3 | 0 | 0 | 2 |
| test_falls_footing | 2d1d54e485 | RED | 468 | 4.8 | 0 | 1 | 2 |
| test_falls_footing (run 2, beside 1) | 2d1d54e485 | RED | 413 | 4.9 | 0 | 1 | 1 |

### test_falls_footing, run 1: RED (exit 1)
```
FAIL FF1 11 of 62789 places round the falls hold a man [(-95.0, 14.40825, -177.5), (-95.5, 13.92101, -176.5), (-67.0, 11.98498, -173.0), (-66.75, 11.62189, -172.25), (-101.5, 12.69362, -169.5), (-98.5, 7.813282, -168.0), (-98.75, 7.154958, -167.25), (-93.5, 0.00013, -167.0), (-95.5, -0.377082, -165.75), (-95.5, -0.70944, -165.25), (-66.5, 2.377387, -163.75)] (34 looked into); planted, a pit: 9 of 
test_falls_footing: 1 FAILED
--- last lines
ok   FF3 2390 places on the rock itself; planted, its body gone: 0
test_falls_footing: 1 FAILED
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### test_falls_footing, run 2: RED (exit 1)
```
FAIL FF1 11 of 62789 places round the falls hold a man [(-95.0, 14.40825, -177.5), (-95.5, 13.92101, -176.5), (-67.0, 11.98498, -173.0), (-66.75, 11.62189, -172.25), (-101.5, 12.69362, -169.5), (-98.5, 7.813282, -168.0), (-98.75, 7.154958, -167.25), (-93.5, 0.00013, -167.0), (-95.5, -0.377082, -165.75), (-95.5, -0.70944, -165.25), (-66.5, 2.377387, -163.75)] (34 looked into); planted, a pit: 9 of 
test_falls_footing: 1 FAILED
--- last lines
ok   FF3 2390 places on the rock itself; planted, its body gone: 0
test_falls_footing: 1 FAILED
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
