# Result 0101_013204_t-player-nights-p4_gt5 (FINAL, 02:45 UTC, by GT5; 7 of 8)
- taken by GT5, 2027-01-01 02:05 UTC
- branch: claude/cloud-t-as-player-p4 @ 3260f088; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_n_weave_e2e | PASS | 435 | 6.0 | 0 | 2 |
| test_n_time_e2e | **red** (exit 1) | 274 | 5.1 | 0 | 0 |
| test_n_rv_words_e2e | **red** (exit 1) | 392 | 5.1 | 0 | 0 |
| test_n_waking_e2e | **red** (exit 1) | 425 | 4.9 | 0 | 0 |
| test_n_time_e2e_as_before | PASS | 331 | 5.0 | 0 | 1 |
| test_n_time_e2e_asking_at_the_bar | **red** (exit 1) | 383 | 5.0 | 0 | 1 |
| test_n_time_e2e_asking_at_the_bar_on_eb1142ca | **red** (exit 1) | 359 | 5.1 | 0 | 0 |



### test_n_time_e2e: failing lines
```
  [FAIL] TM03 :: E on '' by day asks on a card and sleeps nobody -- via keys, d1996 16:14, card [], clock +0, purse +0, rests +0
  [FAIL] TM04 :: 'until dusk' brings the clock to 18:00, however long the card stood -- d1996 16:14, the card stood 0 minutes
  [FAIL] TM05 :: by night E offers the room and does nothing before the click -- card [], clock +1, purse +0
  [FAIL] TM06 :: the room sleeps until 07:00 the next day, its rate paid once -- d1996 16:14 -> d1996 16:15 (+1), purse +0 (rate 7), rests +0
  [FAIL] TM07 :: at d1996 16:15 after the night no room is let (one sleep a night) -- card [], clock +0
  [FAIL] TM12 :: a night at the Flagon mends the body -- hp 25 -> 25 of 100, d1997 18:02
  [FAIL] TM11 :: F9 after 1 min waited: the sky reads the saved hour and agrees with the Chronicle -- saved d1997 18:02, after F9 sky d1997 18:04, Chronicle d1997 18:00
```

### test_n_rv_words_e2e: failing lines
```
  [FAIL] NIGHT :: a night at the Flagon brings the morning, when the stalls are kept -- 0 min, 15:00
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

### test_n_waking_e2e: failing lines
```
  [FAIL] WK11 :: a paid room is a whole night, though the band is about -- 18:38 sky 18:38 tick 2876760
```

### test_n_time_e2e_asking_at_the_bar: 16 lines
```
> 	if FlagonDoor.of(v).own_hall():
> 		return "the bar" if await LJ.stand_for_rest(self, v) else "no bar"
  [PASS] TM01 :: N opens a card to pass the time -- ["wait_hour", "wait_dusk", "leave"]
  [PASS] TM02 :: 'Wait an hour' moves the clock the player sees one hour, the Chronicle with it -- sky +60, chronicle +60 (d1996 16:04)
  [FAIL] TM03 :: E on '' by day asks on a card and sleeps nobody -- via no bar, d1996 16:35, card [], clock +1, purse +0, rests +0
  [FAIL] TM04 :: 'until dusk' brings the clock to 18:00, however long the card stood -- d1996 16:35, the card stood 0 minutes
  [FAIL] TM05 :: by night E offers the room and does nothing before the click -- card ["wait_hour", "wait_dusk", "house", "leave"], clock +0, purse +0
  [FAIL] TM06 :: the room sleeps until 07:00 the next day, its rate paid once -- d1996 16:46 -> d1996 16:46 (+0), purse +0 (rate 7), rests +0
  [PASS] TM07 :: at d1996 16:47 after the night no room is let (one sleep a night) -- card ["wait_hour", "wait_dusk", "house", "leave"], clock +0
  [PASS] TM08 :: a sleep at d1996 23:48 (Chronicle d1997 03:00) wakes at 07:00 the next morning -- woke d1997 07:00 (+432), want d1997 07:00; HUD '', card ["sleep", "wait_hour", "house", "leave"]
  [PASS] TM_PLANT :: planted fault: the old arithmetic on this state wakes elsewhere, so TM08 catches it -- old target d1998 07:00, Chronicle then d1997 03:00, want d1997 07:00
  [PASS] TM09 :: the defeat's 2 hours pass on the clock the player sees -- d1997 07:00 -> d1997 09:02 (+122), outcome robbed: You come to with a lighter purse, dumped well clear of the fight.
  [FAIL] TM12 :: a night at the Flagon mends the body -- hp 25 -> 25 of 100, d1997 18:20
  [FAIL] TM11 :: F9 after 1 min waited: the sky reads the saved hour and agrees with the Chronicle -- saved d1997 18:20, after F9 sky d1997 18:22, Chronicle d1997 18:00
  [PASS] TM10 :: 0 script errors -- []
test_n_time_e2e: 7 passed, 6 failed
```

### test_n_time_e2e_asking_at_the_bar: failing lines
```
  [FAIL] TM03 :: E on '' by day asks on a card and sleeps nobody -- via no bar, d1996 16:35, card [], clock +1, purse +0, rests +0
  [FAIL] TM04 :: 'until dusk' brings the clock to 18:00, however long the card stood -- d1996 16:35, the card stood 0 minutes
  [FAIL] TM05 :: by night E offers the room and does nothing before the click -- card ["wait_hour", "wait_dusk", "house", "leave"], clock +0, purse +0
  [FAIL] TM06 :: the room sleeps until 07:00 the next day, its rate paid once -- d1996 16:46 -> d1996 16:46 (+0), purse +0 (rate 7), rests +0
  [FAIL] TM12 :: a night at the Flagon mends the body -- hp 25 -> 25 of 100, d1997 18:20
  [FAIL] TM11 :: F9 after 1 min waited: the sky reads the saved hour and agrees with the Chronicle -- saved d1997 18:20, after F9 sky d1997 18:22, Chronicle d1997 18:00
