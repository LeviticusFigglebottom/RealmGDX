# Result 1230_141447_creatures_gt4 (final)
- branch: claude/prod-creatures-b13; run on 05e4dc94; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**test_wild_arts on 05e4dc9487: 26 passed, 3 failed, no SCRIPT ERROR any more** (c083df8dc6 had 19).
- **FAIL WA2 one of them comes round behind him (0.00 rad off his facing).** The test counts only who is alive and between 0.2 and 6 m from him; exactly 0.00 means that in the nine seconds nobody was counted at all: with the smoke up no outlaw comes within 6 m, rather than coming on the wrong side. (The smoke itself is right: thrown once, lay 8.9 s, 804 locks refused, none let through.)
- **FAIL WA2 planted: ... nobody comes round so far (2.48).** Follows from the first: without the art they do come round to 2.48 rad, and that must be less than with it.
- **FAIL WA3 he goes to the doors and knocks once at each:** one knock in 230 s, at (36.7, 0, 0), the first house with somebody at home, as wanted; the second one, at x 47, is never knocked at. The empty house was rightly passed by.

**test_wild_monsters: green, 30 of 30. FINAL.**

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
