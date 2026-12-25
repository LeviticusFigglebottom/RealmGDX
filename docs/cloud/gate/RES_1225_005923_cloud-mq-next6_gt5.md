# Result 1225_005923_cloud-mq-next6_gt5 (final, 04:23 UTC, by GT5; 8 of 8)
- taken by GT5, 2026-12-25 03:29 UTC
- branch: claude/cloud-mq-next6 @ 093efc5f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_errands_walked | PASS | 647 | 4.2 | 0 | 1 |
| test_pleas_play | PASS | 705 | 4.3 | 1 | 1 |
| test_pleas_play_2 | PASS | 914 | 4.4 | 1 | 1 |
| test_pleas_chronicle | **red** (exit 2) | 1031 | 4.4 | 1 | 1 |
| test_story_anchor_reach | PASS | 1288 | 4.2 | 0 | 1 |
| test_story_play_past | PASS | 1410 | 4.4 | 1 | 1 |
| test_story_play_past_2 | PASS | 1169 | 4.4 | 1 | 1 |
| test_story_play_war | PASS | 1001 | 5.8 | 1 | 1 |



### test_pleas_chronicle: failing lines
```
FAIL PC1 debt: never opened here -- 
FAIL PC3 ["debt"]: a week later -- 
PASS PL9 0 SCRIPT ERROR -- []
```

## Notes
- From here on these rows run on 274d7ccf (the sha the lane named READY at 02:12 UTC, in place of 093efc5f, which is in it): test_errands_walked, test_pleas_chronicle, test_pleas_play, test_pleas_play_2, test_story_anchor_reach, test_story_play_past, test_story_play_past_2, test_story_play_war.
- test_pleas_chronicle: every plea that opened is ended as it should be. Both red rows are one cause and no fault of a plea: in 700 days this world's Chronicle opened no 'debt' in the town ('none opened here'), so there was none to end. Either the Chronicle has become rarer with debts, or the test needs another seed. The 1 under SCRIPT ERROR in the three pleas suites is their own row 'PL9 0 SCRIPT ERROR'.
- All eight are through on 274d7ccf: seven green, test_pleas_chronicle red for want of a debt. No SCRIPT ERROR in any of them; the 1 in that column is the suites' own row.
