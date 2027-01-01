# Result 0101_000127_people-menu9-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-menu2 @ ea6e93cc; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_n_rv_words_e2e, 00:04 UTC. **What is not named here is free.**

**test_n_rv_words_e2e on ea6e93cc: one row red of 22; theft, night and court green.** "Who should I know here?" is offered (`menu:who`), its answer names a real person, and asking goes on from there: a newcomer can ask again, which 6b2a4c5a had lost.
- Red is the other half of that row, "nobody he has not heard of": `people:72057594037927951` (Edyth) stands on the page. It is the fourth person he speaks with ("after 4"); one of the three before may well have named her, and the row does not ask for that. Most likely the test's: it should compare with the names he has heard (TalkMenu keeps them).
- Worth a look: the answer names **Orin**, but the page after it offers Edyth and not Orin. The row "now he can ask after one he was told of" is green all the same, for it takes any `people:` row. So whether whom one has just been told of can be asked about is not shown.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_rv_words_e2e | ea6e93cc | **FAIL** rc=1 | 239 | 5.0 | 0 |

**test_n_rv_words_e2e** @ ea6e93cc (rc=1, 239 s)
```
  [FAIL] GOSSIP :: the questions offer "Who should I know here?", and nobody he has not heard of -- ["topic:town", "people:72057594037927951", "menu:who", "topic:self", "menu:more", "menu:back"] after 4
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```
