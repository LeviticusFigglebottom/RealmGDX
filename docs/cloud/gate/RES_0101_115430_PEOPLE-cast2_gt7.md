# RES 0101_115430_PEOPLE-cast2_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 12:12 UTC. claude/prod-people-cast bbb87d711. **Taken by GT7, 11:55 UTC: test_home_cast, test_every_script_loads, test_talk_menu, test_followups.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 2 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 1 suites.

**test_home_cast does not compile (line 90), and that is the one red of test_every_script_loads too.** The function inside `kin.all(...)` is broken over two lines after `return ...["family"]`; GDScript ends it at the line's end. The same lines stand in the newer 0f38e1c09, so every later commit has it until it is mended.
**Mend, tried here:** a bracket round what is returned: `return (people[t[0]]["family"] == people[t[1]]["family"]` and, on the next line, one more `)` after `.ends_with(String(people[t[0]]["family"]))`. With it the suite is green on bbb87d711: TEST home_cast PASS (119 of 119).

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
| test_talk_menu | bbb87d711 | pass | 524 | 6.3 | yes |
