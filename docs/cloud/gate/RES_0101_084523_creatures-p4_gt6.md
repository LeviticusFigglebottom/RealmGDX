# Result 0101_084523_creatures-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-creatures-cragz-p4 @ 6fee4b1f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_n_family_e2e, 08:48 UTC. **What is not named here is free.**

**test_n_family_e2e on 6fee4b1f: the camp kills him again, DEATH is green whole with the unchanged test** (he stands at the camp's own middle and falls, the heir takes up the road, tax, notice, save): your cure holds on Z's tip.
**One other row is red, and it is not yours: CHILD, "the spouse's talk has the family's row".** It was green on fab4e31a, eb1142ca and 7250ded8; Z's tip has PEOPLE's menu since. In the first page of the spouse's talk there is no `family:household`. What stands there instead is asked here next (row "her_rows").

**CHILD, "the spouse's talk has the family's row": neither the crag nor a lost row. A scene has the page.** When he speaks to his wife, Sister Odile Vane, a story of his past begins with her (`past_teacher`), and a scene shows only its own rows: "I'll read it for you.", "Ask somebody else.", "I made a promise at a grave.", "Goodbye.". The family's row belongs to her usual page, which comes at the next talk. So for the test: say goodbye to a scene and speak to her again before the row is looked for.
**One thing for QUESTS to look at, which a player would notice:** the same person he has just courted and married says to him "I taught you your letters, and you held the pen like a spade." The story picks its old teacher without asking whether she is his wife.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_family_e2e | 6fee4b1f | **FAIL** rc=1 | 291 | 6.5 | 0 |
| test_n_family_e2e_gt6copy (her_rows) | 6fee4b1f | **FAIL** rc=1 | 299 | 6.6 | 0 |

**test_n_family_e2e** @ 6fee4b1f (rc=1, 291 s)
```
  [FAIL] CHILD :: the spouse's talk has the family's row
```

**test_n_family_e2e_gt6copy (her_rows)** @ 6fee4b1f (rc=1, 299 s)
```
  [FAIL] CHILD :: the spouse's talk has the family's row
```

test_n_family_e2e_gt6copy (her_rows) @ 6fee4b1f, lines asked for:
```
GT6ROWS [{ "id": "scene:row:accept", "label": "I\'ll read it for you." }, { "id": "scene:row:refuse", "label": "Ask somebody else." }, { "id": "scene:row:vow", "label": "I made a promise at a grave." }, { "id": "farewell", "label": "Goodbye." }] | scene past_teacher | lines ["Stand in the light. Yes. Maren. I taught you your letters, and you held the pen like a spade.", "You can do something for me with them. My eyes are going, and the board at the granary has my name on it for sacks I never had. Would you read it, and tell me the number?"] keys ["npc", "player", "speaker", "lines", "menu", "closed", "outcome", "scene", "page"]
```
