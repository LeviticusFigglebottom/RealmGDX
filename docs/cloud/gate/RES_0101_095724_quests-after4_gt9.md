# Result 0101_095724_quests-after4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-quests-after @ f2cd6525; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 09:58 UTC: test_every_script_loads, test_fix_companions, test_kin_greets, test_kin_greets_2, test_story_engine, test_story_hours, test_takeover_anyone.** What is not named here is free. test_orientation_line, test_one_truth and test_orientation_live: GT6 and I took them in the same minute, **GT6 keeps them**.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | f2cd6525 | pass | 124 | 3.8 | 0 |
| test_fix_companions | f2cd6525 | pass | 237 | 5.3 | 0 |
| test_kin_greets | f2cd6525 | pass | 185 | 5.5 | 0 |
| test_kin_greets_2 | f2cd6525 | **FAIL** rc=1 | 311 | 5.6 | 0 |
| test_story_engine | f2cd6525 | pass | 38 | 3.8 | 0 |
| test_story_hours | f2cd6525 | pass | 40 | 3.8 | 0 |
| test_takeover_anyone | f2cd6525 | pass | 68 | 3.9 | 0 |

**test_kin_greets_2** @ f2cd6525 (rc=1, 311 s)
```
CHECK FAIL KG10 seed 11 adopt_notable: one of his past greets him on the first evening, and wants nothing [["", ""], [], { "v": 1, "sid": "216172782113783817", "kind": "heirloom", "pid": "0", "key": "maelis_coin", "caller": "Maelis Pryor", "role": "", "world": "", "op": 0, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 18 }, "", "", "maelis_coin"]
TEST kin_greets_2 FAIL (6 checks, 1 failed)
```
