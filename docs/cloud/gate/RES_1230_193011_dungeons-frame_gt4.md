# Result 1230_193011_dungeons-frame_gt4 (final)
- branch: claude/cloud-db-preview-next; run on bbe864cb, e92107fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 6 not green; SCRIPT ERROR 0

**Yes: both are the base's. DF3 and SF1b are red on bbe864cbe7 too, so neither is e92107fb2a's.**

- **SF1b comes and goes on the base:** green in run 1 (alone), red in run 2 (2:spell_craft, 3:road_life) and in run 3 (2:spell_craft). Those are the two sections you name. In run 2 SF1 went red with it (another hash after the third move). On e92107fb2a, one run: 3:road_life.
- **DF3 is a time, and the same on both:** 116 ms on the base, 115 ms on e92107fb2a, each alone on the box, limit 100.
- **PERF's cure is on neither sha.** claude/prod-perf-wake (e342112d0c, c82f138771) is not under bbe864cbe7, nor under 373f2e84e9, the preview's branch. By their titles two commits there are about just these sections: c5f90de568 "A player who was only asked about magic saves nothing of it" (game/magic/spell_craft.gd) and 8ca992e157 "Whom death may not take is asked as the hours begin, like the road's weather". GT4 has not run them on this base.

| row | base, run 1, alone | base, run 2, beside another | base, run 3, beside another | e92107fb2a, alone |
|---|---|---|---|---|
| SF1 | green | **red** | green | green |
| SF1b | green | **red: spell_craft, road_life** | **red: spell_craft** | **red: road_life** |
| SF3 (limit 100 ms) | 116 / 75 | no verdict (beside a game) | no verdict | 118 / 97 |
| DF3 (limit 100 ms) | 116 | - | - | 115 |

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

test_sleep_frame on bbe864cbe7:
```
PASS SF0 New Journey boots the valley (one-call run)
PASS SF0a New Journey boots the valley (the card's run)
    PLYR/0/skill_book parts at 0:
    PLYR/0/skill_book parts at 0:
    PLYR/0/skill_book parts at 0:
    PLYR/0/skill_book parts at 0:
PASS SF1 sleeps and a wait behind the card leave the world the single call leaves  [4 moves, last 0x467ae27a7a4bd623]
PASS SF1b and the same save, section by section
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 116 ms, wait 75 ms]
PASS SF4 PLANTED FAULT: the single call with its save is over the limit  [142 ms]
PASS SF5 neither the words nor the save come before the wake
PASS SF6 the sleep's save holds the morning  [{ "ok": true, "error": "", "tick": 2880420, "rests": 4 }, want tick 2880420 rests 4]
PASS SF6b read a part a frame, the save is the one read at once  [30 turns]
PASS SF6p PLANTED FAULT: a purse changed in between is missing from it, and the check sees that
PASS SF7 a save in the middle holds the whole night, once  [{ "ok": true, "wake": 2881860 }, { "ok": true, "error": "", "tick": 2881860, "rests": 5 }, now 2881860]
PASS SF8 a load in the middle leaves the night behind  [ tick 2881860, saved 2881860, rests 5]
PASS SF2 PLANTED FAULT: an hour fewer is another hash  [0x694ac50339c96ce6]
PASS SF9 leaving in the middle: no card, no paused tree  [{ "ok": true, "wake": 2883300 }]
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
SLEEP FRAME: 14/15 passed
```

