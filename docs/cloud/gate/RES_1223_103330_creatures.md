# Result 1223_103330_creatures (part, 3 to come, 10:46 UTC, by GT3)
- branch: claude/prod-roost-beast @ 1911b53f1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_dungeon_roost is green on 1911b53f: the fight room has its floor again** (it was red on 9066083b and on the probe 09573912).
**test_fauna_life 1945 of 1946: the antelope has no body `wild_antelope`.**
Its file is there (`data/themes/fantasy/lands/fauna_creatures/wild_antelope.json`); of the eight kinds in that folder it is the only one that extends `deer`, the other seven are found. `data/creatures/deer.json` differs between the two sides of the merge 575fb6ac. That is where I would look; the cause is not proven here. A second run follows.

5 pass, 1 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_hunt | PASS | 145 | 2.2 | 3 |
| test_beast_warns | PASS | 35 | 1.3 | 3 |
| test_dungeon_roost | PASS | 64 | 2.0 | 3 |
| test_fauna_life | **red** | 144 | 2.2 | 3 |
| test_herds_unseen | PASS | 43 | 1.5 | 3 |
| test_wild_monsters | PASS | 89 | 1.5 | 3 |

test_fauna_life:
```
FAIL antelope: no body `wild_antelope`
FAUNA LIFE: FAILED (1945 passed, 1 failed)
```
