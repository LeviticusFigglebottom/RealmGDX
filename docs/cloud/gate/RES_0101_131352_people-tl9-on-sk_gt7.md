# RES 0101_131352_people-tl9-on-sk_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 13:29 UTC. claude/cloud-pr-bed c3bf45a37. **Taken by GT7, 13:15 UTC: test_sk_teachers_live.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**TL9 is red here too, in the same words as on people-p5-ready 1a87d2ffe:** the card with the row "read" is empty when his Lore is 2, and all after it is right. So it did not come in with people-p5-last; it stands on c3bf45a37 already.
**TL2 and TL6 are red here and green on 1a87d2ffe** (one run each).

## Red
- `test_sk_teachers_live` rc 1, 403 s, 0 SCRIPT ERROR, peak 5732 MB, 1 beside at start
    - FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 1069 }, true, "\"Your arm\'s done for today, whatever you say. Come back tomorrow.\"", { "met": true, "row": "", "card": false, "at": 1078 }, false, "full", { "met": true, "row": "2. Would you show me how you work the iron?", "card
    - FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["charm", { "met": true, "row": "", "card": false, "at": 970 }, "\"First, stop looking at what you want. They can see you looking. Now, what is this worth? No. What is it worth to me?\""]]; ["smithing: orin_forge 11:11 (-18, 14)", "trade: maelis_coin 16:04 (9, -17)", "charm: marta_qu
    - FAIL TL9 the rolls on the shelf of the Hartley house are read where they stand, once  [[true, "[@interact] Look at the books", "Rowan Ash\'s ledgers, brought home from the granary. In the margin of one he has worked out how long until he may retire. He is nineteen.", "[@interact] Read \"Rolls of a Well-Run Estate\"", {  }, true, 15, "[@interact] Look at the books"]]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
