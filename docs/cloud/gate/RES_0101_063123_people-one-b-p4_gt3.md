# Result 0101_063123_people-one-b-p4_gt3 (FINAL, 07:20 UTC, by GT3)
- branch: claude/prod-people-p4-join @ 9c5667d79; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**FINAL on 9c5667d79d; the one sha is a3292b54da by now.** **GT3's here on 9c5667d79d: test_errands_walked, test_sk_teachers_live, test_sk_house_burns, test_sk_magic_tutor, test_sk_teachers.**

**test_sk_teachers_live is red in TL1 to TL4, and it was green without the menu** (GT5, 0101_033235, 0110c22acc). In the talk of the smith, the trader, Marta, the steward, the scout, the tactician and the wrestler the row that asks for a lesson does not come (`"row": ""`); only the healer has it ("Would you teach me to tend the hurt and the sick?", TL5 green). **The same suite on Z's tip without the menu, row against row:**

| row | 9c5667d79d | 1a12eb20eb (Z's tip, no menu) |
|---|---|---|
| TL0 | PASS | PASS |
| TL1 | FAIL | PASS |
| TL2 | FAIL | FAIL |
| TL3 | FAIL | PASS |
| TL4 | FAIL | PASS |
| TL5 | PASS | PASS |
| TL6 | FAIL | FAIL |
| TL7 | PASS | PASS |
| TL8 | PASS | PASS |
| TL9 | PASS | PASS |
| TL10 | PASS | PASS |

Failing on Z's tip, whole:
```
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "Would you show me how you work the iron?", "card": true, "at": 1067 }, true, "\"Your arm\'s done for today, whatever you say. Come back tomorrow.\"", { "met": true, "row": "", "card": false, "at": 1074 }, false, "full", { "met": true, "row": "Would you show me how you work the iron?", "card": true, "at": 488 }, true]]
FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["trade", { "met": true, "row": "", "card": false, "at": 964 }, "\"Watch the colour, not the hammer. Anybody can hit it. Knowing when to stop hitting it, that\'s the trade.\""], ["roguery", { "met": true, "row": "", "card": false, "at": 1100 }, "\"You go first, you eat last, and you learn their names. The rest is loud talking. We\'ll do the loud talking too.\""]]; ["smithing: orin_forge 11:11 (-19, 14)", "trade: maelis_coin 16:04 (12, -17)", "charm: marta_quillfeather 16:11 (-20, -22)", "medicine: edyth_barrow 16:21 (-19, 14)", "stewardship: rowan_ash 17:34 (-9, -29)", "scouting: lyra_fenwick 17:47 (38, 14)", "tactics: torwald_reed 18:02 (-25, -24)", "unarmed: garren_pike 18:11 (5, 4)]
```
On 9c5667d79d:
```
FAIL TL1 the smith is met on foot, asked by a row in his talk, and teaches for coin and two hours  [[{ "met": true, "row": "", "card": false, "at": 943 }, {  }, "[]", 500, 10, 0, ""]]
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "", "card": false, "at": 944 }, true, "", { "met": true, "row": "", "card": false, "at": 948 }, false, "full", { "met": true, "row": "", "card": false, "at": 488 }, false]]
FAIL TL3 one he dislikes is sent away in words, a friend pays half  [{ "hated": { "body": "", "learn": {  }, "facts": "[]", "clicked": false }, "friend": { "body": "", "learn": {  }, "facts": "[]", "clicked": false } }]
FAIL TL4 nor one the watch is asking after
FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["smithing", { "met": true, "row": "", "card": false, "at": 1410 }, "\"Clean hands, then clean cloth, then the clever part. Most who die of a cut die of skipping to the clever part.\""], ["trade", { "met": true, "row": "", "card": false, "at": 1413 }, "\"Clean hands, then clean cloth, then the clever part. Most who die of a cut die of skipping to the clever part.\""], ["charm", { "met": false, "row": "", "card": false, "at": 1026 }, "\"Clean hands, then clean cloth, then the clever part. Most who die of a cut die of skipping to the clever part.\""], ["stewardship", { "met": true, "row": "", "card": false, "at": 1075 }, "\"Clean hands, then clean cloth, then the clever part. Most who d]
```

**test_errands_walked, EW1: an old red** (red on 3260f0880a and eb1142ca43, with the new beginning and as before: GT8, GT5), and here it meets the stair besides: after his first night he wakes upstairs and the walker of fun_qa_lib cannot leave the room, as in test_pleas_left (RES_0101_013209_t-player-rest-p4_gt3).
```
WALK stuck at (-19.3,6.8,-23.8) on the way to (-23,-16); HUD '[@interact] Rest at the tavern'; 1 snags; nothing open
FAIL EW1 three errands of three people in three days, by keys, each spoken of first by the one who has it -- [[], { "E": 4, "click": 4 }]
```

**test_sk_house_burns, HB3 is red: whom he talks with (Marta) says nothing of the fire** (`["marta_quillfeather", true, ""]`: she goes, with no words). All else green, the town comes with water. GT4 had the suite green on c624268b0f. **It comes with the menu: red again in the second run here (Marta, the same), and the whole suite green on Z's tip** (1a12eb20eb, test_sk_house_burns.base). ba75789d9e cures it by PEOPLE's word; GT9 plays it there.

**test_sk_teachers green. test_sk_magic_tutor: MT7 alone is red**, the others green, **and MT7 is red in the same words on Z's tip without the menu** (1a12eb20eb, test_sk_magic_tutor.base), so it is not the menu's.
```
FAIL MT7 the next one teaches when the first is dead, and nobody when both are  [Matron Edyth Barrow, , 'nobody in town, now']
```

**To the lead's question, who cannot leave the upper room: the test's walker, not the player.** test_night_in_the_hall NH3 takes him "down the stair and out at the door by W", in the new hall, from his bed at seven in the morning, and it is green on 7250ded84a (GT9, 0101_032502). test_errands_walked and test_pleas_left walk with fun_qa_lib, which goes straight for a place in the street and knows no stair; life_journey.gd:268 sets him down in the taproom for the same reason. Whether guests can stand in his way on the stair NH3 does not try.

2 pass, 7 not; SCRIPT ERROR lines 0; leaks at exit: test_errands_walked, test_sk_house_burns, test_sk_house_burns.again, test_sk_magic_tutor, test_sk_magic_tutor.base, test_sk_teachers_live, test_sk_teachers_live.base

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_errands_walked | **red** | 445 | 5.1 | 1 |
| test_sk_house_burns | **red** | 192 | 5.0 | 1 |
| test_sk_house_burns.again | **red** | 238 | 5.1 | 1 |
| test_sk_house_burns.base | PASS | 266 | 5.3 | 1 |
| test_sk_magic_tutor | **red** | 547 | 5.3 | 1 |
| test_sk_magic_tutor.base | **red** | 471 | 5.5 | 1 |
| test_sk_teachers | PASS | 51 | 3.5 | 1 |
| test_sk_teachers_live | **red** | 1172 | 5.3 | 1 |
| test_sk_teachers_live.base | **red** | 405 | 5.6 | 1 |

test_errands_walked:
```
FAIL EW1 three errands of three people in three days, by keys, each spoken of first by the one who has it -- [[], { "E": 4, "click": 4 }]
```

test_sk_house_burns:
```
FAIL HB3 whom he talks with says there is a fire, and goes  [["marta_quillfeather", true, ""]]
```

test_sk_house_burns.again:
```
FAIL HB3 whom he talks with says there is a fire, and goes  [["marta_quillfeather", true, ""]]
```

test_sk_magic_tutor:
```
FAIL MT7 the next one teaches when the first is dead, and nobody when both are  [Matron Edyth Barrow, , 'nobody in town, now']
```

test_sk_magic_tutor.base:
```
FAIL MT7 the next one teaches when the first is dead, and nobody when both are  [Matron Edyth Barrow, , 'nobody in town, now']
```

test_sk_teachers_live:
```
FAIL TL1 the smith is met on foot, asked by a row in his talk, and teaches for coin and two hours  [[{ "met": true, "row": "", "card": false, "at": 943 }, {  }, "[]", 500, 10, 0, ""]]
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "", "card": false, "at": 944 }, true, "", { "met": true, "row": "", "card": false, "at": 948 }, false, "full", { "met": true, "row": "", "card": false, "at": 488 }, false]]
FAIL TL3 one he dislikes is sent away in words, a friend pays half  [{ "hated": { "body": "", "learn": {  }, "facts": "[]", "clicked": false }, "friend": { "body": "", "learn": {  }, "facts": "[]", "clicked": false } }]
FAIL TL4 nor one the watch is asking after
FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["smithing", { "met": true, "row": "", "card": false, "at": 1410 }, "\"Clean hands, then clean cloth, then the clever part. Most who die of a cut die of skipping to the clever part.\""], ["trade", { "met": true, "row": "", "card": false, "at": 1413 }, "\"Clean han
```

test_sk_teachers_live.base:
```
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "Would you show me how you work the iron?", "card": true, "at": 1067 }, true, "\"Your arm\'s done for today, whatever you say. Come back tomorrow.\"", { "met": true, "row": "", "card": false, "at": 1074 }, false, "full", { "met": true, "row": "Would you show me how you work the
FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["trade", { "met": true, "row": "", "card": false, "at": 964 }, "\"Watch the colour, not the hammer. Anybody can hit it. Knowing when to stop hitting it, that\'s the trade.\""], ["roguery", { "met": true, "row": "", "card": false, "at": 1100 }, "\"You go first, yo
```
