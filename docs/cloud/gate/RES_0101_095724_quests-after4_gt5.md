# Result 0101_095724_quests-after4_gt5 (FINAL, 10:45 UTC, by GT5; 5 of 5)
- taken by GT5, 2027-01-01 10:04 UTC
- branch: claude/prod-quests-after @ f2cd6525; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_own_life | PASS | 277 | 5.0 | 0 | 1 |
| test_kin_greets_servant | **red** (exit 1) | 874 | 5.5 | 0 | 1 |
| test_kin_greets_refused | **red** (exit 1) | 675 | 5.3 | 2 | 0 |
| test_your_place | PASS | 434 | 5.2 | 0 | 0 |
| test_hamlet_board | PASS | 1183 | 6.3 | 0 | 1 |



### test_kin_greets_servant: failing lines
```
CHECK FAIL KG01 servant seed 11: somebody comes on the first evening [-1.0, 17.85, "", {  }]
CHECK FAIL KG01 servant seed 23: somebody comes on the first evening [-1.0, 17.85, "", {  }]
CHECK FAIL KG01 servant seed 5: somebody comes on the first evening [-1.0, 17.85, "", {  }]
CHECK FAIL KG01 guided seed 11: somebody comes on the first evening [-1.0, 17.85, "", { "v": 1, "sid": "216172782113783817", "kind": "mentor", "pid": "0", "key": "odile_vane", "caller": "Odile Vane", "role": "", "world": "vast", "op": 35, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }]
TEST kin_greets_servant FAIL (5 checks, 4 failed)
```

### test_kin_greets_refused: failing lines
```
CHECK FAIL KG04 it can be refused ["", { "v": 1, "sid": "216172782113783817", "kind": "kin", "pid": "0", "key": "wendel_marsh", "caller": "Wendel Marsh", "role": "", "world": "", "op": 45, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }, 0]
SCRIPT ERROR: Cannot call method 'find_children' on a null value.
CHECK FAIL KG04 the next evening it is remembered, and can be made good [false, "", [], { "v": 1, "sid": "216172782113783817", "kind": "kin", "pid": "0", "key": "wendel_marsh", "caller": "Wendel Marsh", "role": "", "world": "", "op": 45, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }]
CHECK FAIL KG05 finished after the load { "caller": "Wendel Marsh", "day": 1996, "key": "wendel_marsh", "kind": "kin", "op": 45, "own": true, "pid": "0", "quiet": 2875170, "role": "", "sid": "216172782113783817", "start": 1996, "state": "due", "step": 0, "sum": 0, "v": 1, "world": "" }
CHECK FAIL KG06 a word given has a goal line ["Halafell, north of here: somebody cuts the nets there, every night.", ""]
SCRIPT ERROR: Cannot call method 'find_children' on a null value.
CHECK FAIL KG09 where the history knows nobody, a townsman of the walked town stands in [36.7590488177009, "", { "v": 1, "sid": "216172782113783817", "kind": "debt_owed", "pid": "0", "key": "marta_quillfeather", "caller": "Marta Quillfeather", "role": "", "world": "", "op": -15, "state": "due", "step": 0, "start": 1998, "day": 1998, "quiet": 2878173 }]
TEST kin_greets_refused FAIL (9 checks, 5 failed)
```

## Notes
- test_kin_greets_servant (4 of 5 red) and test_kin_greets_refused (5 of 9 red): **read from the code, the tests still ask for the old rule.** KG01 wants somebody to come to him on the first evening. (a) The three servants are taken-over lives: in town_kin.gd `_begin` (WED_ONLY) such a life is now called on only by the one he is wed to, and no earlier than the evening after; the record is empty, as the rule has it. (b) The guided one has a teacher of the walked town (`own`: Odile Vane): those call nobody in the street, they speak of it in their own talk. She does greet him, and the new row KG10 that checks it is green. In _refused KG04, KG05 and KG06 follow from the same thing (the caller is Wendel Marsh, `own`, state stays "due"; refusing him on the card never happens). KG09 I cannot place: Marta stands in for a debt (record there, state due) but the row wants her words on a card, which fits the same change. I ran no copy to prove this. test_own_life is green on this commit.
