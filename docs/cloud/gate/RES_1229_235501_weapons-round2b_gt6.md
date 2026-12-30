# Result 1229_235501_weapons-round2b_gt6 (complete, by GT6)
- branch: claude/prod-weapons-round2-1229 @ 61241e44; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 6

1 name(s) not on the branch, not run.

taken by GT6: suites test_every_script_loads, test_wind_mercy_lock, test_fix_defeat, test_defeat_frame, test_town_dead, test_deaths_valley, 00:06 UTC. **What is not named here is free.**

GT6 takes besides, 00:14 UTC: test_throwing; .

- **test_defeat_frame**: DF3 (a frame over 100 ms) is red on 86ae5988 too, 108 ms there, 117 here. **DF1b (the same save, section by section: CRIM/255/valley_court) is red only here;** GT saw this suite green when run once more on 13c50cfa, so it may turn by chance.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 61241e44 | pass | 124 | 3.2 | 0 |
| test_wind_mercy_lock [--fixed-fps 60] | 61241e44 | **FAIL** rc=1 | 90 | 3.2 | 0 |
| test_fix_defeat | 61241e44 | **FAIL** rc=1 | 652 | 5.0 | 0 |
| test_defeat_frame | 61241e44 | **FAIL** rc=1 | 215 | 4.8 | 0 |
| test_town_dead | 61241e44 | pass | 179 | 4.6 | 0 |
| test_deaths_valley | 61241e44 | **NOT RUN** | 0 |  | 0 |
| test_throwing [--fixed-fps 60] | 61241e44 | pass | 131 | 4.7 | 0 |
| test_defeat_frame (old_build) | 86ae5988 | **FAIL** rc=1 | 201 | 4.7 | 0 |
| test_fix_defeat (old_build) | 86ae5988 | pass | 624 | 5.0 | 0 |

**test_wind_mercy_lock [--fixed-fps 60]** @ 61241e44 (rc=1, 90 s)
```
  FAIL MD8: tp, fell (-1.0, 0.0, 0.0), a table its corner by his left, 1.2 m off: 2 of 3 cuts on him ["MISS may true, blade within 0.16, he stands 1.35 off", "on may true, blade within 0.17, he stands 1.25 off (hips, struck 0.32 m high, 0.17 m from his middle, 0.04 toward him)", "on may true, blade within 0.17, he stands 1.25 off (hips, struck 0.32 m high, 0.17 m from his middle, 0.06 toward him)"]
  FAIL MD9: planted, he falls the way he was struck: 0 parts of him in the wood
WIND MERCY LOCK: 101 checks, 2 failed
```

**test_fix_defeat** @ 61241e44 (rc=1, 652 s)
```
FAIL DW1 the pack downs him (standing still at the den)  [seq 1]
```

**test_defeat_frame** @ 61241e44 (rc=1, 215 s)
```
FAIL DF1b and the same save, section by section  [CRIM/255/valley_court, CRIM/255/valley_court]
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 117 ms, clock 162 ms, an hour's step 0.1 ms]
```

**test_deaths_valley** @ 61241e44 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_defeat_frame (old_build)** @ 86ae5988 (rc=1, 201 s)
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 108 ms, clock 111 ms, an hour's step 0.1 ms]
```
