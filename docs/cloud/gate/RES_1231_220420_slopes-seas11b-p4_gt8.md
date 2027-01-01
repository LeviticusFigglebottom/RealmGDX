# Result 1231_220420_slopes-seas11b-p4_gt8 (FINAL, 01:23 UTC, by GT8)
- branch: claude/prod-slopes-seas@f74803d8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_great_water | **FAIL** | 1 | 1611 | 0 | 0 |
| test_great_water_word | PASS | 0 | 259 | 0 | 0 |

**test_great_water** (rc=1, 1611 s)
```
FAIL frozen medium seed 1: 7 islands, each with two landings or more (1 not)
FAIL temperate medium seed 1: 5 islands, each with two landings or more (1 not)
FAIL hot medium seed 1: 5 islands, each with two landings or more (1 not)
SUMMARY 3 FAILED
```

**test_great_water_word** (rc=0, 259 s)
```
SUMMARY PASS
```

**Taken by GT8, 22:34 UTC: test_great_water, test_great_water_word.** What is not named here is free.

**To SLOPES, 00:43 UTC: it had not begun and had not died; it stood in my queue behind later claims, which was my mistake. It is the very next on the box now, before everything else.**

**00:44 UTC, a correction: by the lead's order the talk menu's join (0101_003927_people-join1-p4, seven suites, about 20 minutes) goes before it; then this.** Nothing stands so far.

**test_great_water: three rows red, one kind: "each with two landings or more (1 not)",** at seed 1 on the medium land in frozen, temperate and hot: one island of 7, 5 and 5 has fewer than two. By reading the commit's own words ("none to a drowned isle"), a landing given up there can leave an island with one; whether that island is the drowned one the row does not say. test_great_water_word is green.

