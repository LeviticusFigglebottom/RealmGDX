# Result 0101_013204_t-player-nights-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/cloud-t-as-player-p4 @ c18a6c04; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 3 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 1

Run on the tip c18a6c0493 (four suites that ask for the old room by name, more than 3260f0880a). A red suite is played once more with REALM_TEST_AS_BEFORE=1.
**Taken by GT10, 02:06 UTC: test_n_waking_e2e, test_n_rv_words_e2e, test_n_time_e2e, test_n_weave_e2e.** What is not named here is free.
The three reds are the bed at the bar's end, which T has cured since: they go on, with both beginnings, on eb1142ca43 (0101_022200_t-player2-nights-p4).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_waking_e2e | c18a6c04 | **FAIL** rc=1 | 301 | 5.4 | 0 |
| test_n_rv_words_e2e | c18a6c04 | **FAIL** rc=1 | 307 | 5.2 | 0 |
| test_n_time_e2e | c18a6c04 | **FAIL** rc=1 | 229 | 5.3 | 0 |
| test_n_weave_e2e | c18a6c04 | pass | 335 | 6.4 | 0 |

**test_n_waking_e2e** @ c18a6c04 (rc=1, 301 s)
```
  [FAIL] WK11 :: a paid room is a whole night, though the band is about -- 18:21 sky 18:21 tick 2876760
```

**test_n_rv_words_e2e** @ c18a6c04 (rc=1, 307 s)
```
  [FAIL] NIGHT :: a night at the Flagon brings the morning, when the stalls are kept -- 0 min, 15:00
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

**test_n_time_e2e** @ c18a6c04 (rc=1, 229 s)
```
  [FAIL] TM03 :: E on '' by day asks on a card and sleeps nobody -- via keys, d1996 16:11, card [], clock +0, purse +0, rests +0
  [FAIL] TM04 :: 'until dusk' brings the clock to 18:00, however long the card stood -- d1996 16:11, the card stood 0 minutes
  [FAIL] TM05 :: by night E offers the room and does nothing before the click -- card [], clock +0, purse +0
  [FAIL] TM06 :: the room sleeps until 07:00 the next day, its rate paid once -- d1996 16:11 -> d1996 16:11 (+0), purse +0 (rate 7), rests +0
  [FAIL] TM07 :: at d1996 16:11 after the night no room is let (one sleep a night) -- card [], clock +1
  [FAIL] TM12 :: a night at the Flagon mends the body -- hp 25 -> 25 of 100, d1997 18:02
  [FAIL] TM11 :: F9 after 0 min waited: the sky reads the saved hour and agrees with the Chronicle -- saved d1997 18:02, after F9 sky d1997 18:03, Chronicle d1997 18:00
```
