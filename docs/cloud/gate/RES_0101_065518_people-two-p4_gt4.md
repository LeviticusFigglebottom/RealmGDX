# Result 0101_065518_people-two-p4_gt4 (FINAL)
- branch: claude/prod-people-p4-join; run on ba75789d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**test_sk_teachers_live on ba75789d (9 of 11): the lessons are back. TL1, TL3 to TL5 and TL7 to TL10 are green,** and the smith, the trader, the steward and the scout have their row as the second line of the questions. **TL2 is red, and it is older than the menu:** the smith refuses a second lesson that day in his words and teaches again next morning, all as wanted; what fails is "another still teaches", for **Marta, met at 18:00, has no lesson's row** (`"row": ""`; in the long list `charm: marta_quillfeather ''` too). GT3 has the very same red with the very same empty row on Z's tip without the menu. By the code I take it that she is still in her first talk of Wilkin then, whose page has only its own rows, and the suite puts off only `later` and `refuse` (test_sk_teachers_live.gd:130). So not a reason to hold the head; the suite should greet her first (LJ.meet_marta), or ask another teacher in that row.
TL6 is red by the same Marta and by nobody else (`charm`, met at 16:20, no row). test_every_script_loads is green on ba75789d.
What had not ended here by 07:19 UTC is stopped by the lead's word (a3292b54da is the one sha now): see 0101_071718_people-five-p4.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 243 | 3.5 | 0 | - | ba75789d |
| test_sk_teachers_live | - | RED (exit 1) | 609 | 5.4 | 0 | - | ba75789d |

test_sk_teachers_live, the failing lines:
```
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 1070 }, true, "\"Your arm\'s done for today, whatever you say. Come back tomorrow.\"", { "met": true, "row": "", "card": false, "at": 1080 }, false, "full", { "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 489 }, true]]
FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["charm", { "met": true, "row": "", "card": false, "at": 980 }, "\"First, stop looking at what you want. They can see you looking. Now, what is this worth? No. What is it worth to me?\""]]; ["smithing: orin_forge 11:14 (-19, 14)", "trade: maelis_coin 16:12 (12, -17)", "charm: marta_quillfeather 16:20 (-20, -23)", "medicine: edyth_barrow 16:32 (-23, 15)", "stewardship: rowan_ash 17:42 (-9, -29)", "scouting: lyra_fenwick 17:55 (38, 14)", "tactics: torwald_reed 1
```
