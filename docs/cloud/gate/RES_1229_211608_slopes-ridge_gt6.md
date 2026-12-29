# Result 1229_211608_slopes-ridge_gt6 (part, 3 to come, by GT6)
- branch: claude/prod-slopes-r29 @ 702f2af0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_rock_body, test_rock_bars, test_rock_in_country, test_every_script_loads, test_nature, test_horse_ride, test_herds_unseen, 21:18 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_rock_body | 702f2af0 | **FAIL** rc=1 | 36 | 3.0 | 0 |
| test_rock_bars | 702f2af0 | **FAIL** rc=1 | 213 | 4.3 | 0 |
| test_every_script_loads | 702f2af0 | pass | 135 | 3.0 | 0 |
| test_horse_ride | 702f2af0 | pass | 44 | 3.0 | 0 |

**test_rock_body** @ 702f2af0 (rc=1, 36 s)
```
FAIL RB1 179 blocks stand out of the face by 0.74 m at the most, 0 wrongly, 178 with a level top; planted, pushed 0.9 m out: 179 told; planted, leant over by 26 degrees: 0 level
FAIL RB8 1 of 424 faces of the walls stand plumb; planted, without the lean: 347
test_rock_body: 2 FAILED
```

**test_rock_bars** @ 702f2af0 (rc=1, 213 s)
```
FAIL RW7 487 loose stones told of, at 99 of them something stands over the ground; planted, six metres aside: 23
test_rock_bars: 1 FAILED
```
