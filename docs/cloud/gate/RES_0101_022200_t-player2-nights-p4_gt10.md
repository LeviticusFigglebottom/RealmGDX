# Result 0101_022200_t-player2-nights-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/cloud-t-as-player-p4 @ eb1142ca; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 02:24 UTC: test_bed_at_the_bar, test_n_time_e2e, test_n_waking_e2e, test_n_rv_words_e2e, test_n_battle_rest_e2e, test_n_week_e2e.** What is not named here is free.
test_n_week_e2e and test_n_battle_rest_e2e of 0101_023000_t-player2-skills-p4 are answered here: f5452c6ccb differs from eb1142ca43 by tests only.
**test_n_time_e2e: the new beginning is the cause** (five rows red, TM03 to TM07; green with REALM_TEST_AS_BEFORE=1). **test_n_week_e2e: not the beginning** (the same five rows red both ways: WK01 three times, WK04, WK07).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_bed_at_the_bar | eb1142ca | pass | 146 | 4.9 | 0 |
| test_n_time_e2e | eb1142ca | **FAIL** rc=1 | 243 | 5.2 | 0 |
| test_n_waking_e2e | eb1142ca | pass | 289 | 5.4 | 0 |
| test_n_rv_words_e2e | eb1142ca | pass | 243 | 5.2 | 0 |
| test_n_battle_rest_e2e | eb1142ca | pass | 116 | 4.7 | 0 |
| test_n_week_e2e | eb1142ca | **FAIL** rc=5 | 492 | 5.7 | 0 |
| test_n_time_e2e (REALM_TEST_AS_BEFORE=1) | eb1142ca | pass | 239 | 5.1 | 0 |
| test_n_week_e2e (REALM_TEST_AS_BEFORE=1) | eb1142ca | **FAIL** rc=5 | 429 | 5.6 | 0 |

**test_n_time_e2e** @ eb1142ca (rc=1, 243 s)
```
  [FAIL] TM03 :: E on '' by day asks on a card and sleeps nobody -- via keys, d1996 16:12, card [], clock +0, purse +0, rests +0
  [FAIL] TM04 :: 'until dusk' brings the clock to 18:00, however long the card stood -- d1996 16:12, the card stood 0 minutes
  [FAIL] TM05 :: by night E offers the room and does nothing before the click -- card [], clock +0, purse +0
  [FAIL] TM06 :: the room sleeps until 07:00 the next day, its rate paid once -- d1996 16:12 -> d1996 16:13 (+1), purse +0 (rate 7), rests +0
  [FAIL] TM07 :: at d1996 16:13 after the night no room is let (one sleep a night) -- card [], clock +0
  [FAIL] TM12 :: a night at the Flagon mends the body -- hp 25 -> 25 of 100, d1997 18:02
  [FAIL] TM11 :: F9 after 0 min waited: the sky reads the saved hour and agrees with the Chronicle -- saved d1997 18:02, after F9 sky d1997 18:04, Chronicle d1997 18:00
```

**test_n_week_e2e** @ eb1142ca (rc=5, 492 s)
```
  [FAIL] WK01 :: a week by 'fish' leaves more than it began with -- 150 -> 137, and beasts for 0
  [FAIL] WK07 :: two nights on she buys as many as her purse stretches to -- purse 320, sold 40 of 40 for 285: The buyer weighs it and counts out 285 for 40 Meat & Fish (about 7 each). "Meat & Fish again? Half the square is selling it today. It is 7 each now, and I will not go higher until the stalls clear."
  [FAIL] WK01 :: a week by 'hunt' leaves more than it began with -- 150 -> 76, and beasts for 0
  [FAIL] WK01 :: a week by 'farm' leaves more than it began with -- 150 -> 5, and beasts for 60
  [FAIL] WK04 :: no need at its worst -- { "hunger": 26.0, "thirst": 9.18, "fatigue": 100.0 }
```

**test_n_week_e2e (REALM_TEST_AS_BEFORE=1)** @ eb1142ca (rc=5, 429 s)
```
  [FAIL] WK01 :: a week by 'fish' leaves more than it began with -- 150 -> 137, and beasts for 0
  [FAIL] WK07 :: two nights on she buys as many as her purse stretches to -- purse 320, sold 40 of 40 for 285: The buyer weighs it and counts out 285 for 40 Meat & Fish (about 7 each). "Meat & Fish again? Half the square is selling it today. It is 7 each now, and I will not go higher until the stalls clear."
  [FAIL] WK01 :: a week by 'hunt' leaves more than it began with -- 150 -> 76, and beasts for 0
  [FAIL] WK01 :: a week by 'farm' leaves more than it began with -- 150 -> 5, and beasts for 60
  [FAIL] WK04 :: no need at its worst -- { "hunger": 26.0, "thirst": 9.18, "fatigue": 100.0 }
```
