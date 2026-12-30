# Result 1230_133531_perf-wakeplant_gt6 (complete, by GT6)
- branch: claude/prod-perf-wakediag-7 @ 138fcf58; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_defeat_frame, 13:38 UTC. **What is not named here is free.**

PLANTED: DF6 is expected red here (PERF). All PASS and FAIL lines and those with "midnight" are quoted below.

**DF6 is red as planted: it bites.** DF3 is a time, 102 ms where 100 are allowed, with another game beside it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_defeat_frame | 138fcf58 | **FAIL** rc=1 | 239 | 4.9 | 0 |

**test_defeat_frame** @ 138fcf58 (rc=1, 239 s)
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 102 ms, clock 103 ms, an hour's step 0.1 ms]
FAIL DF6 when the card goes the pages are dressed, everybody stands where the new hour has them, the snow lies as it does then and the words for what is in reach are asked  [[0, 0, 0, 0, 0, 0]]
```

test_defeat_frame @ 138fcf58, lines asked for:
```
PASS DF0 New Journey boots the valley (one-call run)
PASS DF0a New Journey boots the valley (the card's run)
PASS DF1 the hours behind the card leave the world the single call leaves  [0: 0x26b30661e852b862 tick 2875380; 1: 0xba823fd564691d23 tick 2875620; 2: 0x8e0e8a3087c9cbad tick 2875898]
PASS DF1b and the same save, section by section
PASS DF2 PLANTED FAULT: an hour fewer is another hash  [0x424c3dbce20487aa]
    in the open over midnight, a save waiting: 75 frames, longest 109 ms (cpu 108, frame 40)
    in the open over midnight, a save waiting: 75 frames, longest 103 ms (cpu 102, frame 23)
    in the open over midnight, a save waiting: 75 frames, longest 112 ms (cpu 108, frame 40)
    out of the barrow over midnight, a save waiting: 75 frames, longest 132 ms (cpu 121, frame 25)
    out of the barrow over midnight, a save waiting: 74 frames, longest 110 ms (cpu 105, frame 24)
    out of the barrow over midnight, a save waiting: 75 frames, longest 94 ms (cpu 93, frame 50)
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 102 ms, clock 103 ms, an hour's step 0.1 ms]
FAIL DF6 when the card goes the pages are dressed, everybody stands where the new hour has them, the snow lies as it does then and the words for what is in reach are asked  [[0, 0, 0, 0, 0, 0]]
PASS DF4 PLANTED FAULT: a save let go in the wake is over the limit  [cpu 836 ms, clock 834 ms]
PASS DF5 the waiting autosave comes after the grace, with the defeat in it  [waited true, { "ok": true, "error": "", "tick": 2884440, "rows": 9 }, tick 2884440 rows 9]
PASS DF6p PLANTED FAULT: a card that goes with the wake itself is seen  [0]
PASS DI1 a second blow in the middle: one defeat, one row, four hours  [in the middle true, +240 min, +1 rows, +1 defeats]
PASS DI1p PLANTED FAULT: a second row is seen
PASS DI2 F5 and Escape go nowhere under the card  [swallowed 4 of 4, file false, menu false]
PASS DI3 a save in the middle holds the whole defeat, once  [{ "ok": true, "error": "", "tick": 2885160, "rows": 12 }, want tick 2885160 rows 12; after: tick 2885160 rows 12]
PASS DI3b an autosave in the middle too  [{ "ok": true, "error": "", "tick": 2885400, "rows": 13 } ]
PASS DI3p PLANTED FAULT: without GameSession.before_save the file is short  [{ "ok": true, "error": "", "tick": 2885520, "rows": 13 }]
PASS DI4p PLANTED FAULT: a hero left down after the load is seen
PASS DI4 a load in the middle leaves the defeat behind  [ tick 2885640 (saved 2885640) rows 14 (14) defeats +0, keys live true]
PASS DI4b a load that fails in the middle loses nothing of it  [running true, +240 min, +1 rows]
PASS DI5 leaving to the title in the middle: no card, no paused tree  [in the middle true, paused false, card false]
PASS DI6 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
```
