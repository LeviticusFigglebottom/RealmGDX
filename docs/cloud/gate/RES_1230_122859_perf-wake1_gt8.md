# Result 1230_122859_perf-wake1_gt8 (final, 30 December 13:12 UTC, by GT8)
- branch: claude/prod-perf-wake@8427cfcb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

Taken by GT8, 12:47 UTC, from GT11b's claim of 12:28 (nothing run yet by its page): test_life_captive test_ten_screens_host test_sleep_frame test_defeat_frame. The frame tests run with nothing or little beside them.

test_sleep_frame SF3: one frame of the sleep 109 ms of 100, nearly alone on the box (4 cloud cores; the number, no verdict). The wait is 56 ms. Quite alone it is green, 15 of 15, 86 ms; 86ae59887d alone 71 ms and 47 ms. So 100 ms is close to what this box can do; the sleep's worst frame is a little longer than it was.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| AGAIN_test_sleep_frame | PASS | 0 | 250 | 0 | 1 |
| BASE86AE_test_sleep_frame | **FAIL** | 1 | 250 | 0 | 2 |
| test_defeat_frame | PASS | 0 | 217 | 0 | 1 |
| test_life_captive | PASS | 0 | 303 | 0 | 1 |
| test_sleep_frame | **FAIL** | 1 | 223 | 0 | 1 |
| test_ten_screens_host | PASS | 0 | 55 | 0 | 0 |

**AGAIN_test_sleep_frame** (rc=0, 250 s)
```
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
SLEEP FRAME: 15/15 passed
```

**BASE86AE_test_sleep_frame** (rc=1, 250 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life]
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
SLEEP FRAME: 14/15 passed
WARNING: 2828 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
PASS SF2 PLANTED FAULT: an hour fewer is another hash  [0x694ac50339c96ce6]
PASS SF9 leaving in the middle: no card, no paused tree  [{ "ok": true, "wake": 2883300 }]
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
SLEEP FRAME: 14/15 passed
WARNING: 2828 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_defeat_frame** (rc=0, 217 s)
```
PASS DI6 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
DEFEAT FRAME: 21/21 passed
```

**test_life_captive** (rc=0, 303 s)
```
PASS DF9 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
FIX DEFEAT: 21/21 passed (walks: keys 2, step 1)
```

**test_sleep_frame** (rc=1, 223 s)
```
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 109 ms, wait 56 ms]
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
SLEEP FRAME: 14/15 passed
(tail)
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS SF8 a load in the middle leaves the night behind  [ tick 2881860, saved 2881860, rests 5]
PASS SF2 PLANTED FAULT: an hour fewer is another hash  [0x694ac50339c96ce6]
PASS SF9 leaving in the middle: no card, no paused tree  [{ "ok": true, "wake": 2883300 }]
PASS SF10 zero script errors and zero orphan nodes  [errors=0 orphans=0 ]
SLEEP FRAME: 14/15 passed
```

**test_ten_screens_host** (rc=0, 55 s)
```
TEN SCREENS & HUD SUITE: PASS (20/20 passed, failed=0, 19124 ms)
```
