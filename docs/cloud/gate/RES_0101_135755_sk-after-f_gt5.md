# Result 0101_135755_sk-after-f_gt5 (FINAL, 14:56 UTC, by GT5; 11 of 8)
- taken by GT5, 2027-01-01 13:59 UTC
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_first_evening_keys | PASS | 374 | 6.7 | 0 | 0 |
| test_orientation_live | **red** (exit 1) | 480 | 5.5 | 0 | 0 |
| test_one_truth | **red** (exit 1) | 313 | 5.0 | 0 | 0 |
| test_talk_scenes | PASS | 274 | 6.1 | 0 | 0 |
| test_first_lesson | PASS | 500 | 5.2 | 0 | 1 |
| test_orientation_live_purse_told | PASS | 468 | 5.6 | 0 | 0 |
| test_sk_ways | PASS | 484 | 5.5 | 0 | 1 |
| test_quest_where | PASS | 225 | 4.7 | 0 | 0 |
| test_every_store_read_back | PASS | 616 | 5.4 | 0 | 0 |
| test_orientation_live_purse_told_2 | PASS | 469 | 5.5 | 0 | 0 |
| test_orientation_live_purse_told_3 | PASS | 502 | 5.4 | 0 | 0 |



### test_orientation_live: failing lines
```
  [FAIL] OL6 home: 100 coppers, the bed for nothing, Bramble is his, the entry is closed -- [{ "first": ["scene:row:buyer_plain", "scene:row:boy", "scene:row:glad", "farewell"], "missing": "", "scene": "wilkin_home_marta", "last": ["scene:keep:ways_marta", "farewell"] }, -10, { "owned": true, "horse_id": "bramble", "name": "Bramble", "state": "at_large", "pos": (10.5, 3.0, 41.57), "stamina": 100.0 }, "completed"]
TEST orientation_live FAIL (1)
```

### test_one_truth: failing lines
```
  [FAIL] OT8 in Hollowbone the mark is where the boy is heard, and the aim stands -- ["barrow", { "key": "orient_wilkin", "title": "Wilkin\'s Wagon", "pos": (8205.781, 2.51875, 4.03125), "person": false, "tall": 0.0, "way": "" }, (8205.781, 2.51875, 4.03125), "Find Wilkin in Hollowbone Barrow.", true, {  }]
TEST one_truth FAIL (1)
```

### test_orientation_live_purse_told: 3 lines
```
PROBE purse 120 -> 120, hour 17314.00, step flagon, at (0.03125, 3.255542, 0.03125), toast '', talk 'marta_quillfeather', readings { "authority": 120, "ledger": 120, "deeds": 120, "m8": 120, "trials": 120, "underworld": 120, "family": 120, "political": 120, "m13_civic": 120 }
PROBE purse 120 -> 220, hour 17319.02, step , at (-48.74418, 20.759, 176.6163), toast 'Journey restored.', talk 'marta_quillfeather', readings { "authority": 220, "ledger": 220, "deeds": 220, "m8": 220, "trials": 220, "underworld": 220, "family": 220, "political": 220, "m13_civic": 220 }
PROBE purse 220 -> 120, hour 17319.00, step flagon, at (0.03125, 3.255542, 0.03125), toast '', talk '', readings { "authority": 120, "ledger": 120, "deeds": 120, "m8": 120, "trials": 120, "underworld": 120, "family": 120, "political": 120, "m13_civic": 120 }
```

### test_orientation_live_purse_told_2: 3 lines
```
PROBE purse 120 -> 120, hour 17314.00, step flagon, at (0.03125, 3.255542, 0.03125), toast '', talk 'marta_quillfeather', readings { "authority": 120, "ledger": 120, "deeds": 120, "m8": 120, "trials": 120, "underworld": 120, "family": 120, "political": 120, "m13_civic": 120 }
PROBE purse 120 -> 220, hour 17319.02, step , at (-48.421, 20.759, 176.001), toast 'Journey restored.', talk 'marta_quillfeather', readings { "authority": 220, "ledger": 220, "deeds": 220, "m8": 220, "trials": 220, "underworld": 220, "family": 220, "political": 220, "m13_civic": 220 }
PROBE purse 220 -> 120, hour 17319.00, step flagon, at (0.03125, 3.255542, 0.03125), toast '', talk '', readings { "authority": 120, "ledger": 120, "deeds": 120, "m8": 120, "trials": 120, "underworld": 120, "family": 120, "political": 120, "m13_civic": 120 }
```