test_defeat_frame on e92107fb2a:
```
PASS DF0 New Journey boots the valley (one-call run)
PASS DF0a New Journey boots the valley (the card's run)
PASS DF1 the hours behind the card leave the world the single call leaves  [0: 0x26b30661e852b862 tick 2875380; 1: 0xba823fd564691d23 tick 2875620; 2: 0x8e0e8a3087c9cbad tick 2875898]
PASS DF1b and the same save, section by section
PASS DF2 PLANTED FAULT: an hour fewer is another hash  [0x424c3dbce20487aa]
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 115 ms, clock 114 ms, an hour's step 0.1 ms]
PASS DF4 PLANTED FAULT: a save let go in the wake is over the limit  [cpu 818 ms, clock 818 ms]
PASS DF5 the waiting autosave comes after the grace, with the defeat in it  [waited true, { "ok": true, "error": "", "tick": 2881560, "rows": 7 }, tick 2881560 rows 7]
PASS DI1 a second blow in the middle: one defeat, one row, four hours  [in the middle true, +240 min, +1 rows, +1 defeats]
PASS DI1p PLANTED FAULT: a second row is seen
PASS DI2 F5 and Escape go nowhere under the card  [swallowed 4 of 4, file false, menu false]
PASS DI3 a save in the middle holds the whole defeat, once  [{ "ok": true, "error": "", "tick": 2882040, "rows": 9 }, want tick 2882040 rows 9; after: tick 2882040 rows 9]
PASS DI3b an autosave in the middle too  [{ "ok": true, "error": "", "tick": 2882280, "rows": 10 } ]
PASS DI3p PLANTED FAULT: without GameSession.before_save the file is short  [{ "ok": true, "error": "", "tick": 2882400, "rows": 10 }]
PASS DI4p PLANTED FAULT: a hero left down after the load is seen
PASS DI4 a load in the middle leaves the defeat behind  [ tick 2882520 (saved 2882520) rows 11 (11) defeats +0, keys live true]
PASS DI4b a load that fails in the middle loses nothing of it  [running true, +240 min, +1 rows]
PASS DI5 leaving to the title in the middle: no card, no paused tree  [in the middle true, paused false, card false]
PASS DI6 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
DEFEAT FRAME: 18/19 passed
```

test_sleep_frame on e92107fb2a:
```
PASS SF0 New Journey boots the valley (one-call run)
PASS SF0a New Journey boots the valley (the card's run)
    PLYR/0/skill_book parts at 0:
    PLYR/0/wild_encounters parts at 0:
    PLYR/0/skill_book parts at 0:
    PLYR/0/wild_encounters parts at 0:
    PLYR/0/skill_book parts at 0:
    PLYR/0/wild_encounters parts at 0:
    PLYR/0/skill_book parts at 0:
    PLYR/0/wild_encounters parts at 0:
    PLYR/0/road_life parts at 0:
PASS SF1 sleeps and a wait behind the card leave the world the single call leaves  [4 moves, last 0x467ae27a7a4bd623]
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 118 ms, wait 97 ms]
PASS SF4 PLANTED FAULT: the single call with its save is over the limit  [146 ms]
PASS SF5 neither the words nor the save come before the wake
PASS SF6 the sleep's save holds the morning  [{ "ok": true, "error": "", "tick": 2880420, "rests": 4 }, want tick 2880420 rests 4]
PASS SF6b read a part a frame, the save is the one read at once  [32 turns]
PASS SF6p PLANTED FAULT: a purse changed in between is missing from it, and the check sees that
PASS SF7 a save in the middle holds the whole night, once  [{ "ok": true, "wake": 2881860 }, { "ok": true, "error": "", "tick": 2881860, "rests": 5 }, now 2881860]
PASS SF8 a load in the middle leaves the night behind  [ tick 2881860, saved 2881860, rests 5]
PASS SF2 PLANTED FAULT: an hour fewer is another hash  [0x694ac50339c96ce6]
PASS SF9 leaving in the middle: no card, no paused tree  [{ "ok": true, "wake": 2883300 }]
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
SLEEP FRAME: 13/15 passed
```

test_sleep_frame on bbe864cbe7, run 2:
```
PASS SF0 New Journey boots the valley (one-call run)
PASS SF0a New Journey boots the valley (the card's run)
    PLYR/0/skill_book parts at 0:
    PLYR/0/wild_encounters parts at 0:
    PLYR/0/skill_book parts at 0:
    PLYR/0/wild_encounters parts at 0:
    PLYR/0/skill_book parts at 0:
    PLYR/0/wild_encounters parts at 0:
    PLYR/0/spell_craft parts at 0:
    PLYR/0/skill_book parts at 0:
    PLYR/0/wild_encounters parts at 0:
    PLYR/0/road_life parts at 0:
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [3: { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0xa4780baddcf317ef", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
FAIL SF1b and the same save, section by section  [2:PLYR/0/spell_craft, 3:PLYR/0/road_life]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 102 ms, wait 189 ms]
PASS SF4 PLANTED FAULT: the single call with its save is over the limit  [235 ms]
PASS SF5 neither the words nor the save come before the wake
PASS SF6 the sleep's save holds the morning  [{ "ok": true, "error": "", "tick": 2880420, "rests": 4 }, want tick 2880420 rests 4]
PASS SF6b read a part a frame, the save is the one read at once  [31 turns]
PASS SF6p PLANTED FAULT: a purse changed in between is missing from it, and the check sees that
PASS SF7 a save in the middle holds the whole night, once  [{ "ok": true, "wake": 2881860 }, { "ok": true, "error": "", "tick": 2881860, "rests": 5 }, now 2881860]
PASS SF8 a load in the middle leaves the night behind  [ tick 2881860, saved 2881860, rests 5]
PASS SF2 PLANTED FAULT: an hour fewer is another hash  [0x37d1f9e5a298867e]
PASS SF9 leaving in the middle: no card, no paused tree  [{ "ok": true, "wake": 2883300 }]
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
SLEEP FRAME: 12/15 passed
```

