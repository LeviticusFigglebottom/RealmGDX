# Result 0101_030100_t-player4-sorted-p4_gt9 (part, 2 to come, by GT9)
- branch: claude/cloud-t-as-player-p4 @ b4500646; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 03:02 UTC: test_n_family_e2e, test_news_asked_for, test_life_regard, test_w_travel_live.** What is not named here is free.
test_n_tavern_e2e and test_life_factions: superseded by the last round (7250ded8: 0101_032502 and 0101_032501). What is left here runs on 7250ded8 too; the game is the same.

**test_news_asked_for NA1: not the hall** (GT10 has it red on eb1142ca with REALM_TEST_AS_BEFORE=1 as well). Somebody asked for news answers in five lines where the talk's page holds four, so the last one runs off. Katla's answer begins with "Sit a moment. It's better sitting down.", a line before the news itself; that is the kind of line to look at. The row "base" says whether batch 11 has it.

**test_n_family_e2e: the "Go on" card was not the cause, the same ten rows are red as on eb1142ca (GT6).** One thing makes all ten: he stands in the bandit camp for two minutes and does not fall, so there is no heir, no death and nothing of it in the save. PERFORM and CHILD are green. The base is green (GT6). GT6 has the cause (RES_0101_022200_t-player2-nights-p4_gt6, 03:22 UTC): he stands on a thing 0.44 m high in the middle of the camp, which the two blades cannot climb. Chance of a few decimetres for the test, and an old hole in the game: who steps up there is safe. So no repeat here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_family_e2e | b4500646 | **FAIL** rc=10 | 449 | 6.6 | 0 |
| test_news_asked_for [--fixed-fps 60] | b4500646 | **FAIL** rc=1 | 118 | 4.9 | 0 |
| test_w_travel_live | 7250ded8 | pass | 279 | 5.6 | 0 |

**test_n_family_e2e** @ b4500646 (rc=10, 449 s)
```
  [FAIL] DEATH :: standing in the bandit camp the player falls
  [FAIL] DEATH :: the heir takes up the road (generation 2) -- Maren Tanner
  [FAIL] DEATH :: the parent is in the lineage, dead
  [FAIL] DEATH :: the purse passes on less the tax -- tax=-1 purse 90 -> 90
  [FAIL] DEATH :: the heir stands at home on their feet
  [FAIL] DEATH :: a notice remembers the parent
  [FAIL] DEATH :: the last card names parent and heir
  [FAIL] DEATH :: a resident remarks on the parent -- Marta Quillfeather: "Not bad at all."
  [FAIL] SAVE :: the family's records come back the same
  [FAIL] SAVE :: the heir, the lineage, the children and the pet
```

**test_news_asked_for [--fixed-fps 60]** @ b4500646 (rc=1, 118 s)
```
FAIL NA1 five people asked three times each: no answer is longer | 5
```
