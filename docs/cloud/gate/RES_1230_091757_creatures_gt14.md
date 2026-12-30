# Result 1230_091757_creatures_gt14 (part, 1 to come, 09:30 UTC, by GT14)
- branch: claude/prod-creatures-b11 @ 9b45d7d57; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **0 pass, 1 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

**Taken by GT14, still to come:** test_wild_monsters (again, alone). What is not named is free.
Running now: test_wild_monsters

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_wild_monsters (first run) | 9b45d7d5 | **red** | 1 | 114 | 3371 | 0 | 0 | 2 |

test_wild_monsters first run (9b45d7d5):
```
FAIL: WILD-18 a live body plays its idle, and its signature once, before any blow  (["leshy: signature not first [\"feed\", \"walk\"], again [\"walk\", \"stand\", \"idle\", \"stand\"]", "ghoul: signature not first [\"feed\", \"walk\"], again [\"walk\", \"stand\", \"idle\", \"stand\"]", "dire_boar: signature not first [\"feed\", \"walk\"], again [\"walk\", \"stand\", \"idle\", \"stand\"]", "griffin: signature not firs
SUMMARY: 25/26 PASS, 1 FAIL
```
