# RES 0101_115430_PEOPLE-cast2_gt7
- **in work, 1 to go**, GT7, 2027-01-01 12:05 UTC. claude/prod-people-cast bbb87d711. **Taken by GT7, 11:55 UTC: test_home_cast, test_every_script_loads, test_talk_menu, test_followups.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 2 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 0 suites.

## Red
- `test_home_cast` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Expected closing ")" after call arguments.
- `test_every_script_loads` rc 1, 155 s, 1 SCRIPT ERROR, peak 3685 MB, 2 beside at start
    - SCRIPT ERROR: Parse Error: Expected closing ")" after call arguments.
    - FAIL ES0 4392 scripts load  [res://people/tests/test_home_cast.gd]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_followups | bbb87d711 | pass | 83 | 5.6 | 0 |
