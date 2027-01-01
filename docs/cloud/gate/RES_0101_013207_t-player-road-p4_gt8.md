# Result 0101_013207_t-player-road-p4_gt8 (FINAL, 02:47 UTC, by GT8)
- branch: claude/cloud-t-as-player-p4@3260f088; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_errands_walked | **FAIL** | 1 | 257 | 0 | 0 |
| test_errands_walked_as_before | **FAIL** | 1 | 191 | 0 | 1 |
| test_road_life_journey | PASS | 0 | 596 | 0 | 1 |
| test_w_court_live | PASS | 0 | 156 | 0 | 0 |
| test_w_lord_live | PASS | 0 | 348 | 0 | 1 |
| test_w_travel_live | **FAIL** | 1 | 666 | 0 | 1 |
| test_w_travel_live_as_before | **FAIL** | 1 | 606 | 0 | 1 |

**test_errands_walked** (rc=1, 257 s)
```
FAIL EW1 three errands of three people in three days, by keys, each spoken of first by the one who has it -- [[], { "E": 6, "click": 4, "N": 2 }]
ERRANDS WALKED: 0/1 passed
(tail)
  no word of the bed at (-20.6, 3.1, -21.6): '[@interact] Talk to Marta Quillfeather' (talk:marta_quillfeather, 2.1 m, 30 degrees off his look)
  no word of the bed at (-20.6, 3.1, -21.6): '[@interact] Talk to Marta Quillfeather' (talk:marta_quillfeather, 2.1 m, 30 degrees off his look)
  no word of the bed at (-20.6, 3.1, -21.6): '[@interact] Talk to Marta Quillfeather' (talk:marta_quillfeather, 2.1 m, 30 degrees off his look)
  no word of the bed at (-20.6, 3.1, -21.6): '[@interact] Talk to Marta Quillfeather' (talk:marta_quillfeather, 2.1 m, 30 degrees off his look)
  STEP 5 [d3 07:00 3205 MB] (-21,-22) sleep at the Flagon (E on the forecourt) the night of day 2 (wait key: wait_dawn) => HUD said '[@interact] Talk to Marta Quillfeather'; clock +780 min; Belorgard keeps Harvest Home today. The Flagon and the cookshops have laid the tables for all comers.
You wait 12 h 41 m | goal 'Ask Marta what is wrong.' | prompt '[@interact] Ask for a bed for the night'
FAIL EW1 three errands of three people in three days, by keys, each spoken of first by the one who has it -- [[], { "E": 6, "click": 4, "N": 2 }]
ERRANDS WALKED: 0/1 passed
```

**test_errands_walked_as_before** (rc=1, 191 s)
```
FAIL EW1 three errands of three people in three days, by keys, each spoken of first by the one who has it -- [[], { "E": 4, "click": 4, "Escape": 1 }]
ERRANDS WALKED: 0/1 passed
(tail)
  STEP 2 [d2 07:00 2886 MB] (-23,-16) sleep at the Flagon (E on the forecourt) the night of day 1 => HUD said '[@interact] Rest at the tavern'; clock +960 min; You wake warm and dry. By the Bread and Salt of the Empire of Osuric, a stranger pays 7 coppers for the bed.
You wait 2  | goal 'Ask Marta what is wrong.' | prompt '[@interact] Rest at the tavern'
  STEP 3 [d3 07:00 2905 MB] (-23,-16) sleep at the Flagon (E on the forecourt) the night of day 2 => HUD said '[@interact] Rest at the tavern'; clock +1440 min; Belorgard keeps Harvest Home today. The Flagon and the cookshops have laid the tables for all comers.
You wake warm and  | goal 'Ask Marta what is wrong.' | prompt '[@interact] Rest at the tavern'
FAIL EW1 three errands of three people in three days, by keys, each spoken of first by the one who has it -- [[], { "E": 4, "click": 4, "Escape": 1 }]
ERRANDS WALKED: 0/1 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_road_life_journey** (rc=0, 596 s)
```
ROADLIFE JOURNEY: 24/24 passed
```

**test_w_court_live** (rc=0, 156 s)
```
W_COURT_SUMMARY: passed=22 failed=0 total=22
```

**test_w_lord_live** (rc=0, 348 s)
```
W_LORD_SUMMARY: passed=20 failed=0 total=20
```

**test_w_travel_live** (rc=1, 666 s)
```
  [PASS] [T1] the wayfarers' waystone's card offers the roads with distance and hours -- ["open_codex", "trip_1", "trip_2", "trip_3"] | 4. Take the road to Beliawyn (1.2 km, 5.5 h)
  [FAIL] [T5] the unpaid loan defaults: a bounty is posted (M8) and a fine stands on the slot's name -- debts 0 bounty 0 fines 0->0
W_TRAVEL_SUMMARY: passed=29 failed=1 total=30
```

**test_w_travel_live_as_before** (rc=1, 606 s)
```
  [PASS] [T1] the wayfarers' waystone's card offers the roads with distance and hours -- ["open_codex", "trip_1", "trip_2", "trip_3"] | 4. Take the road to Beliawyn (1.2 km, 5.5 h)
  [FAIL] [T5] the unpaid loan defaults: a bounty is posted (M8) and a fine stands on the slot's name -- debts 0 bounty 0 fines 0->0
W_TRAVEL_SUMMARY: passed=29 failed=1 total=30
```

**Taken by GT8, 01:58 UTC: test_road_life_journey, test_w_travel_live, test_w_lord_live, test_w_court_live, test_errands_walked, test_story_anchor_reach, test_news_asked_for, test_own_past, test_first_look, test_take_over_anyone.** What is not named here is free.

**02:13 UTC: GT10 has test_take_over_anyone, first_look, own_past, news_asked_for and story_anchor_reach; GT8 keeps test_errands_walked, road_life_journey, w_court_live, w_lord_live, w_travel_live.**

**test_errands_walked: red with the new beginning AND with the old (REALM_TEST_AS_BEFORE=1), so not the hall.** The cause by reading: since QUESTS' first evening (c68e95696f) `ValleyErrands` gives nothing while the guided line is open, `if OrientationLine.holds(session, slot): return {}` "one worry at a time". In both runs the goal stands at "Ask Marta what is wrong" for all three days, so nobody has an errand for him and EW1 stays empty. That rule is meant; the test must end or decline the line first. On 76f07d4e the two lines were not there and it was green.

**Beside it, seen only with the new beginning, and the game's:** at the hour of bed he stands where the bed is asked for and the HUD offers "Talk to Marta Quillfeather" (2.1 m, 30 degrees beside his look), 24 tries of 24 on two evenings; "Ask for a bed for the night" is there only when she is gone. The nights passed by the wait key. Whether Marta's own talk offers the bed I have not looked at.

**test_w_travel_live: T5 alone red of 30, by the same bed.** "30 nights at the inn" passed one day only (sim_day 1997, the loan due on 2003): 327 times the bed had no word because of Marta's, so the loan never fell due. That is cured on eb1142ca (T: "the bed at the bar's end can be asked for while the goal speaks of Marta") and asked anew as 0101_022202, which GT5 and GT10 have. test_road_life_journey, test_w_court_live and test_w_lord_live are green on 3260f088.

**test_w_travel_live as_before: red on the same row, with the same words** ("no word of the bed", Marta 2.4 m off, one day gone in 30 nights). So REALM_TEST_AS_BEFORE=1 does not bring the old room back in this suite (he still asks at the bar's end of the hall), and its `as_before` is no proof for or against the hall. The cause stays the bed.

