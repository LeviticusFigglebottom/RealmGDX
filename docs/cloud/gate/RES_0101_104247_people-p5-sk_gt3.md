# Result 0101_104247_people-p5-sk_gt3 (part, 1 to come, 11:32 UTC, by GT3)
- branch: claude/prod-people-p5-sk @ c52c96c18; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_first_evening_keys.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**On c52c96c183: test_place_word green; test_talk_menu red in three of 54 checks, MU22, MU3 and MU4 (country), whole below.** test_first_evening_keys follows. test_orientation_live, test_n_family_e2e and test_every_script_loads: superseded by 0101_110058_people-p5-sk2 (7b067c0ce7), GT6 and GT9 have them there.
```
[FAIL] MU22 :: no gossip begins with a word for a thing nobody has named; planted: without the rule it does -- [["It was you. {ago}, and we still set out {what}\'s cup.", "They found {what} at first light. Whoever did it walked away, and maybe not far.", "They had {beast} among the houses in {what}, {ago}. Everybody ran, and it only looked at them."], 24]
[FAIL] MU3 :: nothing about nothing (country) -- ["[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]"]
[FAIL] MU4 :: an answer once a day (country) -- ["[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"still there\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"hamlet:ask:hamlet_1\", \"The nets? That\\\'s Petra\\\'s to tell, at the water. And don\\\'t trouble Hilde with it. Hilde takes things to heart. Even Sigurd of Morormund has asked, and got no further.\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"still there\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"hamlet:ask:hamlet_1\", \"The nets? That\\\'s Petra\\\'s to tell, at the water. And don\\\'t trouble Hilde with it. Hilde takes things to heart. Even Sigurd of Morormund has asked, and got no further.\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"still there\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"hamlet
TALK MENU: FAIL (54 checks, 3 failed; 116 talks, 1940 pages, 18 rows at most)
TALK MENU: PASS
```

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_talk_menu

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_place_word | PASS | 60 | 3.4 | 2 |
| test_talk_menu | **red** | 661 | 6.2 | 2 |

test_talk_menu:
```
  [FAIL] MU22 :: no gossip begins with a word for a thing nobody has named; planted: without the rule it does -- [["It was you. {ago}, and we still set out {what}\'s cup.", "They found {what} at first light. Whoever did it walked away, and maybe not far.", "They had {beast} among the houses in {what}, {ago}. Everybody ran, and it only looked at them."], 24]
  [FAIL] MU3 :: nothing about nothing (country) -- ["[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_hamlet_1_p8 child/child\", \"hamlet:ask:hamlet_1\"]", "[\"child\", \"settlement_ha
  [FAIL] MU4 :: an answer once a day (country) -- ["[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"still there\"]", "[\"settlement_hamlet_1_p1 commoner/elder\", \"hamlet:ask:hamlet_1\", \"hamlet:ask:hamlet_1\", \"The nets? That\\\'s Petra\\\'s to tell, at the water. And don\\\'t trouble Hilde with it. Hilde takes things to heart. Even Sigurd of Morormund has asked, and got 
TALK MENU: FAIL (54 checks, 3 failed; 116 talks, 1940 pages, 18 rows at most)
```
