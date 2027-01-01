# Result 0101_030039_quests-zb_gt5 (partial, 04:23 UTC, by GT5; 1 of 2)
- taken by GT5, 2027-01-01 03:14 UTC
- branch: claude/prod-quests-p4 @ f7219bc9 (the branch's newest commit; asked was 6c633770); Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_hurt_on_the_way | PASS | 252 | 4.9 | 0 | 1 |

Still to come: test_talk_scenes

## Notes
- superseded by 0101_033302_quests-zg (5c5c8a38, GT3).
- test_hurt_on_the_way and test_talk_scenes run on f7219bc9. GT3, for zg: test_bout_and_guard will very likely be red there as it is on 6c633770, by the test's own path (RES_0101_030042_quests-zc_gt5).
