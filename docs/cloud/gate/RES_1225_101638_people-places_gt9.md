# Result 1225_101638_people-places_gt9 (part, 3 to come, by GT9)
- branch: claude/prod-people-places @ 8079c009; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 3 to come**; SCRIPT ERROR lines: 12754; leak or orphan lines: 1

**Taken by GT9, 10:19 UTC: test_place_looks, test_said_gestures, test_court_day, test_court_day_keys, test_assembly, test_in_stocks, test_trouble, test_greetings.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_looks | 8079c009 | pass | 108 | 3.1 | 70 |
| test_said_gestures | 8079c009 | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_court_day | 8079c009 | **FAIL** rc=1 | 235 | 4.5 | 12660 |
| test_assembly | 8079c009 | pass | 50 | 3.2 | 12 |
| test_in_stocks | 8079c009 | pass | 50 | 3.2 | 11 |

**test_said_gestures** @ 8079c009 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve external class member "TABLE".
```

**test_court_day** @ 8079c009 (rc=1, 235 s)
```
SCRIPT ERROR: Parse Error: Key "cough" was already used in this dictionary (at line 17).
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
SCRIPT ERROR: Cannot call method 'lock' on a null value.
```
