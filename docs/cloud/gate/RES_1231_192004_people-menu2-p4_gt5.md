# Result 1231_192004_people-menu2-p4_gt5 (FINAL, 00:16 UTC, by GT5; 13 of 12)
- taken by GT5, 2026-12-31 21:03 UTC
- branch: claude/prod-people-p4-menu @ 6b2a4c5a (the newest commit of the branch; asked was 2acc5f7c, on which only test_life_family_home ran); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_life_family_home | PASS | 336 | 4.8 | 0 | 1 |
| test_household_service | **red** (exit -15) | 1542 | 4.7 | 1 | 0 |
| test_household_service_on_the_asked_2acc5f7c | **red** (exit -15) | 696 | 4.8 | 1 | 0 |
| test_town_penance | PASS | 367 | 5.0 | 0 | 0 |
| test_take_over_anyone | **red** (exit 1) | 356 | 4.8 | 0 | 0 |
| test_rumours_journey | PASS | 559 | 4.8 | 0 | 1 |
| test_onward_villages | PASS | 599 | 5.0 | 0 | 0 |
| test_valley_mounts | PASS | 327 | 5.1 | 0 | 2 |
| test_flagon_night_counts | **red** (exit 1) | 345 | 5.0 | 0 | 0 |
| test_villains_hear_journey | **red** (exit 1) | 1024 | 5.1 | 0 | 2 |
| test_hamlet_play | **red** (exit 1) | 930 | 5.5 | 0 | 1 |
| test_hamlet_board | **red** (exit 1) | 1498 | 5.6 | 0 | 1 |
| test_household_service_pressing_by_the_page | PASS | 285 | 4.8 | 0 | 0 |



### test_household_service: failing lines
```
CHECK FAIL HS02 his superior gives the day's work [22, "There\'s work up on the board that nobody has taken. Hear what Goodman Tull has to say, on the green. It can\'t wait longer than two days. "]
SCRIPT ERROR: Invalid access to property or key 'step' on a base object of type 'Dictionary'.
```

### test_household_service_on_the_asked_2acc5f7c: failing lines
```
CHECK FAIL HS02 his superior gives the day's work [20, "Then it\'s yours. 2 days until it is settled, with you or without. "]
SCRIPT ERROR: Invalid access to property or key 'step' on a base object of type 'Dictionary'.
```

### test_take_over_anyone: failing lines
```
CHECK FAIL TA01 the pages hold the whole town once and go round; looking changes nothing [1223, 14, 1209, 24, 1200]
TEST take_over_anyone FAIL (13 checks, 1 failed)
```

### test_flagon_night_counts: failing lines
```
  [FAIL] FN3 :: she speaks of the night, once, and knows him after a load -- [["Slept well? I should hope so. I looked at you twice last night, and I know that face: a hundred and twenty coppers you still owe me, and the bed doesn\'t come off it.", "Grain for the ovens, and read the board. Go on, the morning won\'t wait and neither will my bread."], "You have an honest face. Can you ask a man for money without starting a fight?", "You have an honest face. Can you ask a man for money without starting a fight?"]
FLAGON NIGHT COUNTS: FAIL (5 checks, 1 failed)
```

### test_villains_hear_journey: failing lines
```
FAIL VH7 a townsman speaks of it in an ordinary talk
```

### test_hamlet_play: failing lines
```
FAIL HP3 one who has no part in it says whom to ask; the journal has it, and its place  [ | ]
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "quarrier": 6, "hewer": 1, "trace": 1 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
ok   HP9 no SCRIPT ERROR  [[]]
HAMLET PLAY seed 5: 3 FAILED
```

### test_hamlet_board: failing lines
```
FAIL HO6 the errand 'A wedding, and no answer' to Eilidh Torbeg of Fenothas:   [hangs true, saved true, 225 -> 225 of 21]
ok   HO8 no SCRIPT ERROR  [[]]
HAMLET BOARD seed 1: 1 FAILED
```