test_sleep_frame on bbe864cbe7, run 3:
```
PASS SF0 New Journey boots the valley (one-call run)
PASS SF0a New Journey boots the valley (the card's run)
    PLYR/0/skill_book parts at 0:
    PLYR/0/wild_encounters parts at 0:
    PLYR/0/skill_book parts at 0:
    PLYR/0/wild_encounters parts at 0:
    PLYR/0/skill_book parts at 0:
    PLYR/0/wild_encounters parts at 0:
    PLYR/0/spell_craft parts at 0:
    PLYR/0/skill_book parts at 0:
    PLYR/0/wild_encounters parts at 0:
PASS SF1 sleeps and a wait behind the card leave the world the single call leaves  [4 moves, last 0x467ae27a7a4bd623]
FAIL SF1b and the same save, section by section  [2:PLYR/0/spell_craft]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 120 ms, wait 173 ms]
PASS SF4 PLANTED FAULT: the single call with its save is over the limit  [156 ms]
PASS SF5 neither the words nor the save come before the wake
PASS SF6 the sleep's save holds the morning  [{ "ok": true, "error": "", "tick": 2880420, "rests": 4 }, want tick 2880420 rests 4]
PASS SF6b read a part a frame, the save is the one read at once  [38 turns]
PASS SF6p PLANTED FAULT: a purse changed in between is missing from it, and the check sees that
PASS SF7 a save in the middle holds the whole night, once  [{ "ok": true, "wake": 2881860 }, { "ok": true, "error": "", "tick": 2881860, "rests": 5 }, now 2881860]
PASS SF8 a load in the middle leaves the night behind  [ tick 2881860, saved 2881860, rests 5]
PASS SF2 PLANTED FAULT: an hour fewer is another hash  [0x37d1f9e5a298867e]
PASS SF9 leaving in the middle: no card, no paused tree  [{ "ok": true, "wake": 2883300 }]
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
SLEEP FRAME: 13/15 passed
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_defeat_frame on bbe864cb, alone | - | RED (exit 1) | 256 | 4.8 | 0 | - | bbe864cb |
| test_sleep_frame on bbe864cb, alone | - | RED (exit 1) | 278 | 5.0 | 0 | - | bbe864cb |
| test_defeat_frame on e92107fb, alone | - | RED (exit 1) | 253 | 4.8 | 0 | - | e92107fb |
| test_sleep_frame on e92107fb, alone | - | RED (exit 1) | 311 | 4.9 | 0 | - | e92107fb |
| test_sleep_frame on bbe864cb, run 2 beside others, for SF1b | - | RED (exit 1) | 397 | 5.0 | 0 | - | bbe864cb |
| test_sleep_frame on bbe864cb, run 3 beside others, for SF1b | - | RED (exit 1) | 400 | 4.8 | 0 | - | bbe864cb |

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

test_defeat_frame on e92107fb, alone, the failing lines:
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 115 ms, clock 114 ms, an hour's step 0.1 ms]
DEFEAT FRAME: 18/19 passed
```

test_sleep_frame on e92107fb, alone, the failing lines:
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 118 ms, wait 97 ms]
SLEEP FRAME: 13/15 passed
```

test_sleep_frame on bbe864cb, run 2 beside others, for SF1b, the failing lines:
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [3: { "hash": "0x467ae27a7a4bd623", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 } WANT { "hash": "0xa4780baddcf317ef", "tick": 2879640, "purse": 609, "people": 4294678942, "rests": 3, "hp": 100.0 }]
FAIL SF1b and the same save, section by section  [2:PLYR/0/spell_craft, 3:PLYR/0/road_life]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 102 ms, wait 189 ms]
SLEEP FRAME: 12/15 passed
```

test_sleep_frame on bbe864cb, run 3 beside others, for SF1b, the failing lines:
```
FAIL SF1b and the same save, section by section  [2:PLYR/0/spell_craft]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 120 ms, wait 173 ms]
SLEEP FRAME: 13/15 passed
```
