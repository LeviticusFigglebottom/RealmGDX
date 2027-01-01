# Result 0101_013204_t-player-nights-p4_gt5 (partial, 02:29 UTC, by GT5; 4 of 8)
- taken by GT5, 2027-01-01 02:05 UTC
- branch: claude/cloud-t-as-player-p4 @ 3260f088; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_n_weave_e2e | PASS | 435 | 6.0 | 0 | 2 |
| test_n_time_e2e | **red** (exit 1) | 274 | 5.1 | 0 | 0 |
| test_n_rv_words_e2e | **red** (exit 1) | 392 | 5.1 | 0 | 0 |
| test_n_waking_e2e | **red** (exit 1) | 425 | 4.9 | 0 | 0 |

Still to come: test_n_time_e2e_on_eb1142ca, test_n_time_e2e_as_before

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

## Notes
- test_n_evening_e2e, test_sit_in_inns, test_n_tavern_e2e, test_n_family_e2e: GT6 claimed them first.
- **test_n_time_e2e, 7 of 13 red, by the new hall and by the test's own path:** its to_flagon() (line 179) walks to the door and presses E there; with the hall the room is asked for at the bar, so there is no card, and TM03 to TM07, TM11 and TM12 follow. Its one row that uses the shared helper LJ.stand_for_rest (TM08) is green. Two more runs are coming: with REALM_TEST_AS_BEFORE=1, and a copy whose to_flagon() goes by LJ.stand_for_rest when the hall is there. test_n_weave_e2e is green.
- test_n_rv_words_e2e (22 of 23, NIGHT: 0 minutes slept) and test_n_waking_e2e (68 of 69, WK11) both go to the bar by LJ.stand_for_rest and still get no bed: that is the fault eb1142ca mends. The three red suites run on eb1142ca now; that answers more than the old beginning would for these two, so their runs as before are left out.
- GT10 has these three on eb1142ca (0101_022200_t-player2-nights-p4).
