# Result 0101_095724_quests-after4_gt5 (partial, 10:24 UTC, by GT5; 2 of 5)
- taken by GT5, 2027-01-01 10:04 UTC
- branch: claude/prod-quests-after @ f2cd6525; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_own_life | PASS | 277 | 5.0 | 0 | 1 |
| test_kin_greets_servant | **red** (exit 1) | 874 | 5.5 | 0 | 1 |

Still to come: test_kin_greets_refused, test_hamlet_board, test_your_place

### test_kin_greets_servant: failing lines
```
CHECK FAIL KG01 servant seed 11: somebody comes on the first evening [-1.0, 17.85, "", {  }]
CHECK FAIL KG01 servant seed 23: somebody comes on the first evening [-1.0, 17.85, "", {  }]
CHECK FAIL KG01 servant seed 5: somebody comes on the first evening [-1.0, 17.85, "", {  }]
CHECK FAIL KG01 guided seed 11: somebody comes on the first evening [-1.0, 17.85, "", { "v": 1, "sid": "216172782113783817", "kind": "mentor", "pid": "0", "key": "odile_vane", "caller": "Odile Vane", "role": "", "world": "vast", "op": 35, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }]
TEST kin_greets_servant FAIL (5 checks, 4 failed)
```
