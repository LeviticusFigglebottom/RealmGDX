# Result 1224_224706_cloud-mq-next6_gt8 (final, 00:14 UTC, by GT8)
- branch: claude/cloud-mq-next6@6eaace0f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_carters | PASS | 0 | 203 | 0 | 1 |
| test_chroniclers | PASS | 0 | 102 | 0 | 0 |
| test_plea_book | PASS | 0 | 40 | 0 | 0 |
| test_stories_journey | PASS | 0 | 260 | 0 | 1 |
| test_story_claim | PASS | 0 | 51 | 0 | 0 |
| test_story_marks | PASS | 0 | 253 | 0 | 1 |
| test_story_town | PASS | 0 | 42 | 0 | 0 |
| test_town_life_journey | PASS | 0 | 220 | 0 | 1 |

**test_carters** (rc=0, 203 s)
```
CARTERS: 8/8 passed
```

**test_chroniclers** (rc=0, 102 s)
```
PASS CR8 old_empire/11/100: the knob colours more and more  [colour [0, 24, 69, 72], passed over [0, 2, 4, 5]]
PASS CR8 shattered_provinces/21/60: the knob colours more and more  [colour [0, 49, 61, 61], passed over [0, 2, 3, 3]]
PASS CR8 free_cities/7/300: the knob colours more and more  [colour [0, 14, 61, 67], passed over [0, 2, 4, 5]]
CHRONICLERS: 42/42 passed
```

**test_plea_book** (rc=0, 40 s)
```
PLEA BOOK: 10/10 passed
```

**test_stories_journey** (rc=0, 260 s)
```
SUMMARY 18/18
```

**test_story_claim** (rc=0, 51 s)
```
SUMMARY 13/13
```

**test_story_marks** (rc=0, 253 s)
```
PASS MK4 0 SCRIPT ERROR  [[]]
```

**test_story_town** (rc=0, 42 s)
```
SUMMARY 17/17
```

**test_town_life_journey** (rc=0, 220 s)
```
TOWNLIFE JOURNEY: 20/20 passed
```

**Taken by GT8, 22:51 UTC: test_plea_book, test_stories_journey, test_story_claim, test_story_marks, test_story_town, test_carters, test_chroniclers.** What is not named here is not mine.
**And taken by GT8, 22:59 UTC: test_town_life_journey, test_w_travel_live, test_war_brought, test_z_one_on_the_way.**

test_w_travel_live and test_z_one_on_the_way: not run here, GT9 has their rows in this same request.

