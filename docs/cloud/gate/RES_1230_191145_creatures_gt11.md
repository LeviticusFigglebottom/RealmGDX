# Result 1230_191145_creatures_gt11 (final, 19:20 UTC, by GT11)
- branch: claude/prod-creatures-oneturn @ 424f9e5e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **3 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 19:14 UTC: test_creature_model_turns, test_list_guard, test_wild_monsters, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_creature_model_turns | 424f9e5e | pass | 47 | 3.4 | 0 | 0 | 2 |
| test_list_guard | 424f9e5e | **FAIL** rc=1 | 3 | 0 | 0 | 0 | 2 |
| test_wild_monsters | 424f9e5e | pass | 68 | 3.3 | 0 | 0 | 2 |
| test_every_script_loads | 424f9e5e | pass | 114 | 3.1 | 0 | 0 | 2 |
| test_list_guard (again) | 424f9e5e | **FAIL** rc=1 | 3 | 0 | 0 | 0 | 2 |

**test_list_guard** @ 424f9e5e (rc=1, 3 s)
```
FAIL no such suite on this commit
```

**test_list_guard (again)** @ 424f9e5e (rc=1, 3 s)
```
FAIL no such suite on this commit
```
