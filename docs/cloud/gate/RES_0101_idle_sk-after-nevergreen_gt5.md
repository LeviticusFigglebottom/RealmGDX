# Result 0101_idle_sk-after-nevergreen_gt5 (FINAL, 17:47 UTC, by GT5; 19 of 18)
- taken by GT5, 2027-01-01 15:38 UTC
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_camp_wrong_e2e | PASS | 227 | 4.4 | 0 | 0 |
| test_common_things | PASS | 101 | 3.6 | 0 | 0 |
| test_db_barrow_e2e | **red** (exit 1) | 236 | 5.2 | 0 | 0 |
| test_dg_bodies_steep | **red** (exit 1) | 474 | 3.9 | 0 | 0 |
| test_db_barrow_e2e_again | **red** (exit 1) | 291 | 5.2 | 0 | 0 |
| test_dg_perils_beasts_e2e | **red** (exit 1) | 565 | 5.6 | 0 | 2 |
| test_ease_after_bout | **red** (exit 1) | 309 | 5.0 | 0 | 1 |
| test_guild_live | **red** (exit 1) | 447 | 5.4 | 0 | 1 |
| test_ease_after_bout_again | PASS | 284 | 4.9 | 0 | 1 |
| test_guild_live_what_the_card_says | **red** (exit 1) | 430 | 5.4 | 0 | 1 |
| test_kin_greets_servant | PASS | 973 | 5.5 | 0 | 0 |
| test_life_lines | PASS | 279 | 5.0 | 0 | 0 |
| test_n_country_family | PASS | 217 | 3.6 | 0 | 0 |
| test_n_country_family_e2e | PASS | 589 | 5.3 | 0 | 1 |
| test_life_thief_country | PASS | 1075 | 5.8 | 0 | 1 |
| test_n_hall_board | PASS | 67 | 3.7 | 0 | 0 |
| test_pleas_left | PASS | 667 | 5.6 | 0 | 1 |
| test_pack_whole_e2e | **red** (exit 1) | 390 | 5.5 | 0 | 0 |
| test_pleas_chronicle | **red** (exit 4) | 530 | 5.2 | 0 | 0 |



### test_db_barrow_e2e: failing lines
```
  [FAIL] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
SUMMARY: 13/14 PASS, 1 FAIL
```

### test_dg_bodies_steep: failing lines
```
FAIL ST2 hillfort down_back 112 to its things  [act:read at (1.4, 3.0, 19.8), he at (2.2, 2.1, 10.9)]
```

### test_db_barrow_e2e_again: failing lines
```
  [FAIL] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
SUMMARY: 13/14 PASS, 1 FAIL
```

### test_dg_perils_beasts_e2e: failing lines
```
  [FAIL] COME :: beasts raid the place within 200 days (holds false, with the fault false)
```

### test_ease_after_bout: failing lines
```
FAIL EA1 in the country, death: a foe before him, on guard true, locked on to ''
EASE AFTER BOUT: 1 FAILED
```

### test_guild_live: failing lines
```
FAIL GU4 a real order from the hall's board, brought and paid  [{ "id": "t_wall", "good": "stone", "qty": 4, "until": 36203, "pay": 84, "taken": 1, "sid": 216172782113783841, "who": "Una Eyvling", "over": 1 }, 0 copper]
GUILD: 1 FAILED
```

### test_guild_live_what_the_card_says: 5 lines
```
PASS GU2 nobody speaks of a member yet, the board is shut, dues are for members  [9 rows, board { "id": "service:buyer", "text": "See the orders on the hall\'s board", "enabled": false, "hint": "The board hangs with its face to the wall. It is for those on the roll." }, "Dues are for those on the roll. Join first."]
    the board: The Hall of the Worshipful Company | Una Svartung |  | Una Eyvling has left word with the buyer: "The back wall has slumped and the wind walks in as it likes. A few good stones would stop it." 4 of Stone, within 6 days. It pays 84 coppers. | Wanted | 4 Stone for Una Eyvling |  |  | The full worth of it, however full the stalls are. A promise is remembered, kept or not. | No harm done: somebody els
PROBE before give: ["The Hall of the Worshipful Company | Una Svartung |  | \"I will tell them,\" says the buyer, and makes a mark in the ledger.\n\nYou have promised Una Eyvling 4 of Stone within 6 days. You carry 3. | Wanted | 4 Stone for Una Eyvling |  |  | You carry 3 of 4 |  | ", ["service:buyer:give", "back"], { "rent_until": -1, "hens": 0, "goats": 0, "fed_day": -1, "eggs": 0, "milk": 0, "caught": 0, "dug": 0, "hunted": 0, "harvested": 0, "best_g": 0, "scraps": 0, "sold": {  }, "order_next": 36199, "order": { "id": "t_wall", "good": "stone", "qty": 4, "until": 36203, "pay": 84, "taken": 1, "sid": 216172782113783841, "who": "Una Eyvling", "over": 1 } }, 350]
PROBE after give, clicked false: ["The Hall of the Worshipful Company | Una Svartung |  | \"I will tell them,\" says the buyer, and makes a mark in the ledger.\n\nYou have promised Una Eyvling 4 of Stone within 6 days. You carry 3. | Wanted | 4 Stone for Una Eyvling |  |  | You carry 3 of 4 |  | ", ["service:buyer:give", "back"], { "rent_until": -1, "hens": 0, "goats": 0, "fed_day": -1, "eggs": 0, "milk": 0, "caught": 0, "dug": 0, "hunted": 0, "harvested": 0, "best_g": 0, "scraps": 0, "sold": {  }, "order_next": 36199, "order": { "id": "t_wall", "good": "stone", "qty": 4, "until": 36203, "pay": 84, "taken": 1, "sid": 216172782113783841, "who": "Una Eyvling", "over": 1 } }, 350]
FAIL GU4 a real order from the hall's board, brought and paid  [{ "id": "t_wall", "good": "stone", "qty": 4, "until": 36203, "pay": 84, "taken": 1, "sid": 216172782113783841, "who": "Una Eyvling", "over": 1 }, 0 copper]
```

