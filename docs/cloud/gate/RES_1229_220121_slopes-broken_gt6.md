# Result 1229_220121_slopes-broken_gt6 (complete, by GT6)
- branch: claude/prod-slopes-r29 @ 4e013a61; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_rock_body, test_rock_bars, test_rock_in_country, test_herds_unseen, test_wild_monsters, test_walk_round_live, test_every_script_loads, 22:02 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_rock_body | 4e013a61 | pass | 38 | 3.0 | 0 |
| test_rock_bars | 4e013a61 | **FAIL** rc=1 | 265 | 4.3 | 0 |
| test_rock_in_country | 4e013a61 | **FAIL** rc=1 | 261 | 4.5 | 0 |
| test_herds_unseen | 4e013a61 | pass | 62 | 3.0 | 0 |
| test_wild_monsters | 4e013a61 | pass | 105 | 3.1 | 0 |
| test_walk_round_live | 4e013a61 | pass | 195 | 4.1 | 0 |
| test_every_script_loads | 4e013a61 | pass | 163 | 3.0 | 0 |

**test_rock_bars** @ 4e013a61 (rc=1, 265 s)
```
FAIL RW4 before 133 walls a horse would go on into the rock at 16 places; planted, without its cover: 82
test_rock_bars: 1 FAILED
```

**test_rock_in_country** @ 4e013a61 (rc=1, 261 s)
```
FAIL RC1 7923 corners of beds within 60 m of the hill, 1 where no block can reach (0.90 m over the ground at the most, 3.66 m under it); planted, twice as high: 7877
test_rock_in_country: 1 FAILED
```
