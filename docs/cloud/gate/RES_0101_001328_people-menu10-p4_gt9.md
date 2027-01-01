# Result 0101_001328_people-menu10-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-people-p4-menu2 @ a2af0c5b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

1 name(s) not on the branch, not run.

**Taken by GT9, 00:18 UTC: test_talk_menu, test_talk_face_hamlet, test_watch_comes, test_flagon_first_minute.** What is not named here is free.

There is no test_watch_comes on a2af0c5b; I take it that test_w_watch_comes (game/tests/life) is meant, and run that.

**test_w_watch_comes WF4:** of the eight asked, one knows that it was he who burned the granary, and that one does not name him (0 of 1). Green on 8622dc8d (30 December, GT4). It hangs on who is asked, so it runs on the base fab4e31a, and on the newest join df6ebeac (0101_012637_people-join5-p4_gt9).


**Answer for WF4: it came with PEOPLE's branch.** On the base fab4e31a the row is green (1 knows, 1 names him); on a2af0c5b and on c21eafd4 the same one knows and keeps silent (0 of 1).
**And it is cured:** green on bcfec17e (0101_040223_people-final3-p4_gt6); GT6 has the cause, the menu dropped the lines of kind deed_consequence.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_menu | a2af0c5b | **FAIL** rc=1 | 453 | 5.9 | 0 |
| test_talk_face_hamlet | a2af0c5b | pass | 128 | 4.8 | 0 |
| test_watch_comes | a2af0c5b | **NOT RUN** | 0 |  | 0 |
| test_flagon_first_minute | a2af0c5b | pass | 94 | 5.6 | 0 |
| test_w_watch_comes | a2af0c5b | **FAIL** rc=1 | 116 | 4.6 | 0 |
| test_w_watch_comes (base_fab4e31a) | fab4e31a | pass | 136 | 4.6 | 0 |

**test_talk_menu** @ a2af0c5b (rc=1, 453 s)
```
  [FAIL] MU21 :: what has just come over the place is said first; idle talk leaves the greeting its place -- [["place!"], ["hook"]]
  [FAIL] MU12 :: greetings are sentences, and none comes twice within eight (country) -- [52, 35, [["again", "Here you are again."]]]
TALK MENU: FAIL (39 checks, 2 failed; 116 talks, 1498 pages, 18 rows at most)
SUMMARY 0/0
```

**test_watch_comes** @ a2af0c5b (rc=-2, 0 s)
```
no such suite on this commit
```

**test_w_watch_comes** @ a2af0c5b (rc=1, 116 s)
```
  [FAIL] [WF4] nobody praises the harvest, and he is named for it only by who knows it was he  -- 0 name him, 1 know
```
