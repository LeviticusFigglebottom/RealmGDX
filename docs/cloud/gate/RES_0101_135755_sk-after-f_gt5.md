# Result 0101_135755_sk-after-f_gt5 (partial, 14:17 UTC, by GT5; 3 of 8)
- taken by GT5, 2027-01-01 13:59 UTC
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_first_evening_keys | PASS | 374 | 6.7 | 0 | 0 |
| test_orientation_live | **red** (exit 1) | 480 | 5.5 | 0 | 0 |
| test_one_truth | **red** (exit 1) | 313 | 5.0 | 0 | 0 |

Still to come: test_first_lesson, test_talk_scenes, test_sk_ways, test_every_store_read_back, test_quest_where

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
