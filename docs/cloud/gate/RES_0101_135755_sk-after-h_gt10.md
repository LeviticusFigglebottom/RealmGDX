# Result 0101_135755_sk-after-h_gt10 (FINAL, complete, by GT10)
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **11 suites green, 5 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 13

3 name(s) not on the commit asked, not run.

**Taken by GT10, 14:04 UTC: test_road_life_journey, test_rumours_journey, test_land_inn, test_land_killed, test_beast_alarm, test_we_beast_fear_e2e, test_we_front_e2e, test_we_shelter_journey, test_foes_come, test_struck_people, test_sk_people_harm, test_sk_magic_bodies, test_sk_house_burns, test_db_bosses_e2e, test_db_after_reach, test_ride_to_barrow.** What is not named here is free.
Rows marked (base) are on the named head 66d7fd8655, as you asked. test_rumours_journey is green here (15 of 15); it was red on 6417480562.
test_land_inn, test_land_killed and test_beast_alarm do not exist on the named head 66d7fd8655. **test_land_killed and test_beast_alarm: red once, green the second time** (chance or a full box). test_land_inn: red twice, LI2 and LI4 in the repeat.
test_sk_magic_bodies: red once (MB7), green the second time, green on the named head: chance.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_road_life_journey | 070e4a28 | pass | 610 | 5.7 | 0 |
| test_rumours_journey | 070e4a28 | pass | 704 | 5.8 | 0 |
| test_land_inn | 070e4a28 | **FAIL** rc=1 | 373 | 5.8 | 0 |
| test_land_killed | 070e4a28 | **FAIL** rc=1 | 349 | 5.9 | 0 |
| test_beast_alarm | 070e4a28 | **FAIL** rc=1 | 524 | 6.0 | 0 |
| test_we_beast_fear_e2e [--fixed-fps 60] | 070e4a28 | pass | 403 | 5.8 | 0 |
| test_we_front_e2e | 070e4a28 | pass | 371 | 5.8 | 0 |
| test_we_shelter_journey | 070e4a28 | pass | 305 | 5.7 | 0 |
| test_foes_come | 070e4a28 | pass | 522 | 5.4 | 0 |
| test_struck_people | 070e4a28 | pass | 211 | 5.2 | 0 |
| test_sk_people_harm | 070e4a28 | pass | 297 | 5.7 | 0 |
| test_sk_magic_bodies | 070e4a28 | **FAIL** rc=1 | 343 | 5.9 | 0 |
| test_sk_house_burns | 070e4a28 | pass | 251 | 5.4 | 0 |
| test_db_bosses_e2e | 070e4a28 | pass | 233 | 6.0 | 0 |
| test_db_after_reach | 070e4a28 | **FAIL** rc=1 | 409 | 6.7 | 0 |
| test_ride_to_barrow | 070e4a28 | pass | 267 | 5.7 | 0 |
| test_land_inn (once more) | 070e4a28 | **FAIL** rc=1 | 383 | 5.8 | 0 |
| test_land_killed (once more) | 070e4a28 | pass | 404 | 5.7 | 0 |
| test_beast_alarm (once more) | 070e4a28 | pass | 560 | 6.0 | 0 |
| test_sk_magic_bodies (once more) | 070e4a28 | pass | 335 | 5.7 | 0 |
| test_db_after_reach (once more) | 070e4a28 | **FAIL** rc=1 | 488 | 7.1 | 0 |
| test_land_inn (base) | 66d7fd86 | **NOT RUN** | 0 |  | 0 |
| test_sk_magic_bodies (base) | 66d7fd86 | pass | 339 | 5.5 | 0 |
| test_db_after_reach (base) | 66d7fd86 | **FAIL** rc=1 | 307 | 6.9 | 0 |
| test_land_killed (base) | 66d7fd86 | **NOT RUN** | 0 |  | 0 |
| test_beast_alarm (base) | 66d7fd86 | **NOT RUN** | 0 |  | 0 |