### test_household_service_pressing_by_the_page: 11 lines
```
< 	var menu: Array = talk.last_response.get("menu", [])
> 	var menu: Array = talk.last_response.get("page", talk.last_response.get("menu", []))
CHECK ok   HS01 the card and the goal name who gives him work ["Torwald Reed", "Maud of Nororias"]
CHECK ok   HS02 his superior gives the day's work [22, "Maud of Nororias keeps you, and it falls to me to say what for. Come to me each working day; there is a wage in it. The west side. The Flagon\'s door, then the jetty, then the mill. If anyone is under the jetty, ask them kindly the first time. "]
CHECK ok   HS03 the round is walked, told and paid [0, "", true, 12]
CHECK ok   HS04 one wage a day You've done your day. Go and be somebody else until morning. 
CHECK ok   HS05 F5 and F9 keep the round ["{ \"id\": \"town_round\", \"day\": 1998, \"step\": 1 }", "{ \"id\": \"town_round\", \"day\": 1998, \"step\": 1 }"]
CHECK ok   HS05b and it is finished and paid after the load [12, { "boss": "torwald_reed", "done": 1998, "last": 1998, "met": 1, "missed": 0, "role": "guard", "served": 2, "sid": "216172782113783817", "start": 1996, "task": {  }, "v": 1 }]
CHECK ok   HS06 a day away is a word, two are felt [0, 2, 2, 0, "2 days I have looked for you. The town has begun to look for you too, and not kindly. Your place is still yours. The wage is for those who come. Stay in the town. The forge, the well and the crossroads. Be seen: half of the work is being seen. "]
CHECK ok   HS07 every role has its work and every task can be done []
CHECK ok   HS08 who serves nobody is given no work; planted: he would be [false, true]
```

## Notes
- **test_household_service on 6b2a4c5a: red at HS02, then it hangs.** He asks his superior for the day's work (duty:ask) and is told of work on the board instead ('There's work up on the board that nobody has taken. Hear what Goodman Tull has to say'), so no task is written and line 161 reads a step that is not there (SCRIPT ERROR); the suite never closes and was ended by hand after 26 minutes. The last commit says 'work is asked for in two steps'; either the test must take the second step, or the superior's own work has lost its place to the board's. It runs once on 2acc5f7c to see since when.
- **test_household_service is the test's, not the game's (by reading): it presses the wrong row.** Its _say looks for the row's place in last_response['menu'] and presses the key of that place, but the panel shows last_response['page'] since TalkMenu. So another row is chosen, on 2acc5f7c ('Then it's yours') and on 6b2a4c5a (the board's work). It is the only suite that still presses by the place in the offered menu. A copy that takes the place from 'page' runs now.
- test_take_over_anyone: TA01 alone, **OLD**: the same five numbers on fab4e31a (GT6, 1231_223707_people-base-takeover) and on 86ae5988. Not this branch's.
- **test_flagon_night_counts, FN3 red (4 of 5): Marta no longer greets him as known after a load.** Her first words about the night are right. The second time, and again after F5 and F9, she says 'You have an honest face. Can you ask a man for money without starting a fight?' where the row wants 'There you are again ...' after the load. So her errand stood before her greeting both times the row prints (the third time is not printed). The suite was green on 160fd36d. If that is the new rule (the most pressing thing first), the row is old; if not, a player hears the same opening again and again.
- **test_villains_hear_journey, VH7 alone red (green on 6cde8006):** the test opens up to forty talks and waits for an opening line of the kind 'villain_word'; none came. By reading, it is the new rule of the talk (a greeting and one thing more): the villain's news no longer gets the one place among a townsman's first words. Either it needs a place in the talk's table, or the row must ask for the news by its question. The rest of the journey is green, the messengers and his answers too.
- To VH7: the villain's news does stand in data/dialogue/talk_menu.json, with rank 16, behind work, errands and deeds (9 to 14), so in forty talks something else always came first.
- **test_hamlet_play, HP3, HP4 and HP6 red; green on every build before this branch, deea9c3e (batch 11 with MQ) too.** Whoever he stops shows the rows ['menu:questions', 'farewell'] only, so the test never finds the hamlet's own question (ValleyHamlets.ASK) and nobody tells him whom to ask; HP4 and HP6 follow from that. This run does not show whether the question stands behind 'I have some questions': the test does not open it. **Together: four suites do not know the new menu yet, none of them changed in 7aeca291: test_household_service, test_flagon_night_counts (FN3), test_villains_hear_journey (VH7), test_hamlet_play.** For the last, please make sure in the game that a hamlet's trouble can still be asked about. (He still met the quarrier and the hewer in this run without having been told whom to ask.)
- test_household_service is GREEN once its keys go by the page (row _pressing_by_the_page): the game is right, the test wants that one line (_say, line 87: last_response['page']). test_hamlet_board: HO6 alone red ('A wedding, and no answer' to Eilidh Torbeg: no word, nothing paid, 225 to 225 of 21), green on every build before; it takes the errand through the talk, so very likely the new menu again, not looked into further. That makes five suites that do not know it yet.
