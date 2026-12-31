# Result 1231_200859_people-stakes3-p4_gt3 (part, 2 to come, 21:03 UTC, by GT3)
- branch: claude/prod-people-p4-menu @ 601c9d04f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_card, test_life_companions.base_fab4e31a8.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**On the branch's newest commit 601c9d04f1.**

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_country_companion, test_life_companions, test_life_friends

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_country_companion | PASS | 289 | 5.0 | 1 |
| test_life_companions | **red** | 292 | 4.9 | 1 |
| test_life_friends | PASS | 340 | 4.7 | 2 |

test_life_companions:
```
FAIL LC6 at night the party camps by a fire: the clock runs to morning, banter is spoken, approval nudged within bounds  [minute 1101 -> -1, nudged=0, lines=0]
FAIL LC10 parting ways: they say goodbye, walk off, leave the band and wait at their place again  [- | card=false in_party=true in_band=true leaving=0 waiting_body=false]
```