**test_land_inn** @ 070e4a28 (rc=1, 373 s)
```
FAIL LI2 killed, and the body lies on the inn's floor  [down false, now on_foot, body at [0.0, -999.0, 0.0], floor 24.56, the boards there nan; said ["Mind that blade!", "What are you doing? Put that away!", "Easy, now! Easy!", "What are you doing? Put that away!", "Easy, now! Easy!", "What are you doing? Put that away!", "Easy, now! Easy!", "Mind that blade!", "Easy, now! Easy!", "What are you doing? Put that away!", "Mind that blade!", "What are you doing? Put that away!", "Mind that blade!", "Mind that blade!"]; last swing { "hit": false, "skill_reach_add_m": 0.12, "reach_m": 1.67, "arc_deg": 140.0, "lunge_m": 0.23337185382843, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "resident:2025901170833206932", "contact_gap_m": -0.08933698385954, "contact_c]
FAIL LI4 the next evening others sit there, the dead one does not  [14 there]
LAND INN: 2 FAILED
SUMMARY 4/6
```

**test_land_killed** @ 070e4a28 (rc=1, 349 s)
```
FAIL LK4 the key searches the body  [[@interact] Take what Ari Elging has on them]
FAIL LK8 one of the Chronicle's own is up and away with a wound  [none, hurt {  }]
LAND KILLED: 2 FAILED
SUMMARY 14/16
```

**test_beast_alarm** @ 070e4a28 (rc=1, 524 s)
```
FAIL BA7 by night: 15 about, those asleep sleep on, no lantern left in the lane  [["in", "in", "in", "in", "in", "in", "in", "in", "in", "in", "in", "in", "in", "in", "start"]]
BEAST ALARM: 1 FAILED
SUMMARY 21/22
```

**test_sk_magic_bodies** @ 070e4a28 (rc=1, 343 s)
```
FAIL MB7 a sigil and a wall come back from a save, are drawn and run on  [before [{ "id": 2, "site_id": "world", "substance": "heat", "pos": (-44.197, 20.75, 165.999), "dir": (0.0, 0.0, 1.0) }] [{ "id": 2, "site_id": "world", "substance": "earth", "pos": (-41.797, 20.76, 163.681), "dir": (1.0, 0.0, -0.01) }], after [{ "id": 2, "site_id": "world", "substance": "heat", "pos": (-44.197, 20.75, 165.999), "dir": (0.0, 0.0, 1.0) }] [{ "id": 2, "site_id": "world", "substance": "earth", "pos": (-41.797, 20.76, 163.681), "dir": (1.0, 0.0, -0.01) }]; steps 1677 -> 1573; drawn false, wall bodies 1]
sk_magic_bodies: 11 checks, 1 failed
```

**test_db_after_reach** @ 070e4a28 (rc=1, 409 s)
```
  [FAIL] AR5 :: a resident tells of the change, naming the place -- title=The Unhallowed Gall of Belabrook
```

**test_land_inn (once more)** @ 070e4a28 (rc=1, 383 s)
```
FAIL LI2 killed, and the body lies on the inn's floor  [down false, now on_foot, body at [0.0, -999.0, 0.0], floor 24.56, the boards there nan; said ["Mind that blade!", "What are you doing? Put that away!", "Easy, now! Easy!", "What are you doing? Put that away!", "Easy, now! Easy!", "What are you doing? Put that away!", "Easy, now! Easy!", "Mind that blade!", "Mind that blade!", "Mind that blade!", "Mind that blade!", "What are you doing? Put that away!", "Easy, now! Easy!", "What are you doing? Put that away!"]; last swing { "hit": false, "skill_reach_add_m": 0.12, "reach_m": 1.67, "arc_deg": 140.0, "lunge_m": 0.22065830230713, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "resident:2025901170833206932", "contact_gap_m": -0.08750592917204, "contact_c]
FAIL LI4 the next evening others sit there, the dead one does not  [14 there]
LAND INN: 2 FAILED
SUMMARY 4/6
```

**test_db_after_reach (once more)** @ 070e4a28 (rc=1, 488 s)
```
  [FAIL] AR5 :: a resident tells of the change, naming the place -- title=The Unhallowed Gall of Belabrook
```

**test_land_inn (base)** @ 66d7fd86 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_db_after_reach (base)** @ 66d7fd86 (rc=1, 307 s)
```
  [FAIL] AR5 :: a resident tells of the change, naming the place -- title=The Unhallowed Gall of Ithenholt
  [FAIL] AR8 :: the town says it was emptied again
```

**test_land_killed (base)** @ 66d7fd86 (rc=-2, 0 s)
```
no such suite on this commit
```

**test_beast_alarm (base)** @ 66d7fd86 (rc=-2, 0 s)
```
no such suite on this commit
```
