# Result 0101_063125_people-one-c-p4_gt5 (FINAL, 07:00 UTC, by GT5; 4 of 4)
- taken by GT5, 2027-01-01 06:39 UTC
- branch: claude/prod-people-p4-join @ 9c5667d7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_followups | PASS | 97 | 5.4 | 0 | 0 |
| test_talk_face_valley | PASS | 184 | 4.6 | 0 | 1 |
| test_dead_teachers | PASS | 187 | 4.8 | 0 | 0 |
| test_kin_greets | **red** (exit 1) | 460 | 5.2 | 0 | 1 |



### test_kin_greets: failing lines
```
CHECK FAIL KG01 seed 11 history_forged: somebody comes on the first evening [-1.0, 17.8666666666667, "", { "v": 1, "sid": "216172782113783817", "kind": "mentor", "pid": "0", "key": "odile_vane", "caller": "Odile Vane", "role": "", "world": "vast", "op": 35, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }]
CHECK FAIL KG01 seed 11 market_craft: somebody comes on the first evening [-1.0, 17.85, "", { "v": 1, "sid": "216172782113783817", "kind": "debt_owed", "pid": "0", "key": "marta_quillfeather", "caller": "Marta Quillfeather", "role": "", "world": "", "op": -15, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 120 }]
CHECK FAIL KG01 seed 11 culture_kin: somebody comes on the first evening [-1.0, 17.85, "", { "v": 1, "sid": "216172782113783817", "kind": "kin", "pid": "0", "key": "wendel_marsh", "caller": "Wendel Marsh", "role": "", "world": "", "op": 45, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }]
TEST kin_greets_1 FAIL (6 checks, 3 failed)
```

## Notes
- 9c5667d7 is replaced by ba75789d (the lead, 06:55 UTC); not begun here.
- **test_kin_greets, KG01 three times: the TEST is out of date, no fault of 9c5667d7.** The same row and the same words as GT7 found on 19d5eee4 (RES_0101_020116_people-final-p4_gt7) and explained from the code: QUESTS changed the rule on purpose, nobody calls him in the street over his past any more. The other three checks are green. followups, talk_face_valley and dead_teachers are green.
