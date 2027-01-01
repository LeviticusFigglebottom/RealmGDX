# Result 0101_012802_people-SET-ENV-REALM_ROOMS-2-for-all-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ e2ba324c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_n_rv_words_e2e, test_valley_memory_journey, 01:29 UTC. **What is not named here is free.**
**Each run here with REALM_ROOMS=2 set, as asked.**

04:08 UTC: both run on the newest tip e2ba324c instead of a501e123.

**test_n_rv_words_e2e on e2ba324c: 18 of 21; the three reds are one: nobody offers "Who should I know here?".** A probe (who_is_asked) says whom he asked: two children, and baker, priest (Odile), captain (Torwald Reed), commoner (Brannoc), clerk (Rowan Ash), guard (Garren Pike). **Five of the eight have a trade that talk_menu.json lists under `knows_people`, and not one of the five has the row**, on a newcomer's first morning. So it is not who happened to stand there: `_who_row` finds `_to_know` empty for all of them. Green on 85bc8f0f, before 4c2550d19a ("nobody is named whom he could not ask after"), which ties the row to `rel(npc, id)` being known; that is where I would look first (read, not tried).
For a newcomer that question is the way into the town, so it is a loss in the game, not only in the test. The rest of the suite, theft, night and court, is green.

test_valley_memory_journey: see the row; MJ3 is the old one.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_rv_words_e2e | e2ba324c | **FAIL** rc=3 | 323 | 5.3 | 0 |
| test_valley_memory_journey [--fixed-fps 60] | e2ba324c | **FAIL** rc=1 | 375 | 5.4 | 0 |
| test_n_rv_words_gt6copy (who_is_asked) | e2ba324c | pass | 179 | 5.1 | 0 |

**test_n_rv_words_e2e** @ e2ba324c (rc=3, 323 s)
```
  [FAIL] GOSSIP :: the questions offer "Who should I know here?", and nobody he has not heard of -- [] after 8
  [FAIL] GOSSIP :: the answer names a real person of the town (bounded) -- 1 lines, names ''
  [FAIL] GOSSIP :: now he can ask after one he was told of just now, and there is a way back -- []
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

**test_valley_memory_journey [--fixed-fps 60]** @ e2ba324c (rc=1, 375 s)
```
FAIL MJ3 the book opens at the leaf where the same event stands under its year  [The Chronicle of Pellaemund / The Empire of Osuric · 17 Ciderfall, Year 5 · 1,277 souls / The treasury holds 30,790 · taxes at 2 in the hundred · no host in the field · at peace /  / Written by Yvain of Halilwyn, scholar of Pellaemund: hard, and proud of it. Holds with the Empire of Osuric. / 25 Leafshed, Year 2 / The missing caravan at Pellaemund came to nothing. May all our troubles learn from it. / Because of this: Leafshed, Year 2 — A missing caravan reaches Pellaemund / 25 Leafshed, Year 2 / A missing caravan
PASS MJ10 nothing slips in the words, no SCRIPT ERROR; planted: a place that is not there opens nothing  [[] []]
```

test_n_rv_words_gt6copy (who_is_asked) @ e2ba324c, lines asked for:
```
PROBE children_0: role <null> trade child at (-7.609233, 3.24947, 14.75944), first ["menu:questions", "farewell"], questions ["menu:strange", "topic:self", "menu:back"], in the hall false
PROBE baker: role <null> trade baker at (-16.60267, 3.25, 3.101487), first ["menu:questions", "farewell"], questions ["topic:town", "topic:self", "raised:ask", "topic:prices", "menu:where", "menu:back"], in the hall false
PROBE odile_vane: role <null> trade priest at (-16.55059, 3.25, -3.60256), first ["hook:ask", "menu:questions", "farewell"], questions ["topic:town", "people:72057594037927951", "topic:self", "raised:ask", "menu:where", "menu:back"], in the hall false
PROBE children_1: role <null> trade child at (-9.997159, 3.206693, 15.99829), first ["menu:questions", "farewell"], questions ["menu:strange", "topic:self", "menu:back"], in the hall false
PROBE torwald_reed: role <null> trade captain at (11.85792, 3.25, 1.070805), first ["hook:ask", "menu:questions", "farewell"], questions ["topic:town", "topic:self", "raised:ask", "teach:tactics", "menu:where", "menu:back"], in the hall false
PROBE brannoc: role <null> trade commoner at (13.61658, 3.25, -5.298414), first ["menu:questions", "farewell"], questions ["topic:town", "people:72057594037927937", "topic:self", "raised:ask", "menu:where", "menu:back"], in the hall false
PROBE rowan_ash: role <null> trade clerk at (-4.199915, 3.25, -8.100159), first ["hook:ask", "hunt:licence", "menu:questions", "farewell"], questions ["topic:town", "topic:self", "raised:ask", "teach:stewardship", "menu:where", "menu:back"], in the hall false
PROBE garren_pike: role <null> trade guard at (2.083659, 3.25, 10.17665), first ["menu:questions", "farewell"], questions ["topic:town", "people:72057594037927955", "people:72057594037927947", "topic:self", "menu:more", "menu:back"], in the hall false
```
