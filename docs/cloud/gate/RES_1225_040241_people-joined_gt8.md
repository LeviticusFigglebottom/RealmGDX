# Result 1225_040241_people-joined_gt8 (final, 12:50 UTC, by GT8)
- branch: claude/prod-people-places@6c50e647; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_pages_ahead | **FAIL** | 1 | 188 | 0 | 1 |
| test_settlement_actors | PASS | 0 | 82 | 0 | 0 |
| test_valley_life | PASS | 0 | 203 | 0 | 2 |
| test_w_court_live | PASS | 0 | 176 | 0 | 1 |

**test_pages_ahead** (rc=1, 188 s)
```
CHECK FAIL PA1: journal, pack and map stand before the first key [&"journal"]
CHECK FAIL PA5: a frame of the card's wait builds one piece, never two [0, 0]
CHECK FAIL PA2: one piece a frame, never two 0
CHECK FAIL PA2: in the end all ten stand 3
CHECK FAIL PA4: the chronicle tab finds its book ready [0, 1]
CHECK FAIL PA4: a new day, and the book is read anew [0, 2]
TEST pages_ahead FAIL (9 checks, 6 failed)
```

**test_settlement_actors** (rc=0, 82 s)
```
PASS seed 4: talk to Ragnmund Grimbjornson (commoner) opens with the settlement's own talk: "A rider in good cloth passed through at dawn and asked after nothing, which is how you know it mattered."
SUMMARY 39/39
```

**test_valley_life** (rc=0, 203 s)
```
AI_VALLEY_LIFE_SUMMARY: passed=17 failed=0 total=17
```

**test_w_court_live** (rc=0, 176 s)
```
W_COURT_SUMMARY: passed=21 failed=0 total=21
```

**Taken by GT8, 04:06 UTC: test_settlement_actors, test_valley_life, test_w_court_live.** What is not named here is not mine.

