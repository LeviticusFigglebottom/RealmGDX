# Result 0101_022202_t-player2-road-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/cloud-t-as-player-p4 @ eb1142ca; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 02:25 UTC: test_first_look, test_own_past, test_news_asked_for, test_story_anchor_reach.** What is not named here is free.
**test_news_asked_for NA1: not the beginning,** the same row red both ways.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_look | eb1142ca | pass | 179 | 5.1 | 0 |
| test_own_past | eb1142ca | pass | 670 | 5.5 | 0 |
| test_news_asked_for [--fixed-fps 60] | eb1142ca | **FAIL** rc=1 | 120 | 4.9 | 0 |
| test_story_anchor_reach | eb1142ca | pass | 1027 | 5.4 | 0 |
| test_news_asked_for (REALM_TEST_AS_BEFORE=1) [--fixed-fps 60] | eb1142ca | **FAIL** rc=1 | 108 | 4.9 | 0 |

**test_news_asked_for [--fixed-fps 60]** @ eb1142ca (rc=1, 120 s)
```
FAIL NA1 five people asked three times each: no answer is longer | 5
```

**test_news_asked_for (REALM_TEST_AS_BEFORE=1) [--fixed-fps 60]** @ eb1142ca (rc=1, 108 s)
```
FAIL NA1 five people asked three times each: no answer is longer | 5
```
