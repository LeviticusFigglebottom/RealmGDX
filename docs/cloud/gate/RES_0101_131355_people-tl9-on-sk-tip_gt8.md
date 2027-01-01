# Result 0101_131355_people-tl9-on-sk-tip_gt8 (FINAL, 13:52 UTC, by GT8)
- branch: claude/cloud-sk-after@b2011ff8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_sk_teachers_live | **FAIL** | 1 | 431 | 0 | 1 |
| test_sk_teachers_live_shelfprobe | **FAIL** | 1 | 158 | 0 | 0 |

**test_sk_teachers_live** (rc=1, 431 s)
```
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 1067 }, true, "\"Your arm\'s done for today, whatever you say. Come back tomorrow.\"", { "met": true, "row": "", "card": false, "at": 1076 }, false, "full", { "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 488 }, true]]
FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["charm", { "met": true, "row": "", "card": false, "at": 974 }, "\"First, stop looking at what you want. They can see you looking. Now, what is this worth? No. What is it worth to me?\""]]; ["smithing: orin_forge 11:12 (-20, 11)", "trade: maelis_coin 16:07 (12, -17)", "charm: marta_quillfeather 16:14 (-20, -23)", "medicine: edyth_barrow 16:24 (-23, 15)", "stewardship: rowan_ash 17:36 (-9, -29)", "scouting: lyra_fenwick 17:49 (38, 14)", "tactics: torwald_reed 18:05 (-22, -24)", "unarmed: garren_pike 18:13 (5, 4)", "leadership: ser_aldric 18:17 (-8, -7)", "roguery: dain_copper 18:22 (-27, -24)", "athletics: tessa_road 18:24 (-23, -26)", "riding: maud_harrow 18:40 (13, 43)"]; heir 0 -> 1]
FAIL TL9 the rolls on the shelf of the Hartley house are read where they stand, once  [[true, "[@interact] Look at the books", "Rowan Ash\'s ledgers, brought home from the granary. In the margin of one he has worked out how long until he may retire. He is nineteen.", "[@interact] Read \"Rolls of a Well-Run Estate\"", {  }, true, 15, "[@interact] Look at the books"]]
SK teachers live: 8/11 checks passed
```

**test_sk_teachers_live_shelfprobe** (rc=1, 158 s)
```
SK teachers live: 1/1 checks passed
(tail)
GT8 frame 3: prompt [@interact] Read "Rolls of a Well-Run Estate" | card true | said Rowan Ash's ledgers, brought home from t | spec { "title": "Rolls of a Well-Run Estate", "subtitle": "A book worth reading", "body": "\"Item, one roof, mended. Item, the same roof.\" Forty years of a house that did 
GT8 frame 4: prompt [@interact] Read "Rolls of a Well-Run Estate" | card true | said Rowan Ash's ledgers, brought home from t | spec { "title": "Rolls of a Well-Run Estate", "subtitle": "A book worth reading", "body": "\"Item, one roof, mended. Item, the same roof.\" Forty years of a house that did 
GT8 frame 8: prompt [@interact] Read "Rolls of a Well-Run Estate" | card true | said Rowan Ash's ledgers, brought home from t | spec { "title": "Rolls of a Well-Run Estate", "subtitle": "A book worth reading", "body": "\"Item, one roof, mended. Item, the same roof.\" Forty years of a house that did 
GT8 frame 15: prompt [@interact] Read "Rolls of a Well-Run Estate" | card true | said Rowan Ash's ledgers, brought home from t | spec { "title": "Rolls of a Well-Run Estate", "subtitle": "A book worth reading", "body": "\"Item, one roof, mended. Item, the same roof.\" Forty years of a house that did
GT8 frame 25: prompt [@interact] Read "Rolls of a Well-Run Estate" | card true | said Rowan Ash's ledgers, brought home from t | spec { "title": "Rolls of a Well-Run Estate", "subtitle": "A book worth reading", "body": "\"Item, one roof, mended. Item, the same roof.\" Forty years of a house that did
GT8 frame 39: prompt [@interact] Read "Rolls of a Well-Run Estate" | card true | said Rowan Ash's ledgers, brought home from t | spec { "title": "Rolls of a Well-Run Estate", "subtitle": "A book worth reading", "body": "\"Item, one roof, mended. Item, the same roof.\" Forty years of a house that did
PASS TL9 the rolls on the shelf of the Hartley house are read where they stand, once  [[true, "[@interact] Look at the books", "Rowan Ash\'s ledgers, brought home from the granary. In the margin of one he has worked out how long until he may retire. He is nineteen.", "[@interact] Read \"Rolls of a W
SK teachers live: 1/1 checks passed
```

**Taken by GT8, 13:16 UTC: test_sk_teachers_live.** What is not named here is free.

**test_sk_teachers_live on b2011ff8: 8 of 11; TL9 is red, and steadily so on SK's join** (the same words as on c3bf45a3 at the other runner); on PEOPLE's own a5ad306e and 451cd799 it is green. Empty is only the third step: with Lore 2 he presses E at "Read Rolls of a Well-Run Estate" and four frames later no card with the row "read" is there. With Lore 3 right after it he reads them. A probe of the shelf alone, frame by frame, is queued here. TL2 and TL6 are the known fault of the test (one press of `menu:more`; RES_0101_100624_people-p5-d_gt8).

**TL9: the cause, proved; it is the test's haste, not the game.** On SK's join E does what the words on the screen said when he pressed (`press_interact`), and those words are asked anew about ten times a second. The test presses E four frames after "Look at the books": the screen still says "Look at the books" though the shelf already offers "Read Rolls ...", so the press does nothing, and no card comes however long one waits (looked at for 40 frames). Nine frames after the first press the new words stood there, and then the same press opened the card at once: **with that wait alone TL9 is PASS on b2011ff8.**

Cure: before each press in `_shelf` wait until `v.hud.prompt_text()` contains what the step wants ("Rolls of a Well-Run Estate"), not four frames. `v.interact_prompt()` tells what the world offers, not what the screen says. Other tests that press twice within a few frames can fail on this join in the same way. My two other red rows of this suite: see above, `menu:more`.

