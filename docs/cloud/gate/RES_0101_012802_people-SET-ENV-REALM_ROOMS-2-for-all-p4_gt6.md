# Result 0101_012802_people-SET-ENV-REALM_ROOMS-2-for-all-p4_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-people-p4-join @ e2ba324c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_n_rv_words_e2e, test_valley_memory_journey, 01:29 UTC. **What is not named here is free.**
**Each run here with REALM_ROOMS=2 set, as asked.**

04:08 UTC: both run on the newest tip e2ba324c instead of a501e123.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_rv_words_e2e | e2ba324c | **FAIL** rc=3 | 323 | 5.3 | 0 |

**test_n_rv_words_e2e** @ e2ba324c (rc=3, 323 s)
```
  [FAIL] GOSSIP :: the questions offer "Who should I know here?", and nobody he has not heard of -- [] after 8
  [FAIL] GOSSIP :: the answer names a real person of the town (bounded) -- 1 lines, names ''
  [FAIL] GOSSIP :: now he can ask after one he was told of just now, and there is a way back -- []
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```
