# Result 0101_101855_people-p5-e_gt4 (FINAL)
- branch: claude/prod-people-p5; run on 9a647eef; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_talk_menu on 9a647eef: 52 of 54; MU3 and MU4 (country) are red, and it is the game, by MQ's 67aab64f46.** It was green on 5c9bd12e, which has not that commit.
What the player meets: while a village's matter is his goal, whoever he asks gives the answer, and the question stands there again at once; asked again, the same words come ("The nets? That's Petra's to tell, at the water. ..."). And a child of the village is offered it (MU3).
**Cause, by the code (not tried):** `QuestGoal.sent_first` marks the row `hamlet:ask:<h>` as "sent" in every talk while that matter is the goal, not only with the one he is sent back to; and `_rows` lets a "sent" row past `_holds` altogether, so past "asked today already" and past "not of a child" too.
**A way that keeps MQ's cure:** let "sent" decide the order alone, as before, and let only the row that has something new pass `_was_asked`. `ValleyHamlets.decorate` knows it: the row for a `role` with `HamletBook.has_news(run, role)` gets a mark of its own (say "news": true), a stranger's row does not. test_hamlet_play (HP4) and test_quest_where (QW16b) are the other side of the scales.
Not in the build: a3292b54da has not got 67aab64f46.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_talk_menu | - | RED (exit 1) | 530 | 6.2 | 0 | - | 9a647eef |

test_talk_menu, the failing lines:
```
  [FAIL] MU3 :: nothing about nothing (country) -- ["[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]"]
  [FAIL] MU4 :: an answer once a day (country) -- ["[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"still there\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"hamlet:ask:hamlet_1\", \"The nets? That\\\'s Petra\\\'s to tell, at the water. And don\\\'t trouble Hilde with it. Hilde takes things to heart. Even Sigurd of Morormund has asked, and got no further.\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"still there\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"hamlet:ask:hamlet_1\",
SUMMARY 0/0
```