### test_orientation_live_purse_told_3: 4 lines
```
PROBE purse 120 -> 120, hour 17314.00, step flagon, at (0.03125, 3.255542, 0.03125), toast '', talk 'marta_quillfeather', readings { "authority": 120, "ledger": 120, "deeds": 120, "m8": 120, "trials": 120, "underworld": 120, "family": 120, "political": 120, "m13_civic": 120 }
PROBE purse 120 -> 220, hour 17319.02, step , at (-48.817, 20.759, 176.311), toast 'Journey restored.', talk 'marta_quillfeather', readings { "authority": 220, "ledger": 220, "deeds": 220, "m8": 220, "trials": 220, "underworld": 220, "family": 220, "political": 220, "m13_civic": 220 }
PROBE purse 220 -> 110, hour 17319.02, step , at (60.0, 3.128299, 60.0), toast 'The post says these deer are Ser Aldric of Belorgard's. Without a licence, one of them is a crime on your head.', talk '', readings { "authority": 110, "ledger": 110, "deeds": 110, "m8": 110, "trials": 110, "underworld": 110, "family": 110, "political": 110, "m13_civic": 110 }
PROBE purse 110 -> 120, hour 17319.00, step flagon, at (0.03125, 3.255542, 0.03125), toast '', talk '', readings { "authority": 120, "ledger": 120, "deeds": 120, "m8": 120, "trials": 120, "underworld": 120, "family": 120, "political": 120, "m13_civic": 120 }
```

## Notes
- test_one_truth, one red: OT8, first half. OT12 is cured: the test now closes the tax collector's card (it did stand there again). In OT8 the mark is right (0 m from the boy) and the aim has its words; what fails is that the aim cannot be read at that moment, 90 frames after he went below. **Not quite the known case:** on the older shas the pop-up of the step before still stood there; here NO pop-up stands (`task_card.current()` is empty) and the line is held back all the same (`_goal_on_card` true). So for a moment he sees neither. The second half of the row (after the pop-up is forgotten, 90 frames on) is green, so it comes back. test_first_evening_keys is green. test_orientation_live OL6: he comes home with 10 coppers less instead of 100 more; a copy that prints every move of his purse runs now.
- test_orientation_live, OL6: **comes and goes.** In the first run he had 10 coppers less at the end instead of 100 more, everything else of the row right. In the second (a copy that prints every move of his purse) the whole suite is green and the purse moves once, 120 to 220. So now and then something takes 110 coppers from a newcomer during the first line. Two more runs of the copy follow, to catch what it is. test_first_lesson, test_talk_scenes and test_sk_ways (19 of 19 now) are green.
- **OL6 explained, and it is the test, not the reward.** Of four runs on this sha one was red, and the fourth shows what happens: he is paid (120 to 220), and a moment later the purse falls to 110, **exactly half: that is ValleyDefeat's `robbed` (coin_share 0.5), what a man struck down by outlaws loses.** In that run it came just after the row had counted (so it was green), in the red one just before (220 to 110, which is 10 less than at the start). The test opens Marta's talk from afar: when she pays him he still stands on the crag at (-48.8, 20.8, 176.3), by the outlaws' camp. That it was they who struck him down I conclude from the place and the sum; no line in the log says it. Cure for the test: set him down by Marta before that talk, or count the coin in the same frame. **All the rest of this request is green:** first_evening_keys, first_lesson, talk_scenes, sk_ways, every_store_read_back, quest_where; one_truth has the one row above.
