# Result 1230_091757_creatures_gt14 (complete, 09:34 UTC, by GT14)
- branch: claude/prod-creatures-b11 @ 9b45d7d57; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **0 pass, 2 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

- **`test_wild_monsters` 25 of 26 on 9b45d7d577, red twice with the same words, so no chance: WILD-18**: leshy, ghoul, dire_boar, griffin and restless_ghost begin with "feed", "walk"; their signature does not come first. The lane has asked the newer f7c682e399 since (1230_092825, with GT6); that one counts.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_wild_monsters (first run) | 9b45d7d5 | **red** | 1 | 114 | 3371 | 0 | 0 | 2 |
| test_wild_monsters (again, alone) | 9b45d7d5 | **red** | 1 | 80 | 3371 | 0 | 0 | 0 |

test_wild_monsters first run (9b45d7d5):
```
FAIL: WILD-18 a live body plays its idle, and its signature once, before any blow  (["leshy: signature not first [\"feed\", \"walk\"], again [\"walk\", \"stand\", \"idle\", \"stand\"]", "ghoul: signature not first [\"feed\", \"walk\"], again [\"walk\", \"stand\", \"idle\", \"stand\"]", "dire_boar: signature not first [\"feed\", \"walk\"], again [\"walk\", \"stand\", \"idle\", \"stand\"]", "griffin: signature not firs
SUMMARY: 25/26 PASS, 1 FAIL
```

test_wild_monsters again, alone (9b45d7d5):
```
FAIL: WILD-18 a live body plays its idle, and its signature once, before any blow  (["leshy: signature not first [\"feed\", \"walk\"], again [\"walk\", \"stand\", \"idle\", \"stand\"]", "ghoul: signature not first [\"feed\", \"walk\"], again [\"walk\", \"stand\", \"idle\", \"stand\"]", "dire_boar: signature not first [\"feed\", \"walk\"], again [\"walk\", \"stand\", \"idle\", \"stand\"]", "griffin: signature not firs
SUMMARY: 25/26 PASS, 1 FAIL
```
