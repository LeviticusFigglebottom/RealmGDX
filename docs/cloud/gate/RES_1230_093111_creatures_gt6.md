# Result 1230_093111_creatures_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-creatures-fight @ fa7b3938; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_db_trophy, test_db_lord_event, test_wolves_wary, test_creature_voices, test_lord_bodies, test_every_script_loads, 09:32 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_trophy | fa7b3938 | pass | 221 | 4.1 | 0 |
| test_db_lord_event | fa7b3938 | **FAIL** rc=1 | 570 | 3.9 | 0 |
| test_creature_voices | fa7b3938 | pass | 141 | 4.5 | 0 |
| test_every_script_loads | fa7b3938 | pass | 128 | 3.2 | 0 |

**test_db_lord_event** @ fa7b3938 (rc=1, 570 s)
```
  [FAIL] LE21 at the last of his health he does not run; planted with a beast's heart he does -- [false, false]
SUMMARY: 41/42 PASS, 1 FAIL
```
