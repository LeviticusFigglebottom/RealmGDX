# Result 0101_071721_people-five-b-p4_gt8 (FINAL, 07:53 UTC, by GT8)
- branch: claude/prod-people-p4-join@a3292b54; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_sk_house_burns | PASS | 0 | 218 | 0 | 1 |
| test_sk_magic_tutor | PASS | 0 | 441 | 0 | 0 |
| test_sk_teachers_live | **FAIL** | 1 | 430 | 0 | 0 |
| test_talk_menu | PASS | 0 | 508 | 0 | 1 |
| test_talk_stays | PASS | 0 | 334 | 0 | 1 |

**test_sk_house_burns** (rc=0, 218 s)
```
```

**test_sk_magic_tutor** (rc=0, 441 s)
```
```

**test_sk_teachers_live** (rc=1, 430 s)
```
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 1068 }, true, "\"Your arm\'s done for today, whatever you say. Come back tomorrow.\"", { "met": true, "row": "", "card": false, "at": 1077 }, false, "full", { "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 489 }, true]]
FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["charm", { "met": true, "row": "", "card": false, "at": 970 }, "\"First, stop looking at what you want. They can see you looking. Now, what is this worth? No. What is it worth to me?\""]]; ["smithing: orin_forge 11:11 (-19, 14)", "trade: maelis_coin 16:04 (9, -17)", "charm: marta_quillfeather 16:10 (-20, -23)", "medicine: edyth_barrow 16:21 (-17, 13)", "stewardship: rowan_ash 16:33 (-10, -28)", "scouting: lyra_fenwick 16:46 (38, 14)", "tactics: torwald_reed 16:53 (14, 11)", "unarmed: garren_pike 16:59 (3, -5)", "leadership: ser_aldric 17:07 (37, 16)", "roguery: dain_copper 18:20 (-14, -6)", "athletics: tessa_road 18:24 (-10, -13)", "riding: maud_harrow 18:36 (13, 43)"]; heir 0 -> 1]
SK teachers live: 9/11 checks passed
```

**test_talk_menu** (rc=0, 508 s)
```
SUMMARY 0/0
```

**test_talk_stays** (rc=0, 334 s)
```
SUMMARY 0/0
```

**GT8 plays five of these: talk_menu, talk_stays, sk_teachers_live, sk_house_burns, sk_magic_tutor** (the last is GT10's too, mine had begun). GT7 has first_half, followups and errands_by_screen; GT10 fallen_ruler_told.

**test_talk_menu and test_talk_stays are green on a3292b54**, the sha with "one matter a visit" and "later ends the scene" in it.

**test_sk_teachers_live: 9 of 11; TL2 and TL6 are red for one person only, Marta and her charm.** In both rows she is met and her talk opens, and the row that asks for her lesson is not there ("met": true, "row": ""). The other eleven lessons of TL6 have their person and their row, the smith's in TL1 and TL2 as well. So the cure for the lessons (ba75789d) holds for everybody but her. Nor did TL2 get her lesson past the talk: the card that stood open was still the smith's ("Your arm's done for today"), nothing was learnt. She is the one who has a matter of her own in this journey (Wilkin), and the test knows that: where her scene stands in front it presses "later" (scene:row:later or refuse), closes the talk and asks again (test_sk_teachers_live.gd, _ask). Just this is what the two rules of this join changed, "one matter a visit" and "later ends the scene", so look first at what her talk holds the second time; read from the code and the output, not probed. A player who wants to learn charm from her would not find the question. On 9c5667d7 TL1 to TL4 were red for many (GT3).

**test_sk_house_burns and test_sk_magic_tutor are green: four of five.** Newer: a5ad306e (0101_075222, 0101_075224).

