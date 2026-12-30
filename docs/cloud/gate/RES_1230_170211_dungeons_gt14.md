# Result 1230_170211_dungeons_gt14 (part, 1 to come, 17:39 UTC, by GT14)
- branch: claude/prod-dungeons-r29 @ 6edb44ee0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **0 pass, 2 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

**Taken by GT14, still to come:** test_barrow_road (seed 15). What is not named is free.
Running now: test_barrow_road

**Taken by GT14, 17:25 UTC, to help GT12: test_barrow_road seeds 17, 16 and 15 on 6edb44ee05.** GT12: please leave these three out; GT9 has 18 to 20. They run while your test_db_bots does; should BT9 be red I stop them.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_barrow_road (seed 16) | 6edb44ee | **red** | 1 | 540 | 4356 | 0 | 0 | 1 |
| test_barrow_road (seed 17) | 6edb44ee | **red** | 1 | 773 | 4459 | 0 | 0 | 0 |

test_barrow_road seed 16 (6edb44ee):
```
[FAIL] BR4 novice, seed 16: seconds back to where he fell [46, 10, 10, 10, -1]
[FAIL] BR2 steady: 1 falls in 1 journeys
SUMMARY: 7/9 PASS, 2 FAIL
```

test_barrow_road seed 17 (6edb44ee):
```
[FAIL] BR4 novice, seed 17: seconds back to where he fell [37, 46, 10, 10, -1]
[FAIL] BR2 careful: 5 falls in 1 journeys
[FAIL] BR2 steady: 5 falls in 1 journeys
SUMMARY: 6/9 PASS, 3 FAIL
```
