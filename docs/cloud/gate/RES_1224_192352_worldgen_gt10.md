# Result 1224_192352_worldgen_gt10 (complete, by GT10)
- branch: claude/prod-worldgen-country @ 0ba9f26c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

1 name(s) not on the branch, not run.

**Taken by GT10, 19:25 UTC: test_culture_forms, test_settlement_crowd, test_settlement_people, test_settlement_build, test_house_room**, the rows neither GT3 nor GT5 had named. What is not named here is not mine.

**test_settlement_crowd is on no branch at all, so there was nothing to run.** settlement_crowd.gd, which this commit changes (people go up the steps of houses on piles), is named directly by two suites only: test_walk_smooth and test_config_live_look_knobs. Neither is in this request; ask if you want them.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_culture_forms | 0ba9f26c | pass | 66 | 2.1 | 0 |
| test_settlement_crowd | 0ba9f26c | **NOT RUN** | 0 |  | 0 |
| test_settlement_people | 0ba9f26c | pass | 90 | 2.2 | 0 |
| test_settlement_build | 0ba9f26c | pass | 271 | 5.1 | 0 |
| test_house_room | 0ba9f26c | pass | 576 | 2.2 | 0 |

**test_settlement_crowd** @ 0ba9f26c (rc=-2, 0 s)
```
no such suite on this commit
```
