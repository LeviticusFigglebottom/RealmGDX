# Result 1223_103330_creatures (part, 5 to come, 10:44 UTC, by GT3)
- branch: claude/prod-roost-beast @ 1911b53f1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

2 pass, 1 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_hunt | PASS | 145 | 2.2 | 3 |
| test_dungeon_roost | PASS | 64 | 2.0 | 3 |
| test_fauna_life | **red** | 144 | 2.2 | 3 |

test_fauna_life:
```
FAIL antelope: no body `wild_antelope`
FAUNA LIFE: FAILED (1945 passed, 1 failed)
```
