# Result 0101_022202_t-player2-road-p4_gt5 (FINAL, 03:31 UTC, by GT5; 6 of 6)
- taken by GT5, 2027-01-01 02:29 UTC
- branch: claude/cloud-t-as-player-p4 @ eb1142ca; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_errands_walked | **red** (exit 1) | 508 | 5.1 | 0 | 1 |
| test_killing_in_the_hall | **red** (exit 1) | 1371 | 5.4 | 0 | 0 |
| test_w_lord_live | PASS | 450 | 5.0 | 0 | 0 |
| test_errands_walked_as_before | **red** (exit 1) | 247 | 4.7 | 0 | 1 |
| test_w_travel_live | PASS | 436 | 5.4 | 0 | 1 |
| test_killing_in_the_hall_as_before | PASS | 1271 | 5.4 | 0 | 0 |



### test_errands_walked: failing lines
```
FAIL EW1 three errands of three people in three days, by keys, each spoken of first by the one who has it -- [[], { "E": 4, "click": 4, "Escape": 1 }]
```

### test_killing_in_the_hall: failing lines
```
FAIL KH3 she is at her habit when the blow falls  [{  }]
FAIL KH3 PLANTED: held by her habit she hears no alarm, and nobody sends her to her bar  [[{ "town_fight": true }, 0.0]]
```

### test_errands_walked_as_before: failing lines
```
FAIL EW1 three errands of three people in three days, by keys, each spoken of first by the one who has it -- [[], { "E": 4, "click": 4, "Escape": 1 }]
```

## Notes
- test_errands_walked, EW1: **my first reading here was wrong; it is not the hall** (red with REALM_TEST_AS_BEFORE=1 too, asleep at the old door). The cause is the one GT4 and GT8 found: while the guided first line is open ValleyErrands.asks() gives nobody an errand (OrientationLine.holds()), and the goal stands at 'Ask Marta what is wrong' all three days. The test must end or refuse that line first.
- test_killing_in_the_hall, two rows, one cause: 'she is at her habit when the blow falls' is not reached (ValleyHabits has nothing going for Marta, {}), and so the PLANTED row after it has nothing to hold her and comes out as if sound. Both belong to the planted scene 'her quirk'; every row about how the hall itself behaves is green. It runs once more with REALM_TEST_AS_BEFORE=1. 1,371 s here, 460 to 970 elsewhere: a part of it waits on the clock.
- test_killing_in_the_hall as before: green, all rows. So the new hall is the cause of the two reds: in it ValleyHabits has no habit going for Marta at the moment the test sets one up (lines 166 to 172), and the planted scene 'her quirk' has nothing to hold her. The hall's own behaviour is green in both. w_travel_live and w_lord_live are green with the new beginning.
