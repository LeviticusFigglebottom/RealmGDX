# Result 0101_125308_interface-pq1-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-p4 @ 00abe216; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 12:57 UTC: test_every_script_loads, test_pad_first_hour, test_sk_sheet_live, test_sk_tree_page, test_ten_screens_host.** What is not named here is free.

**test_pad_first_hour, eight red rows; five of them are one thing: the pad test does not know the stall window.** (Read from the log's notes and the code, no copy run.)
- **H06 twice and H07 three times.** At stall 4 he stands 0.6 m off, the prompt says "Trade at the stall" and X is pressed. The test then asks `_card()`, which is null, and goes on to the next stall; but he no longer moves (11 to 24 m left at the other five). So something has taken his sticks, by all appearance the new window at the stall, which opened and stays open. It also swallows RB + L3, RT, RB + RT and LT. The next key, B, closes it (written down as "B dodges"), and from there on everything fights as it should: RT strikes in the other style. Cure in the test: `_stall` and `_buy_at_a_kept_stall` have to know the window, buy in it with the pad and leave it with B. Until then **nobody has shown that a pad can buy at a stall**, which is what H06 is for.
- **H12 (the road question), H09 (the horse), H11 (quick load 1.1 m off): older than your work.** They were red on QUESTS' joins of 31 Dec (0101_033434, 0101_042737). Your branch stands on a4116080 and has this test as it was before; cloud-z-p4 has H09 and H11 mended in it (fe5396de, 6cde182c).

**test_sk_sheet_live: SHL1 and SHL2 green (the keys reach the blade now), three red.**
- **SHL3 and SHL4: the page is right, the test reads the wrong leaf** (test_sk_sheet_live_gt9c). K opens the page on the leaf he left, `skills`; `YouBox` has no lines there. Set to the overview, the same page says "What ails you / You are hurt. / a healer, or a night's sleep", and with that one step SHL4 is green too. Two cures, yours to choose: the test goes back to the overview before it closes, or K always opens on the overview. For a hurt player the second has something to say for it: he presses K to see how he is, and sees his blades.
- SHL5: the staff-bearer's three best are Athletics, Blades and Riding, each "you have made a start", and the test wants Elements among them (printed on 1fe3c3e5). The merchant who was taken over reads as he should.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 00abe216 | pass | 146 | 3.7 | 0 |
| test_pad_first_hour | 00abe216 | **FAIL** rc=8 | 457 | 5.9 | 0 |
| test_sk_sheet_live | 00abe216 | **FAIL** rc=1 | 267 | 5.4 | 0 |
| test_sk_tree_page | 00abe216 | pass | 169 | 5.4 | 0 |
| test_ten_screens_host [--fixed-fps 30] | 00abe216 | pass | 60 | 3.7 | 0 |
| test_sk_sheet_live_gt9c (probe_what_K_opens) | 00abe216 | **FAIL** rc=1 | 259 | 5.2 | 0 |

**test_pad_first_hour** @ 00abe216 (rc=8, 457 s)
```
  FAIL [H12] the road question names the pad's A (no number keys) for a pad player -- []
  FAIL [H06] RB + L3 opens the wait card -- 
  FAIL [H06] steered by the sticks to a kept stall, X opens its card and the pad buys -- 
  FAIL [H07] RT strikes (simple style) -- IDLE
  FAIL [H07] RB + RT swings a heavy blow -- state IDLE heavy false
  FAIL [H07] LT raises the guard -- IDLE
  FAIL [H09] the horse is the player's (Bramble, from the road's start) -- 
  FAIL [H11] LB + Menu quick loads it: the hero is back where he was saved (walked 0.5 m on, 1.1 m off after the load; 'Journey restored.') -- 
```

**test_sk_sheet_live** @ 00abe216 (rc=1, 267 s)
```
FAIL SHL3 after a real blow the page says he is hurt  [63.9 of 100.0: You are hurt.]
FAIL SHL4 the save gives back what he was  [kept 63.9, now 63.9]
FAIL SHL5 a staff-bearer and a taken-over person read as themselves  [raw: [] []; Corwin of Rosaeholt, a merchant]
sk_sheet_live: 5 checks, 3 failed
```

**test_sk_sheet_live_gt9c (probe_what_K_opens)** @ 00abe216 (rc=1, 259 s)
```
FAIL SHL3 after a real blow the page says he is hurt  [63.9 of 100.0: You are hurt.]
FAIL SHL5 a staff-bearer and a taken-over person read as themselves  [raw: [] []; Corwin of Rosaeholt, a merchant]
sk_sheet_live: 5 checks, 2 failed
```

test_sk_sheet_live_gt9c (probe_what_K_opens) @ 00abe216, lines asked for:
```
PASS SHL1 K says who he is and what is his, in words  [14 lines, raw: []; planted: 1 lines without]
PASS SHL2 the keys open his best skill, and how he fights with it is within reach  [list true, 5 presses of the scroll key; last line 'Time to answer after a parry: 1.25 seconds. Strike the foe you parried within it and the blow lands much harder.']
GT9 before K: page <null>
GT9 after K: page CharacterScreen:<Control#4250205750940> tab skills YouBox YouBox:<VBoxContainer#4251665368661> lines 0
GT9 on the overview (tab overview): Bram Cooper | You grew up on a farm at the end of a lane, and drove cattle on the old roads when you were young. You sold your sword to whoever paid, and learned to fight with sword and shield. You came here to be free of a debt you could not pay. | Few people in Belorgard know you yet. | What ails you | ◆  You are hurt. | a healer, or a night's sleep | What you do best | Blades | you know the work | Athletics | you have made a start | Riding | you have made a start | What is yours | Steel armin
FAIL SHL3 after a real blow the page says he is hurt  [63.9 of 100.0: You are hurt.]
PASS SHL4 the save gives back what he was  [kept 63.9, now 63.9]
FAIL SHL5 a staff-bearer and a taken-over person read as themselves  [raw: [] []; Corwin of Rosaeholt, a merchant]
```
