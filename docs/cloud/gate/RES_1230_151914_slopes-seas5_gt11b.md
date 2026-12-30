# Result 1230_151914_slopes-seas5_gt11b (whole, 15:58 UTC, by GT11's second session)
- branch: claude/prod-slopes-seas @ 434e029519; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **1 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 15:20 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_region_plan | 434e029519 | pass | 81 | 3.1 | 0 | 1 | 2 |
| test_great_water | 434e029519 | RED | 1285 | 3.2 | 0 | 0 | 2 |

### test_great_water, run 1: RED (exit 1)
```
FAIL-LIST landing (-1077.081, 3216.0) way (0.99675, -0.080505) long 60, on into the land: true; heights over the water [-1.3, -1.2, -1.1, -0.9, -0.7, -0.4, -0.1, 1.2, 1.3, 1.4, 1.4, 1.5, 1.5, 1.5, 1.5, 1.5, 1.4, 1.2, 1.0, 0.7, 0.5, 0.2, -0.1, -0.4, -0.7, -0.9, -1.1, -1.3, -1.4, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.2, -1.2, -1.2, -1.2, -1.2, -1.2, -
FAIL-LIST landing (-1103.745, 3264.0) way (-0.99086, -0.134933) long 60, on into the land: true; heights over the water [-1.8, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.5, -1.4, -1.2, -1.0, -0.7, -0.4, -0.1, 0.2, 0.5, 0.8, 0.9, 1.2, 1.5, 2.0, 2.6, 3.4, 4.3, 5.3, 6.3, 7.4, 8.3, 9.2, 10.0, 10.8, 11.5, 12.3, 13.0, 13.7, 14.3, 15.0, 15.6, 16.2, 16.8, 17.5, 18.1, 18.7, 19.3, 19.9, 
FAIL-LIST landing (-1076.534, 3264.0) way (0.998901, 0.046753) long 60, on into the land: true; heights over the water [-1.6, -1.4, -1.2, -0.9, -0.7, -0.4, 1.0, 1.2, 1.4, 1.4, 1.4, 1.4, 1.5, 1.5, 1.6, 1.8, 2.1, 2.5, 2.9, 3.3, 3.7, 4.2, 4.6, 5.1, 5.6, 6.1, 6.6, 7.2, 7.7, 8.3, 8.9, 9.5, 10.1, 10.7, 11.3, 12.0, 12.6, 13.2, 13.8, 14.5, 15.1, 15.7, 16.4, 17.0, 17.6, 18.2, 18.8, 19.4, 20.0, 20.5, 21.1, 
FAIL-LIST landing (-1111.174, 3312.0) way (-0.992889, -0.119049) long 60, on into the land: false; heights over the water [-1.8, -1.5, -1.2, -0.9, -0.7, -0.4, -0.1, 0.5, 0.6, 0.7, 0.9, 1.1, 1.3, 1.4, 1.5, 1.6, 1.7, 1.7, 1.6, 1.6, 1.5, 1.4, 1.2, 1.0, 0.8, 0.5, 0.2, -0.2, -0.6, -1.0, -1.4, -1.6, -1.7, -1.7, -1.8, -1.8, -1.8, -1.8, -1.8, -1.8, -1.8, -1.8, -1.8, -1.8, -1.8, -1.8, -1.8, -1.8, -1.8, -1.
FAIL frozen medium seed 1: 227 landings, all of them walkable from the water and on into the land (4 not, 1 of them shut in above)
FAIL-LIST landing (-1117.144, 2496.0) way (0.152802, -0.988251) long 60, on into the land: true; heights over the water [-1.8, -1.5, -1.2, -0.9, -0.7, -0.4, -0.1, 0.6, 1.1, 1.5, 2.0, 2.8, 3.3, 3.3, 3.6, 4.5, 5.5, 6.2, 6.7, 7.1, 7.4, 7.7, 8.0, 8.3, 8.5, 8.8, 9.0, 9.1, 9.3, 9.5, 9.4, 9.3, 9.4, 9.4, 9.4, 9.5, 9.5, 9.5, 9.6, 9.6, 9.7, 9.7, 9.7, 9.8, 10.0, 10.1, 10.2, 10.3, 10.4, 10.5, 10.6, 10.7, 10.9
FAIL temperate large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
FAIL-LIST landing (-1117.144, 2496.0) way (0.152802, -0.988251) long 60, on into the land: true; heights over the water [-1.8, -1.5, -1.2, -0.9, -0.7, -0.4, -0.1, 0.6, 1.1, 1.5, 2.0, 2.8, 3.3, 3.3, 3.6, 4.5, 5.5, 6.2, 6.7, 7.1, 7.4, 7.7, 8.0, 8.3, 8.5, 8.8, 9.0, 9.1, 9.3, 9.5, 9.4, 9.3, 9.4, 9.4, 9.4, 9.5, 9.5, 9.5, 9.6, 9.6, 9.7, 9.7, 9.7, 9.8, 10.0, 10.1, 10.2, 10.3, 10.4, 10.5, 10.6, 10.7, 10.9
FAIL hot large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
SUMMARY 3 FAILED
--- last lines
PASS hot small seed 3: the kernel's ground and water are the script's in 3000 places (0 not)
PASS all four kinds of shore are met: ["cliff", "fjord", "beach", "marsh"]; ["lake", "sea"]
     kernel compared in 9 countries
SUMMARY 3 FAILED
```

test_great_water measures the land and took 21 minutes; it was not repeated.
