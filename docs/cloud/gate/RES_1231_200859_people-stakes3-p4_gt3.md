# Result 1231_200859_people-stakes3-p4_gt3 (part, 1 to come, 21:21 UTC, by GT3)
- branch: claude/prod-people-p4-menu @ 601c9d04f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_life_companions.base_fab4e31a8.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**On f7ba0d61a5/601c9d04f1: test_country_companion and test_life_friends green.** test_life_companions red: LC10 is old and the test's (the watch's arrest card opens in place of the companion's; red on the named build of 30 December too); **LC6, the camp by night, is new**, the base fab4e31a8e runs for it. test_every_card: runs on the newer tip, RES_1231_212019_people-menu6b2a-p4_gt3, with the others again.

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
