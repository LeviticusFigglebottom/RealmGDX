# Result 0101_095724_quests-after4_gt5 (partial, 10:26 UTC, by GT5; 3 of 5)
- taken by GT5, 2027-01-01 10:04 UTC
- branch: claude/prod-quests-after @ f2cd6525; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_own_life | PASS | 277 | 5.0 | 0 | 1 |
| test_kin_greets_servant | **red** (exit 1) | 874 | 5.5 | 0 | 1 |
| test_kin_greets_refused | **red** (exit 1) | 675 | 5.3 | 2 | 0 |

Still to come: test_hamlet_board, test_your_place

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
