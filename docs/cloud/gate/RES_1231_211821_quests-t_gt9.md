# Result 1231_211821_quests-t_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-quests-refuge-trial2-p4 @ 1bcd17c0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT9, 21:20 UTC: test_first_half, test_howe_keeper, test_wagon_and_boy.** What is not named here is free.

**test_howe_keeper: 22 of 22 checks green; the red is one SCRIPT ERROR in the test itself, line 250.** It gives `TalkScenes.open` six arguments (the last one an empty string); the function takes five (slot, person_key, npc, pid, speaker: dialogue/talk_scenes.gd:192). The function `_spoken` stops there, so the HK9 rows after it (every row of the first talk, the name of the king) were NOT checked, though the summary says 22 of 22. No fault of the game seen.

**test_wagon_and_boy: one row red, WB5, in the branch that is new with the refuge (Wilkin behind his door).** With everybody of the place still alive the way already counts as clear: `ValleyWilkin.way_clear` (valley_wilkin.gd:54) hands over to the refuge's `way_back_clear`, and that says yes at once. Either nobody stands between his door and the way out in this barrow, or `way_back_clear` does not see them; the test cannot tell the two apart. All else is green; without the refuge the suite was green on acf206cf.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_half [--fixed-fps 60] | 1bcd17c0 | pass | 740 | 5.5 | 0 |
| test_howe_keeper | 1bcd17c0 | **FAIL** rc=99 | 106 | 4.3 | 1 |
| test_wagon_and_boy | 1bcd17c0 | **FAIL** rc=1 | 163 | 5.0 | 0 |

**test_howe_keeper** @ 1bcd17c0 (rc=99, 106 s)
```
SCRIPT ERROR: Invalid call to function 'open (via call)' in base 'RefCounted (TalkScenes)'. Expected 5 argument(s).
```

**test_wagon_and_boy** @ 1bcd17c0 (rc=1, 163 s)
```
  [FAIL] WB5 P: those between his door and the way out stop him until they are dead -- false
TEST wagon_and_boy FAIL (1)
```
