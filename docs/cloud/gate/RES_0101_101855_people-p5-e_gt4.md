# Result 0101_101855_people-p5-e_gt4 (FINAL)
- branch: claude/prod-people-p5; run on 9a647eef; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

test_own_past: superseded by 0101_101940_people-p5-f-own-past-not-the-one-of-p5-e, see there (fd055124).

test_sk_teachers_live: superseded by 0101_104247_people-p5-sk, see there (c52c96c1).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_talk_menu | - | RED (exit 1) | 530 | 6.2 | 0 | - | 9a647eef |

test_talk_menu, the failing lines:
```
  [FAIL] MU3 :: nothing about nothing (country) -- ["[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]"]
  [FAIL] MU4 :: an answer once a day (country) -- ["[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"still there\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"hamlet:ask:hamlet_1\", \"The nets? That\\\'s Petra\\\'s to tell, at the water. And don\\\'t trouble Hilde with it. Hilde takes things to heart. Even Sigurd of Morormund has asked, and got no further.\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"still there\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"hamlet:ask:hamlet_1\",
SUMMARY 0/0
```
