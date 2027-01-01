# Result 0101_032502_t-player5-nights-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/cloud-t-as-player-p4 @ 7250ded8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 03:16 UTC: test_hungry_night, test_inn_purse, test_key_as_told, test_n_fix_barrel_dog, test_n_tavern_e2e, test_n_time_e2e, test_night_in_the_hall, test_sleep_frame.** What is not named here is free.

**test_n_fix_barrel_dog, test_hungry_night, test_key_as_told and test_inn_purse are green.**

**test_n_tavern_e2e: still the card of the first line (GT6's cause, 02:57 UTC), because the new helper is never connected here.** (Corrected 04:41 UTC; I had written that it came too late.) `_read_on` is connected in `LifeJourney.begin`, and this suite does not begin there: it has its journey from `_boot` in test_n_week_e2e.gd:461. Its log has no "(he reads the card, and goes on)" at all; test_life_regard, which begins by LifeJourney, has one. So from the second evening "Go on" holds every key to the end. The same with REALM_TEST_AS_BEFORE=1: not the hall.
Cure: call the helper at the end of `_boot` too (it is static: `LJ._read_on(self, launcher)`). **The same `_boot` serves or is copied in fourteen suites of scenes/valley/n/tests:** angling, bread_eases, cold, fights, hands, home_inside, horse, hunt, mixed_week, month, orders, tavern, upland, week. Any of them that plays into a second evening can meet the card.

**test_n_time_e2e: TM07 alone, as on 8e61c48b** (0101_025802_t-player3-more-p4_gt9 has the reason: no second room is let, as the rule wants, but by no card at all where the row asks for one).
On this sha TM07 is red with REALM_TEST_AS_BEFORE=1 too (on 8e61c48b it was green so): since every suite asks at the bar now, the old beginning gives no card either. **test_night_in_the_hall is green.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_hungry_night | 7250ded8 | pass | 371 | 5.6 | 0 |
| test_inn_purse | 7250ded8 | pass | 177 | 6.6 | 0 |
| test_key_as_told | 7250ded8 | pass | 367 | 5.2 | 0 |
| test_n_fix_barrel_dog | 7250ded8 | pass | 209 | 5.1 | 0 |
| test_n_tavern_e2e [--fixed-fps 60] | 7250ded8 | **FAIL** rc=7 | 181 | 5.1 | 0 |
| test_n_time_e2e | 7250ded8 | **FAIL** rc=1 | 277 | 5.2 | 0 |
| test_night_in_the_hall | 7250ded8 | pass | 243 | 5.6 | 0 |
| test_sleep_frame | 7250ded8 | pass | 279 | 5.4 | 0 |
| test_n_tavern_e2e (AS_BEFORE=1) [--fixed-fps 60] | 7250ded8 | **FAIL** rc=7 | 213 | 5.1 | 0 |
| test_n_time_e2e (AS_BEFORE=1) | 7250ded8 | **FAIL** rc=1 | 257 | 5.2 | 0 |

**test_n_tavern_e2e [--fixed-fps 60]** @ 7250ded8 (rc=7, 181 s)
```
  [FAIL] TV05 :: three ballads a night, praise one night and mockery the next -- [["song:old", "song:praise", "song:town"], []]
  [FAIL] TV05 :: the crowd hears which it is -- ["You clear your throat; 11 folk drift over to hear.", "You strike up \"Long Live Cedric of Selibrook\", and everybody goes quiet for the first verse.", "You give his name its full weight, and a pike butt beats the time.", "You end on a merry one, and the hat goes round."]
  [FAIL] TV05 :: the guard minds the mockery and likes the praise; the folk laugh -- { "praise": { "sung": true, "guard": 30, "folk": 20, "ng": 1, "nf": 4, "heard": true }, "mock": { "sung": false, "guard": 0, "folk": 0, "ng": 3, "nf": 6, "heard": true } }
  [FAIL] TV04 :: F5 and F9: the shut table and the songs are remembered -- 36200 ["praise"]
  [FAIL] TV04 :: some days later the table is open to him again
  [FAIL] TV06 :: his own deed is a song; who had not heard of it now has -- { "event": 648518346341351429, "title": "The Fall of Gorm Ironhand" }; 8 had not heard, 0 now have; An hour on the barrel: 8 copper in tips from a crowd of 15. They ask you for it again.
  [FAIL] TV06 :: the next night they have heard it -- , tips the first night 8
```

**test_n_time_e2e** @ 7250ded8 (rc=1, 277 s)
```
  [FAIL] TM07 :: at d1997 07:01 after the night no room is let (one sleep a night) -- card [], clock +0
```

**test_n_tavern_e2e (AS_BEFORE=1) [--fixed-fps 60]** @ 7250ded8 (rc=7, 213 s)
```
  [FAIL] TV05 :: three ballads a night, praise one night and mockery the next -- [["song:old", "song:praise", "song:town"], []]
  [FAIL] TV05 :: the crowd hears which it is -- ["You clear your throat; 11 folk drift over to hear.", "You strike up \"Long Live Cedric of Selibrook\", and everybody goes quiet for the first verse.", "You give his name its full weight, and a pike butt beats the time.", "You end on a merry one, and the hat goes round."]
  [FAIL] TV05 :: the guard minds the mockery and likes the praise; the folk laugh -- { "praise": { "sung": true, "guard": 30, "folk": 20, "ng": 1, "nf": 4, "heard": true }, "mock": { "sung": false, "guard": 0, "folk": 0, "ng": 3, "nf": 6, "heard": true } }
  [FAIL] TV04 :: F5 and F9: the shut table and the songs are remembered -- 36200 ["praise"]
  [FAIL] TV04 :: some days later the table is open to him again
  [FAIL] TV06 :: his own deed is a song; who had not heard of it now has -- { "event": 648518346341351429, "title": "The Fall of Gorm Ironhand" }; 8 had not heard, 0 now have; An hour on the barrel: 8 copper in tips from a crowd of 15. They ask you for it again.
  [FAIL] TV06 :: the next night they have heard it -- , tips the first night 8
```

**test_n_time_e2e (AS_BEFORE=1)** @ 7250ded8 (rc=1, 257 s)
```
  [FAIL] TM07 :: at d1997 07:00 after the night no room is let (one sleep a night) -- card [], clock +0
```
