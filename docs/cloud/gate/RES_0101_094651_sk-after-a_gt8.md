# Result 0101_094651_sk-after-a_gt8 (part, 7 to come, 10:00 UTC, by GT8)
- branch: claude/cloud-sk-after@64174805; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_errands_walked | **FAIL** | 1 | 459 | 0 | 1 |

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

**Taken by GT8, 09:47 UTC: test_one_truth, test_first_evening_keys, test_first_evening_hall, test_talk_menu, test_talk_scenes, test_errands_walked, test_quest_where, test_two_cards_a_door.** What is not named here is free.

