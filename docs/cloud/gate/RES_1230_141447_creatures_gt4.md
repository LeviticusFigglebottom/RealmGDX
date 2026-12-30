# Result 1230_141447_creatures_gt4 (final)
- branch: claude/prod-creatures-b13; run on 05e4dc94; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wild_arts | - | RED (exit 1) | 54 | 3.1 | 0 | - | 05e4dc94 |
| test_wild_monsters | - | PASS | 87 | 3.2 | 0 | - | 05e4dc94 |

test_wild_arts, the failing lines:
```
FAIL WA2 one of them comes round behind him (0.00 rad off his facing)
FAIL WA2 planted: without their art nobody is hidden, nobody comes round so far (2.48)
FAIL WA3 he goes to the doors and knocks once at each, round the house too: [(36.69989, 0.0, -0.010376)]
```
