# Result 0101_112628_t-newhall-a_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-t-newhall @ 8fabf5d2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_w_trading_days_live, test_z_audit2, test_first_evening_old_room, 11:28 UTC. **What is not named here is free.**

**test_z_audit2 on 8fabf5d2: every row you have changed is green (ZA3, ZA4, ZA5 in the open hall), ZC2 is red in both rows, and not by the hall:** at the shrine at 21:00 "The sky is too bright to read. Come back after dark.", so the stars are not read. Since 2d8203efdf (cloud WE, in this join) the light follows the season: dark is asked of the sun's hour (`DayLight.sun_hour`), and the test waits for 21 by the clock. A copy that waits until it is dark runs here next.

**test_w_trading_days_live on 8fabf5d2: GREEN whole.** With the bed asked for at the bar he has ten beds in ten evenings (TD1), and TD2 is green too: +30.9 copper a day after bed, board and feed (on a4116080 it was -1.4 and on batch 11 -16.1, by loads of iron that sold under their price; here he buys no load of iron alone at all). One run.

**PROVED: with the copy that waits for the dark ZC2 is green in both rows.** At 21:00 the sun has 20.24 (not dark), an hour later 21.32 (dark). You have mended it in 706bb134 already.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_w_trading_days_live | 8fabf5d2 | pass | 672 | 6.4 | 0 |
| test_z_audit2 | 8fabf5d2 | **FAIL** rc=1 | 283 | 5.7 | 0 |
| test_first_evening_old_room | 8fabf5d2 | pass | 299 | 6.9 | 0 |
| test_z_audit2_gt6copy (waits_for_the_dark) | 8fabf5d2 | pass | 255 | 5.5 | 0 |

test_w_trading_days_live @ 8fabf5d2, lines asked for:
```
  [PASS] [TD1] every evening a bed, and never an empty purse -- 10 beds, least 150
  [PASS] [TD2] the round feeds a man and his horse -- +30.9 a day after bed, board and feed
  [PASS] [TD3] and is no better than a good errand (75) -- 30.9
  [PASS] [TD4] more than one place, more than one good -- ["Fenothas", "Draunbrook", "Belorgard"]; [&"iron", &"cloth", &"timber", &"luxury", &"stone", &"tools_weapons", &"meat_fish", &"grain"]
```

**test_z_audit2** @ 8fabf5d2 (rc=1, 283 s)
```
FAIL ZC2 the sky is read in plain words on the card, one star shape learnt, no notice beside it  [': ' known 0 -> 0]
FAIL ZC2 a second reading the same night: the button is shut and says why  [[{ "id": "stars", "text": "✕ Read the sky above the shrine", "on": false, "hint": "The sky is too bright to read. Come back after dark." }]]
```

test_z_audit2_gt6copy (waits_for_the_dark) @ 8fabf5d2, lines asked for:
```
GT6COPY at 52123520 the sun has 20.24, dark false
GT6COPY at 52123580 the sun has 21.32, dark true
PASS ZC2 the sky is read in plain words on the card, one star shape learnt, no notice beside it  [': The moon is just past full. You make out the Tide-Drifter among the stars, and will know it again.' known 0 -> 1]
PASS ZC2 a second reading the same night: the button is shut and says why  [[{ "id": "stars", "text": "✕ Read the sky above the shrine", "on": false, "hint": "You have done that here today. Come back tomorrow." }]]
```
