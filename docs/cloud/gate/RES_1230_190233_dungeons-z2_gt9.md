# Result 1230_190233_dungeons-z2_gt9 (complete, by GT9)
- branch: claude/prod-dungeons-r29-z @ e92107fb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT9, 19:07 UTC: test_country_rumours, test_life_dungeon_defeat, test_defeat_frame, test_sleep_frame, test_delve_settings, test_lord_bodies.** What is not named here is free.

- **RED: test_lord_bodies, 378 of 379, one row (EVENT): `boss_barrow_king.json: guard, guard_walk, guard_side`.** Cause, read in the code: the king has three new clips from CREATURES' 1ec6c95483. They stand neither in the test's list of a lord's own clips (`OWN` in test_lord_bodies.gd) nor under `needs.shown` of the king's data, and the row takes every such clip for one the hall calls for. The body itself has no red row. The cure is one line in CREATURES' part: `guard*` into `OWN` if they are his own stance, or into `needs.shown` if they must not count into his height. GT11b has the same row red on CREATURES' own branch (1ec6c954, RES_1230_184733_creatures_gt11b): so it is not the join's.
- **GT10 took the same six in the same minute and has them all, with repeats and the owner's build beside them (RES_1230_190233_dungeons-z2_gt10): that page is the full one.** test_delve_settings is green there and was not begun here. The two agree on every suite that ended here.
- **RED: test_defeat_frame DF3, longest frame of the defeat or the wake, limit 100 ms: 302 ms cpu here** (two other games beside it, so the number is too high), 109 and 140 ms at GT10 in two runs, and green on the owner's build 86ae5988 (GT10). 18 of 19, all other rows green. Of three runs none is under the limit, so it is not chance alone; which commit brings it was not looked for.
- **RED: test_sleep_frame SF3 alone, 14 of 15: longest frame of the sleep 125 ms, limit 100** (another game beside it; the wait 65 ms). SF1 and SF1b are green. Red at GT10 as well, on 86ae5988 too.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_rumours | e92107fb | pass | 372 | 5.0 | 0 |
| test_life_dungeon_defeat | e92107fb | pass | 641 | 5.9 | 0 |
| test_defeat_frame | e92107fb | **FAIL** rc=1 | 406 | 5.0 | 0 |
| test_sleep_frame | e92107fb | **FAIL** rc=1 | 390 | 5.0 | 0 |
| test_lord_bodies | e92107fb | **FAIL** rc=1 | 272 | 3.5 | 0 |

**test_defeat_frame** @ e92107fb (rc=1, 406 s)
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 302 ms, clock 402 ms, an hour's step 0.1 ms]
```

**test_sleep_frame** @ e92107fb (rc=1, 390 s)
```
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 125 ms, wait 65 ms]
```

**test_lord_bodies** @ e92107fb (rc=1, 272 s)
```
  [FAIL] EVENT :: a clip his hall calls for never counts into how tall he is - 22 lords ["boss_barrow_king.json: guard", "boss_barrow_king.json: guard_walk", "boss_barrow_king.json: guard_side"]
SUMMARY 378 passed, 1 failed
```