### test_guild_live_what_the_card_says: failing lines
```
FAIL GU4 a real order from the hall's board, brought and paid  [{ "id": "t_wall", "good": "stone", "qty": 4, "until": 36203, "pay": 84, "taken": 1, "sid": 216172782113783841, "who": "Una Eyvling", "over": 1 }, 0 copper]
GUILD: 1 FAILED
```

### test_pack_whole_e2e: failing lines
```
CHECK FAIL PW3 the prompt names the place and its kind: [@interact] Go down into The Black Diggings of Sawyer / Well within your strength. / Droppings and a reek of nests. / An old peat cutting; a den, three chambers past the mouth: a few minutes' work 
TEST pack_whole_play FAIL (31 checks, 1 failed)
CHECK FAIL part play, a start of its own with the mod on: ends with 1 after 389 s 
TEST pack_whole_e2e FAIL (1 checks, 1 failed)
```

### test_pleas_chronicle: failing lines
```
FAIL PC1 feud: never opened here -- 
FAIL PC1 missing_person: never opened here -- 
FAIL PC1 debt: never opened here -- 
FAIL PC3 ["debt"]: a week later -- 
PASS PL9 0 SCRIPT ERROR -- []
```

## Notes
- Nobody asked for these: suites that stood on no page as green, run on SK's after build 070e4a28 while the queue was empty. **test_dg_bodies_steep, 77 of 78:** hillfort down_back 112, he does not come to one of its things (act:read at (1.4, 3.0, 19.8); he stops at (2.2, 2.1, 10.9), 9 m before it). Every other steep place can be walked. **test_db_barrow_e2e, 13 of 14:** BE2: the tally is read and learnt, only the notice "Learnt:" was not seen within 300 frames; runs again. test_camp_wrong_e2e and test_common_things are green.
- test_dg_bodies_steep's hillfort row is **old**: the same numbers on 86ae5988 and 6cde8006 (GT13). Nothing new with this build.
- **BE2 in test_db_barrow_e2e, put right (a note of mine here said the word was out of date; that was wrong and is taken out):** both notices come, one after the other. The log has "You know now how Orrin Fordkeeper may be fought." at 15:26 and the tally's own text with "Learnt: fire hurts him..." at 15:29 on the game's clock. The row waits 320 frames for "Learnt:" and gives up before the first notice has been read. Twice alike here; green on 371af410 (31 December). So nothing is lost for the player, only the order puts the general sentence before the one that says HOW. The test needs a longer wait; whether the order is wanted is DUNGEONS' to say. test_dg_perils_beasts_e2e, COME (beasts raid the place within 200 days: no): on no page green.
- test_guild_live, GU4 (twice alike): the order is taken, but it cannot be handed in: the card says **"You carry 3 of 4"** and its button is off, so nothing is paid. The test puts 4 stone into his hand with `ValleyLand._give`, and only 3 are counted on him afterwards. Where the fourth goes I did not find (`credit_goods` has no such limit; the pack's ledger, which the purse is reconciled with, may have refused it). If a real player's pack can swallow a good without a word, that is worth a look by W or N; if the pack is simply full by then, it is the test's. The other rows of the guild are green. test_ease_after_bout: EA1 red once (one press of the lock key of six did not take), green whole the second time: comes and goes.
- test_pack_whole_e2e, 30 of 31: PW3, and it is the test's: the prompt does name the kind, "**An** old peat cutting; a den, three chambers past the mouth...", but it stands at the start of a line now and so has a capital; the row compares letter for letter with "an old peat cutting", where its neighbour ("inside it is named again") compares in small letters and is green. test_n_country_family, its e2e, life_thief_country, n_hall_board, life_lines, kin_greets_servant and pleas_left are green.
- test_pleas_chronicle, 8 of 12: `debt` (PC1, PC3) is old: nobody opens a debt plea in this world's 700 days (the same on 6cde8006, 274d7ccf, 76f07d4e). **`feud` and `missing_person` "never opened here" are more than the older pages have**, which name only the debt. Either the history of this build gives no cause for them in the 700 days, or they are no longer opened. For MQ. Whoever looks: 5ed72f7a01 (mq-reds) already changed how the debt is waited for.
