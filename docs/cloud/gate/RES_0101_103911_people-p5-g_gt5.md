# Result 0101_103911_people-p5-g_gt5 (FINAL, 10:55 UTC, by GT5; 2 of 2)
- taken by GT5, 2027-01-01 10:43 UTC
- branch: claude/prod-people-p5 @ f03ba09a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 183 | 3.5 | 0 | 0 |
| test_talk_menu | **red** (exit 1) | 583 | 6.2 | 0 | 1 |

### test_talk_menu: failing lines
```
  [FAIL] MU3 :: nothing about nothing (country) -- ["[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]"]
  [FAIL] MU4 :: an answer once a day (country) -- ["[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"still there\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"hamlet:ask:hamlet_1\", \"The nets? That\\\'s Petra\\\'s to tell, at the water. And don\\\'t trouble Hilde with it. Hilde takes things to heart. Even Sigurd of Morormund has asked, and got no further.\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"still there\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"hamlet:ask:hamlet_1\", \"The nets? That\\\'s Petra\\\'s to tell, at the water. And don\\\'t trouble Hilde with it. Hilde takes things to heart. Even Sigurd of Morormund has asked, and got no further.\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"still there\"]", "[\"settlement_hamlet_1_p1 c
TALK MENU: FAIL (54 checks, 2 failed; 116 talks, 1934 pages, 18 rows at most)
```

## Notes
- test_talk_menu, 52 of 54: **MU3 and MU4 (country) are as on 9a647eef (GT4, 0101_101855, with the cause in MQ's 67aab64f46), so f03ba09a does not cure them.** The row is `hamlet:ask:hamlet_1` both times: it stands there again at once after its answer and gives the same words ("The nets? That's Petra's to tell, at the water..."), and the child settlement_hamlet_1_p8 is offered it. Everything in the town is green. test_every_script_loads is green.
