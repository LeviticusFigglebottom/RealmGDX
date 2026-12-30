# Result 1230_110919_slopes-falls-join_gt6 (complete, by GT6)
- branch: claude/prod-slopes-falls @ 91fdc23b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_home_plants, test_falls_footing, test_falls_rim, test_swim_and_needs, test_leap_out, test_kept_ground, test_valley_ground, 11:10 UTC. **What is not named here is free.**

- **test_valley_ground, the spray-wet rock round the falls: it is 91fdc23b itself.** 14 samples of 1 m there, where more than 40 are asked; 193 on the commit before it (a22f035c, the join with batch 11), 272 on 556e67ea. If one stone for bed and bank is meant, the row has to ask another thing; if not, the wet rock is lost.
- **test_falls_footing FF1:** 11 of 62788 places round the falls hold a man on 91fdc23b; 8 of 62615 on the commit before it (a22f035c), and green on d5afc367, so 8 came with the join of batch 11 and 91fdc23b leaves 11.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_home_plants | 91fdc23b | pass | 442 | 5.1 | 0 |
| test_falls_footing | 91fdc23b | **FAIL** rc=1 | 478 | 5.1 | 0 |
| test_falls_rim | 91fdc23b | pass | 126 | 4.4 | 0 |
| test_swim_and_needs [--fixed-fps 60] | 91fdc23b | pass | 40 | 3.1 | 0 |
| test_leap_out | 91fdc23b | pass | 143 | 3.2 | 0 |
| test_kept_ground | 91fdc23b | pass | 193 | 4.9 | 0 |
| test_valley_ground | 91fdc23b | **FAIL** rc=1 | 177 | 3.3 | 0 |
| test_valley_ground (the_commit_before) | a22f035c | pass | 124 | 3.3 | 0 |
| test_falls_footing (the_commit_before) | a22f035c | **FAIL** rc=1 | 405 | 5.1 | 0 |

**test_falls_footing** @ 91fdc23b (rc=1, 478 s)
```
FAIL FF1 11 of 62788 places round the falls hold a man (34 looked into); planted, a pit: 9 of 9
test_falls_footing: 1 FAILED
```

**test_valley_ground** @ 91fdc23b (rc=1, 177 s)
```
  [FAIL] spray-wet rock round the falls (14 1 m samples)
```

**test_falls_footing (the_commit_before)** @ a22f035c (rc=1, 405 s)
```
FAIL FF1 8 of 62615 places round the falls hold a man (31 looked into); planted, a pit: 9 of 9
test_falls_footing: 1 FAILED
```
