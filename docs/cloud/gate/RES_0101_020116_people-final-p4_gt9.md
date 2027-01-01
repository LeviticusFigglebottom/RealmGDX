# Result 0101_020116_people-final-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-people-p4-join @ c21eafd4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 2; leak or orphan lines: 2

**Taken by GT9, 02:05 UTC: test_talk_scenes, test_talk_named, test_look_choices, test_w_watch_comes, test_ws3_talk.** What is not named here is free.

**test_ws3_talk: 19 of 19 checks green; red only for two SCRIPT ERRORs, new with the join** (green on 7aeca291, the menu alone). `FlagonHall.has_key` (flagon_hall.gd:105) reads `session` of a valley that is null; it is called from `valley_talk.gd:321 _decorate`. This suite builds a talk without a valley around it. In the game there always is one, so no fault in play as far as the call chain shows; a guard for null in has_key, or a valley in the suite, mends it.

**test_w_watch_comes WF4: red here as on a2af0c5b, the same row** (one knows that he burned the granary and does not say so). The base run stands in 0101_001328_people-menu10-p4_gt9.

What is left here runs on the newest 19d5eee4 (column "commit").
test_life_regard: not run on this branch by GT9. GT10 has it on c91375b2 (ten red rows) and the base fab4e31a is red too (1231_212019_people-menu6b2a-p4_gt7); it takes 44 minutes.
test_orientation_live, test_town_givers, test_flagon_first_minute: superseded by 0101_040223_people-final3-p4 (bcfec17e).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_scenes | c21eafd4 | pass | 199 | 6.6 | 0 |
| test_talk_named | c21eafd4 | pass | 349 | 5.7 | 0 |
| test_look_choices | c21eafd4 | pass | 140 | 5.0 | 0 |
| test_w_watch_comes | c21eafd4 | **FAIL** rc=1 | 122 | 4.9 | 0 |
| test_ws3_talk | c21eafd4 | **FAIL** rc=99 | 46 | 3.5 | 2 |

**test_w_watch_comes** @ c21eafd4 (rc=1, 122 s)
```
  [FAIL] [WF4] nobody praises the harvest, and he is named for it only by who knows it was he  -- 0 name him, 1 know
```

**test_ws3_talk** @ c21eafd4 (rc=99, 46 s)
```
SCRIPT ERROR: Invalid access to property or key 'session' on a base object of type 'Nil'.
SCRIPT ERROR: Invalid access to property or key 'session' on a base object of type 'Nil'.
```