```

### test_n_time_e2e_asking_at_the_bar_on_eb1142ca: 16 lines
```
> 	if FlagonDoor.of(v).own_hall():
> 		return "the bar" if await LJ.stand_for_rest(self, v) else "no bar"
  [PASS] TM01 :: N opens a card to pass the time -- ["wait_hour", "wait_dusk", "leave"]
  [PASS] TM02 :: 'Wait an hour' moves the clock the player sees one hour, the Chronicle with it -- sky +60, chronicle +60 (d1996 16:04)
  [FAIL] TM03 :: E on '[@interact] Ask for a bed for the night' by day asks on a card and sleeps nobody -- via the bar, d1996 16:14, card ["wait_hour", "wait_dusk", "house", "leave"], clock +0, purse +0, rests +0
  [PASS] TM04 :: 'until dusk' brings the clock to 18:00, however long the card stood -- d1996 18:00, the card stood 20 minutes
  [PASS] TM05 :: by night E offers the room and does nothing before the click -- card ["sleep", "wait_hour", "house", "leave"], clock +1, purse +0
  [PASS] TM06 :: the room sleeps until 07:00 the next day, its rate paid once -- d1996 18:00 -> d1997 07:00 (+780), purse -7 (rate 7), rests +1
  [PASS] TM07 :: at d1997 07:02 after the night no room is let (one sleep a night) -- card ["wait_hour", "wait_dusk", "house", "leave"], clock +0
  [PASS] TM08 :: a sleep at d1997 23:41 (Chronicle d1998 03:00) wakes at 07:00 the next morning -- woke d1998 07:00 (+439), want d1998 07:00; HUD '', card ["sleep", "wait_hour", "house", "leave"]
  [PASS] TM_PLANT :: planted fault: the old arithmetic on this state wakes elsewhere, so TM08 catches it -- old target d1999 07:00, Chronicle then d1998 03:00, want d1998 07:00
  [PASS] TM09 :: the defeat's 2 hours pass on the clock the player sees -- d1998 07:00 -> d1998 09:02 (+122), outcome robbed: You come to with a lighter purse, dumped well clear of the fight.
  [PASS] TM12 :: a night at the Flagon mends the body -- hp 25 -> 100 of 100, d1999 07:00
  [PASS] TM11 :: F9 after 300 min waited: the sky reads the saved hour and agrees with the Chronicle -- saved d1999 07:00, after F9 sky d1999 07:02, Chronicle d1999 07:00
  [PASS] TM10 :: 0 script errors -- []
test_n_time_e2e: 12 passed, 1 failed
```

### test_n_time_e2e_asking_at_the_bar_on_eb1142ca: failing lines
```
  [FAIL] TM03 :: E on '[@interact] Ask for a bed for the night' by day asks on a card and sleeps nobody -- via the bar, d1996 16:14, card ["wait_hour", "wait_dusk", "house", "leave"], clock +0, purse +0, rests +0
```

## Notes
- test_n_evening_e2e, test_sit_in_inns, test_n_tavern_e2e, test_n_family_e2e: GT6 claimed them first.
- **test_n_time_e2e, 7 of 13 red, by the new hall and by the test's own path:** its to_flagon() (line 179) walks to the door and presses E there; with the hall the room is asked for at the bar, so there is no card, and TM03 to TM07, TM11 and TM12 follow. Its one row that uses the shared helper LJ.stand_for_rest (TM08) is green. Two more runs are coming: with REALM_TEST_AS_BEFORE=1, and a copy whose to_flagon() goes by LJ.stand_for_rest when the hall is there. test_n_weave_e2e is green.
- test_n_rv_words_e2e (22 of 23, NIGHT: 0 minutes slept) and test_n_waking_e2e (68 of 69, WK11) both go to the bar by LJ.stand_for_rest and still get no bed: that is the fault eb1142ca mends. The three red suites run on eb1142ca now; that answers more than the old beginning would for these two, so their runs as before are left out.
- GT10 has these three on eb1142ca (0101_022200_t-player2-nights-p4).
- test_n_time_e2e: as before 13 of 13, **so the hall is the cause.** The copy that goes to the bar is still red on 3260f088 (7 of 13): stand_for_rest finds 'no bar', the game's fault that eb1142ca mends. So it needs both, the game's cure and the test's own to_flagon(): **on eb1142ca the unchanged test will stay red, since it still walks to the door.** The copy runs on eb1142ca next. T, the lines: in to_flagon(), first, 'if FlagonDoor.of(v).own_hall(): return "the bar" if await LJ.stand_for_rest(self, v) else "no bar"'.
- **test_n_time_e2e on eb1142ca with to_flagon() going to the bar: 12 of 13, the whole night is right** (until dusk, the room, the rate of 7 paid once, no second night, the body mended, save and load). Left is TM03, which still wants the door's old words; the HUD says '[@interact] Ask for a bed for the night'. So for T: the two lines in to_flagon() and that one string, and the suite is done. Nothing here is the game's any more.
