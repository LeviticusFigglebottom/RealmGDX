# RES 0101_013204_t-player-nights-p4_gt7
- **in work, 3 to go**, GT7, 2027-01-01 02:44 UTC. claude/cloud-t-as-player-p4 3260f0880. **Taken by GT7, 02:06 UTC: test_n_rv_words_e2e, test_n_time_e2e, test_n_weave_e2e, test_n_waking_e2e.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 7 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**test_n_time_e2e (TM03 to TM12) and test_n_rv_words_e2e (NIGHT): the bed is asked for where it no longer is.** Both go to the forecourt, two steps out from the Flagon's door (`to_flagon`, test_n_time_e2e.gd:177), and press E for the card with the room; there the HUD offers nothing now (prompt ''). In the hall of a player's journey the night is had of Marta inside. That one can sleep there is shown by test_first_evening_hall (EH1 to EH4, green on 730889661 and 1e4043fb0). So the two drivers need the way in: through the door, Marta, `flagon:room`, `flagon:room_take`. Every row behind the first follows from it. The same suites with REALM_TEST_AS_BEFORE=1 stand below.
**02:23 UTC, with the old beginning (REALM_TEST_AS_BEFORE=1): test_n_rv_words_e2e is green; test_n_time_e2e has one red row left,** TM07 (after the night no room is let, one sleep a night: card [], clock +1). So the hall is the cause of all the others, and TM07 is a thing of its own. test_n_waking_e2e was killed for memory and runs again; WK11 was red already in the killed run.
**test_n_waking_e2e WK11 is the same thing** (a paid room, and no night passes). All three red suites run once more on T's newer commit eb1142ca4, where the bed at the bar's end can be asked for ("on the newer eb1142ca4" below).
**test_n_time_e2e on eb1142ca4: the same seven rows** (TM03 to TM07, TM11, TM12). The cure for the bed at the bar's end does not reach it, because this suite never goes in: `to_flagon` stops two steps out from the door. Killed runs (-9) among the rows below are mine: three games at once, a wrong reckoning, since mended.

## Red
- `test_n_rv_words_e2e` rc 1, 273 s, 0 SCRIPT ERROR, peak 5139 MB, 1 beside at start
    - [FAIL] NIGHT :: a night at the Flagon brings the morning, when the stalls are kept -- 0 min, 15:00
- `test_n_time_e2e` rc 1, 193 s, 0 SCRIPT ERROR, peak 5101 MB, 1 beside at start
    - [FAIL] TM03 :: E on '' by day asks on a card and sleeps nobody -- via keys, d1996 16:11, card [], clock +0, purse +0, rests +0
    - [FAIL] TM04 :: 'until dusk' brings the clock to 18:00, however long the card stood -- d1996 16:11, the card stood 0 minutes
    - [FAIL] TM05 :: by night E offers the room and does nothing before the click -- card [], clock +0, purse +0
    - [FAIL] TM06 :: the room sleeps until 07:00 the next day, its rate paid once -- d1996 16:11 -> d1996 16:11 (+0), purse +0 (rate 7), rests +0
    - [FAIL] TM07 :: at d1996 16:11 after the night no room is let (one sleep a night) -- card [], clock +1
    - [FAIL] TM12 :: a night at the Flagon mends the body -- hp 25 -> 25 of 100, d1997 18:02
    - [FAIL] TM11 :: F9 after 0 min waited: the sky reads the saved hour and agrees with the Chronicle -- saved d1997 18:02, after F9 sky d1997 18:03, Chronicle d1997 18:00
- `test_n_waking_e2e` rc -9 (killed, memory?), 225 s, 0 SCRIPT ERROR, peak 4986 MB, 1 beside at start
    - [FAIL] WK11 :: a paid room is a whole night, though the band is about -- 18:21 sky 18:21 tick 2876760
- `test_n_waking_e2e` rc 1, 263 s, 0 SCRIPT ERROR, peak 5129 MB, 0 beside at start
    - [FAIL] WK11 :: a paid room is a whole night, though the band is about -- 18:21 sky 18:21 tick 2876760
- `test_n_time_e2e:REALM_TEST_AS_BEFORE=1` rc 1, 247 s, 0 SCRIPT ERROR, peak 4944 MB, 2 beside at start
    - [FAIL] TM07 :: at d1997 07:00 after the night no room is let (one sleep a night) -- card [], clock +1
- `test_n_rv_words_e2e:on the newer eb1142ca4` rc -9 (killed, memory?), 135 s, 0 SCRIPT ERROR, peak 4736 MB, 2 beside at start
    - no FAIL line; last lines:
    - Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
    - == lane N review, words: gossip, where a thief stands, the verdict on the court's card ==
    - region settlement hamlet_1 "Halafell" at (160, -680): fish, strand round well_square, 29 buildings, fenfolk, lakeland
    - region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
    - region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
    -   [PASS] BOOT :: New Journey through the wizard reaches the walked valley
- `test_n_waking_e2e:REALM_TEST_AS_BEFORE=1` rc -9 (killed, memory?), 225 s, 0 SCRIPT ERROR, peak 4981 MB, 1 beside at start
    - no FAIL line; last lines:
    - region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
    - region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
    -    208 s [PASS] WK03 :: F9 brings the card back, the same party over him -- { "stage": "woken", "mode": "sleep", "src": "band", "grp": "band", "found": 0, "hound": 0, "horse": 0, "dist": 14, "count": 4, "woke": 2878830, "wake": 2878980, "sl
    -    208 s [PASS] WK14 :: and the road's day -- 1999, 1999
    -    208 s [PASS] WK03 :: the same minute on the sky and the Chronicle, the same health -- 04:33 sky 04:33 tick 2878800, woke 04:30, hp 88.5 -> 88.5
    -    209 s [PASS] WK08 :: armed men stand on the field, the card is shut -- 4 band
- `test_n_time_e2e:on the newer eb1142ca4` rc 1, 258 s, 0 SCRIPT ERROR, peak 5048 MB, 2 beside at start
    - [FAIL] TM03 :: E on '' by day asks on a card and sleeps nobody -- via keys, d1996 16:15, card [], clock +1, purse +0, rests +0
    - [FAIL] TM04 :: 'until dusk' brings the clock to 18:00, however long the card stood -- d1996 16:15, the card stood 0 minutes
    - [FAIL] TM05 :: by night E offers the room and does nothing before the click -- card [], clock +0, purse +0
    - [FAIL] TM06 :: the room sleeps until 07:00 the next day, its rate paid once -- d1996 16:15 -> d1996 16:16 (+1), purse +0 (rate 7), rests +0
    - [FAIL] TM07 :: at d1996 16:16 after the night no room is let (one sleep a night) -- card [], clock +0
    - [FAIL] TM12 :: a night at the Flagon mends the body -- hp 25 -> 25 of 100, d1997 18:02
    - [FAIL] TM11 :: F9 after 0 min waited: the sky reads the saved hour and agrees with the Chronicle -- saved d1997 18:02, after F9 sky d1997 18:03, Chronicle d1997 18:00

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_n_weave_e2e | 3260f0880 | pass | 283 | 6.2 | yes |
| test_n_rv_words_e2e -- REALM_TEST_AS_BEFORE=1 | 3260f0880 | pass | 259 | 5.1 | 0 |
