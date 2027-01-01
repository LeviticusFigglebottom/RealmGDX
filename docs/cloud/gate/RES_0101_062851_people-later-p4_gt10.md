# Result 0101_062851_people-later-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-people-p4-join @ b89db85b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 06:31 UTC: test_every_script_loads, test_talk_scenes, test_one_truth.** What is not named here is free.
**test_talk_scenes TS13 is red here** (one matter a visit, and the other when he comes again); repeated below.
test_one_truth OT12: the same row is red on QUESTS' own 44d2a6c8e2. Not repeated: the branch has moved on to ba75789d9e.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | b89db85b | pass | 136 | 3.7 | 0 |
| test_talk_scenes | b89db85b | **FAIL** rc=1 | 187 | 6.8 | 0 |
| test_one_truth | b89db85b | **FAIL** rc=1 | 181 | 4.8 | 0 |

**test_talk_scenes** @ b89db85b (rc=1, 187 s)
```
  [FAIL] TS13 :: one matter a visit, and the other when he comes again; what he asks for himself he gets; planted: one on the heels of the other -- [["b_call", false, false, "c_kept", "b_call"], ["b_call", false, false, "c_kept", "b_call"]]
TALK SCENES: FAIL (35 checks, 1 failed)
```

**test_one_truth** @ b89db85b (rc=1, 181 s)
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
TEST one_truth FAIL (1)
```
