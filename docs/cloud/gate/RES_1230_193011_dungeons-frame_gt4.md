# Result 1230_193011_dungeons-frame_gt4 (part, 19:42 UTC, 2 to come)
- branch: claude/cloud-db-preview-next; run on bbe864cb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 0

**DF3 is red on the base bbe864cbe7 too, so it is not of e92107fb2a's making:** 116 ms (cpu and clock alike, best of up to 3), alone on the box, limit 100. test_sleep_frame on the base runs now, alone; then both on e92107fb2a on this same machine, for the times side by side.

```
PASS DF0 New Journey boots the valley (one-call run)
PASS DF0a New Journey boots the valley (the card's run)
PASS DF1 the hours behind the card leave the world the single call leaves  [0: 0x26b30661e852b862 tick 2875380; 1: 0xba823fd564691d23 tick 2875620; 2: 0x8e0e8a3087c9cbad tick 2875898]
PASS DF1b and the same save, section by section
PASS DF2 PLANTED FAULT: an hour fewer is another hash  [0x424c3dbce20487aa]
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 116 ms, clock 116 ms, an hour's step 0.1 ms]
PASS DF4 PLANTED FAULT: a save let go in the wake is over the limit  [cpu 958 ms, clock 955 ms]
PASS DF5 the waiting autosave comes after the grace, with the defeat in it  [waited true, { "ok": true, "error": "", "tick": 2884440, "rows": 9 }, tick 2884440 rows 9]
PASS DI1 a second blow in the middle: one defeat, one row, four hours  [in the middle true, +240 min, +1 rows, +1 defeats]
PASS DI1p PLANTED FAULT: a second row is seen
PASS DI2 F5 and Escape go nowhere under the card  [swallowed 4 of 4, file false, menu false]
PASS DI3 a save in the middle holds the whole defeat, once  [{ "ok": true, "error": "", "tick": 2884920, "rows": 11 }, want tick 2884920 rows 11; after: tick 2884920 rows 11]
PASS DI3b an autosave in the middle too  [{ "ok": true, "error": "", "tick": 2885160, "rows": 12 } ]
PASS DI3p PLANTED FAULT: without GameSession.before_save the file is short  [{ "ok": true, "error": "", "tick": 2885280, "rows": 12 }]
PASS DI4p PLANTED FAULT: a hero left down after the load is seen
PASS DI4 a load in the middle leaves the defeat behind  [ tick 2885400 (saved 2885400) rows 13 (13) defeats +0, keys live true]
PASS DI4b a load that fails in the middle loses nothing of it  [running true, +240 min, +1 rows]
PASS DI5 leaving to the title in the middle: no card, no paused tree  [in the middle true, paused false, card false]
PASS DI6 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
DEFEAT FRAME: 18/19 passed
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_defeat_frame on bbe864cb, alone | - | RED (exit 1) | 256 | 4.8 | 0 | - | bbe864cb |
| test_sleep_frame on bbe864cb, alone | - | RED (exit 1) | 278 | 5.0 | 0 | - | bbe864cb |

test_defeat_frame on bbe864cb, alone, the failing lines:
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 116 ms, clock 116 ms, an hour's step 0.1 ms]
DEFEAT FRAME: 18/19 passed
```

test_sleep_frame on bbe864cb, alone, the failing lines:
```
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 116 ms, wait 75 ms]
SLEEP FRAME: 14/15 passed
```

To come: test_defeat_frame on e92107fb, alone, test_sleep_frame on e92107fb, alone
