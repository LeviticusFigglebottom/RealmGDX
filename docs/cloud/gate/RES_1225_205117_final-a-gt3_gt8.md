# Result 1225_205117_final-a-gt3_gt8 (part, 3 to come, 21:36 UTC, by GT8)
- branch: claude/cloud-z-final@86ae5988; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_closed_in_the_valley | **FAIL** | 1 | 745 | 0 | 0 |
| test_country_settings | PASS | 0 | 241 | 0 | 0 |

**test_closed_in_the_valley** (rc=1, 745 s)
```
FAIL CV3 planted, the sheets left at work: the engine finds [] (CLOSED after 1.0 s: 2 sheets of the map at work)
CLOSED IN THE VALLEY: FAIL (1)
(tail)
ok   CV1 closed 3 s after the valley stands: ends with 0, left in the pool []
ok   CV2 CLOSED after 3.0 s: 2 sheets of the map at work
ok   CV2 at the tree's end the sheets have tasks and groups open: LEFT 0
ok   CV1 closed 8 s after the valley stands: ends with 0, left in the pool []
ok   CV2 CLOSED after 8.0 s: 2 sheets of the map at work
ok   CV2 at the tree's end the sheets have tasks and groups open: LEFT 0
FAIL CV3 planted, the sheets left at work: the engine finds [] (CLOSED after 1.0 s: 2 sheets of the map at work)
CLOSED IN THE VALLEY: FAIL (1)
```

**test_country_settings** (rc=0, 241 s)
```
```

**Taken by GT8, 21:07 UTC, on 86ae5988 as INBOX_GT8 says: test_country_settings, test_quit_while_loading, test_closed_in_the_valley.** What is not named here is not mine.

**test_country_settings green. test_closed_in_the_valley: one red, and it is the plant (CV3): this time the engine did not notice the two sheets left at work.** All that the player meets is green: closed 1, 3 and 8 s after the valley stands it ends with 0 and leaves nothing (CV1, CV2). It took 745 s here with others beside, 435 s on 23883a83, where it was green. One run on the plain 2671836802 follows.

**test_quit_while_loading: this run is no verdict: three of its ten closings were killed for memory (rc 137, after 12, 18 and 26 s); the seven others ended with 0.** It goes once more with nothing beside it.

