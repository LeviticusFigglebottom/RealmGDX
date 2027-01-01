# Result 0101_094651_sk-after-a_gt8 (FINAL, 10:48 UTC, by GT8)
- branch: claude/cloud-sk-after@64174805; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_errands_walked | **FAIL** | 1 | 459 | 0 | 1 |
| test_first_evening_hall | PASS | 0 | 373 | 0 | 1 |
| test_first_evening_keys | PASS | 0 | 336 | 0 | 0 |
| test_one_truth | PASS | 0 | 192 | 0 | 0 |
| test_quest_where | PASS | 0 | 153 | 0 | 0 |
| test_talk_menu | **FAIL** | 1 | 504 | 0 | 1 |
| test_talk_scenes | PASS | 0 | 189 | 0 | 0 |
| test_two_cards_a_door | PASS | 0 | 222 | 0 | 1 |

**test_errands_walked** (rc=1, 459 s)
```
FAIL EW3 days later it is named what he did -- ["wendel_marsh", "You never said a word to Rowan about the", "Old Wendel Marsh |  | [1]–[9] choose · [Esc] leave | You missed it. It was over in a moment, but it was very good. You gave when it mattered. Thank you. | "]
ERRANDS WALKED: 3/4 passed
(tail)
  STEP 5 [d3 07:00 3391 MB] (-23,-17) down the stair and out => at (-23.0, 3.0, -17.0), the door at (-23.0, 3.1, -18.8) | goal 'Rowan is at home now, and out again from 8 o'clock.' | prompt ''
  day 3: Bitter Tea
PASS EW1 three errands of three people in three days, by keys, each spoken of first by the one who has it -- [[[1, "The Count at the Granary", "said first: true"], [2, "The Sergeant\'s Whistle", "said first: true"], [3, "Bitter Tea", "said first: true"]], { "E": 14, "Escape": 9, "click": 6, "N": 2 }
PASS EW2 gone to the one it is about, and chosen -- ["wendels_count", [["rowan_ash", "errand:say:wendels_count:quiet", "Clerk Rowan Ash |  | [1]–[9] choose · [Esc] leave | He runs a finger down the page and stops near the end. \"Hm. Good. Tell him it is in order.\" He does not sound sure. | "]]]
FAIL EW3 days later it is named what he did -- ["wendel_marsh", "You never said a word to Rowan about the", "Old Wendel Marsh |  | [1]–[9] choose · [Esc] leave | You missed it. It was over in a moment, but it was very good. You gave when it mattered. Thank you. | "]
ERRANDS WALKED: 3/4 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_first_evening_hall** (rc=0, 373 s)
```
EVENING IN THE HALL: 15/15 passed
```

**test_first_evening_keys** (rc=0, 336 s)
```
FIRST EVENING: 15/15 passed
```

**test_one_truth** (rc=0, 192 s)
```
```

**test_quest_where** (rc=0, 153 s)
```
```

**test_talk_menu** (rc=1, 504 s)
```
  [FAIL] MU22 :: no gossip begins with a word for a thing nobody has named; planted: without the rule it does -- [["It was you. {ago}, and we still set out {what}\'s cup.", "They found {what} at first light. Whoever did it walked away, and maybe not far.", "They had {beast} among the houses in {what}, {ago}. Everybody ran, and it only looked at them."], 24]
TALK MENU: FAIL (46 checks, 1 failed; 116 talks, 1462 pages, 18 rows at most)
SUMMARY 0/0
```

**test_talk_scenes** (rc=0, 189 s)
```
```

**test_two_cards_a_door** (rc=0, 222 s)
```
SUMMARY 4/4
```

**Taken by GT8, 09:47 UTC: test_one_truth, test_first_evening_keys, test_first_evening_hall, test_talk_menu, test_talk_scenes, test_errands_walked, test_quest_where, test_two_cards_a_door.** What is not named here is free.

The Chronicle's library was built from 64174805 itself (chronicle-a1c19f0b, another than cloud-z-p4's), then imported; the native smoke test is green.

**test_errands_walked: 3 of 4, EW3 red; EW0, EW1 and EW2 are green.** (EW1, red on every sha since the new first evening, is cured: three errands in three days.) After "The Count at the Granary", ended by keeping quiet, Wendel should say days later "You never said a word to Rowan about the ...". He opens instead with two other lines: "You missed it. It was over in a moment, but it was very good." (data/dialogue/everyday.json, of the talk menu of 31 December) and "You gave when it mattered. Thank you." (town.deed.gave of town.json). So the errand's word did not come at that greeting. Whether it is lost or comes at the next one the row does not tell: it greets him once and stops. That order of the openings is a seam of the join; on MQ's 76f07d4e and 4708d2d3 the row was green.

**For EW3 look at PEOPLE's 451cd799 (claude/prod-people-p5, joined with cloud-mq-join): "what came of an errand and a gift are said one at a time".** By its title that is the cure for just this seam, the errand's word behind the thanks for a gift; I have not run EW3 on it.

Green on 64174805: first_evening_hall, first_evening_keys.

**test_talk_menu: 45 of 46, one row of MU22 red. It is a reading list that wants three entries, not a fault in play.** MU22 is red for every gossip that begins with it/they and is not in the test's list `itself` (test_talk_menu.gd:576-578: "a new one that is not here is red until somebody has read it"). The join brought three such lines into `voices.json` which PEOPLE's list does not know:

- blood: "It was you. {ago}, and we still set out {what}'s cup."
- slain: "They found {what} at first light. Whoever did it walked away, and maybe not far."
- afar_beast: "They had {beast} among the houses in {what}, {ago}. Everybody ran, and it only looked at them."

I read all three: each names its own subject in the same sentence or the next, so none needs a word before it. If PEOPLE or SK agrees, add `"It was you."`, `"They found {what} at first light"` and `"They had {beast} among"` to `itself`. 451cd799 has neither the lines nor the entries, so the red will come back at every join until they are entered.

**All eight of GT8's have run on 64174805: six green (first_evening_hall, first_evening_keys, one_truth, quest_where, talk_scenes, two_cards_a_door), two with one red row each** (errands_walked EW3: the errand's word pushed out by other greetings; talk_menu MU22: three new lines not yet on the test's reading list). Nothing else is open here on my side.

