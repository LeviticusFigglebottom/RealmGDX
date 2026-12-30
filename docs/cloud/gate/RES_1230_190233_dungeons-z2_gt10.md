# Result 1230_190233_dungeons-z2_gt10 (complete, by GT10)
- branch: claude/prod-dungeons-r29-z @ e92107fb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 suites green, 3 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 10

1 name(s) not on the commit asked, not run.

**Taken by GT10, 19:07 UTC: test_country_rumours, test_life_dungeon_defeat, test_defeat_frame, test_sleep_frame, test_delve_settings, test_lord_bodies.** What is not named here is free. 

- **Green:** test_country_rumours, test_life_dungeon_defeat, test_delve_settings.
- **test_lord_bodies EVENT, one row of 379, red twice, NEW or not yet known to me:** the barrow king's clips guard, guard_walk and guard_side count into how tall he is. The suite is not on 86ae59887d. CREATURES has just asked for the same suite on prod-creatures-guard 0bbb6cf8c8, so the cure may be on its way.
- **test_sleep_frame SF1b: OLD, the TEST's** (road_life, spell_craft: RES_1230_idle_z-r29-tip-48c5fc53_gt10, with a cure tried there). On 86ae59887d SF1 was red too, by the people's hash after the third night: that rare one is old as well.
- **test_defeat_frame DF3:** 109 and 140 ms of CPU against 100 with other games beside it, green on 86ae59887d. **Alone on the box: green, but with 98 ms of 100**, so it has no room left here; 86ae59887d was not measured alone.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_rumours | e92107fb | pass | 142 | 4.9 | 0 |
| test_life_dungeon_defeat | e92107fb | pass | 468 | 5.9 | 0 |
| test_defeat_frame | e92107fb | **FAIL** rc=1 | 233 | 5.1 | 0 |
| test_sleep_frame | e92107fb | **FAIL** rc=1 | 249 | 5.1 | 0 |
| test_delve_settings | e92107fb | pass | 40 | 3.6 | 0 |
| test_lord_bodies | e92107fb | **FAIL** rc=1 | 118 | 3.5 | 0 |
| test_defeat_frame (once more) | e92107fb | **FAIL** rc=1 | 257 | 5.0 | 0 |
| test_sleep_frame (once more) | e92107fb | **FAIL** rc=1 | 269 | 5.2 | 0 |
| test_lord_bodies (once more) | e92107fb | **FAIL** rc=1 | 110 | 3.5 | 0 |
| test_defeat_frame (base) | 86ae5988 | pass | 227 | 4.9 | 0 |
| test_sleep_frame (base) | 86ae5988 | **FAIL** rc=1 | 237 | 4.9 | 0 |
| test_lord_bodies (base) | 86ae5988 | **NOT RUN** | 0 |  | 0 |
| test_defeat_frame (alone) | e92107fb | pass | 192 | 5.1 | 0 |

**test_defeat_frame** @ e92107fb (rc=1, 233 s)
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 109 ms, clock 109 ms, an hour's step 0.2 ms]
```

**test_sleep_frame** @ e92107fb (rc=1, 249 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
```

**test_lord_bodies** @ e92107fb (rc=1, 118 s)
```
  [FAIL] EVENT :: a clip his hall calls for never counts into how tall he is - 22 lords ["boss_barrow_king.json: guard", "boss_barrow_king.json: guard_walk", "boss_barrow_king.json: guard_side"]
SUMMARY 378 passed, 1 failed
```

**test_defeat_frame (once more)** @ e92107fb (rc=1, 257 s)
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 140 ms, clock 283 ms, an hour's step 0.1 ms]
```

**test_sleep_frame (once more)** @ e92107fb (rc=1, 269 s)
```
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
```

**test_lord_bodies (once more)** @ e92107fb (rc=1, 110 s)
```
  [FAIL] EVENT :: a clip his hall calls for never counts into how tall he is - 22 lords ["boss_barrow_king.json: guard", "boss_barrow_king.json: guard_walk", "boss_barrow_king.json: guard_side"]
SUMMARY 378 passed, 1 failed
```

**test_sleep_frame (base)** @ 86ae5988 (rc=1, 237 s)
```
FAIL SF1 sleeps and a wait behind the card leave the world the single call leaves  [2: { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 4112562445, "rests": 3, "hp": 100.0 } WANT { "hash": "0x9ffa421f40626469", "tick": 2878980, "purse": 609, "people": 3382736733, "rests": 3, "hp": 100.0 }]
FAIL SF1b and the same save, section by section  [3:PLYR/0/road_life, 3:PLYR/0/spell_craft]
FAIL SF3 no frame of the sleep, the wake, its save or the wait over 100 ms  [sleep 101 ms, wait 74 ms]
```

**test_lord_bodies (base)** @ 86ae5988 (rc=-2, 0 s)
```
no such suite on this commit
```
