# Result 0101_100624_people-p5-d_gt8 (FINAL, 11:17 UTC, by GT8)
- branch: claude/prod-people-p5@451cd799; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 137 | 0 | 0 |
| test_orientation_live | PASS | 0 | 260 | 0 | 0 |
| test_place_word | PASS | 0 | 41 | 0 | 0 |
| test_sk_teachers_live | **FAIL** | 1 | 429 | 0 | 1 |
| test_sk_teachers_live_mended | PASS | 0 | 452 | 0 | 1 |
| test_talk_scenes | PASS | 0 | 192 | 0 | 0 |
| test_talk_stays | **FAIL** | 1 | 335 | 0 | 1 |
| test_talk_stays_probe | PASS | 0 | 312 | 0 | 1 |
| test_valley_matters_3 | **FAIL** | 1 | 283 | 0 | 1 |

**test_every_script_loads** (rc=0, 137 s)
```
```

**test_orientation_live** (rc=0, 260 s)
```
```

**test_place_word** (rc=0, 41 s)
```
test_place_word: 5/5 passed
```

**test_sk_teachers_live** (rc=1, 429 s)
```
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 1068 }, true, "\"Your arm\'s done for today, whatever you say. Come back tomorrow.\"", { "met": true, "row": "", "card": false, "at": 1077 }, false, "full", { "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 489 }, true]]
FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["charm", { "met": true, "row": "", "card": false, "at": 975 }, "\"First, stop looking at what you want. They can see you looking. Now, what is this worth? No. What is it worth to me?\""]]; ["smithing: orin_forge 11:13 (-19, 14)", "trade: maelis_coin 16:08 (12, -17)", "charm: marta_quillfeather 16:15 (-20, -22)", "medicine: edyth_barrow 16:26 (-22, 15)", "stewardship: rowan_ash 17:38 (-12, -24)", "scouting: lyra_fenwick 17:51 (38, 14)", "tactics: torwald_reed 18:06 (-23, -22)", "unarmed: garren_pike 18:14 (4, 4)", "leadership: ser_aldric 18:18 (-9, -8)", "roguery: dain_copper 18:23 (-25, -24)", "athletics: tessa_road 18:23 (-23, -26)", "riding: maud_harrow 18:40 (13, 43)"]; heir 0 -> ]
SK teachers live: 9/11 checks passed
```

**test_sk_teachers_live_mended** (rc=0, 452 s)
```
SK teachers live: 11/11 checks passed
```

**test_talk_scenes** (rc=0, 192 s)
```
```

**test_talk_stays** (rc=1, 335 s)
```
  [FAIL] ST5 :: in the hall Marta stays through 7 rows and an hour, and the lens keeps its place -- [true, true, true, 0.0, [["scene:keep:wilkin_asked", "speaker: 0.00 s, slowest frame 0 ms, turned 0 at least 360 degrees, somebody before it false; held \'marta_quillfeather\' by { \"talk\": { 0: true } }, seated false, innkeeper_tending, pose \'\', yaw 1.87, wanted 0.00, stand-in false", inf]], ["scene:keep:wilkin_asked", "scene:row:who", "scene:row:look", "scene:row:bed", "flagon:room_no", "scene:row:go_late", "flagon:room"]]
TALK STAYS: FAIL (8 checks, 1 failed)
SUMMARY 0/0
```

**test_talk_stays_probe** (rc=0, 312 s)
```
SUMMARY 0/0
```

**test_valley_matters_3** (rc=1, 283 s)
```
FAIL VM21 each names the other two, in words of their own -- [{ "orin_forge": "Shoes, hinges, plough irons. A sword now and then, but it\'s the hinges that feed me. Two tunes, that\'s all I have. One\'s for uphill. I want the guild seat on the council. Marta would sell it and Lyra would sleep in it. I\'d mend something. The book is read in 6 days.", "marta_quillfeather": "Don\'t know you. What do you want? Blast it, people always want to know how it is here. Nothing out there that a good dog can\'t smell, stranger. *Counts on their fingers*", "lyra_fenwick": "The watch. Long hours, wet boots, and hot soup if somebody remembers. I\'m just ordinary. Painf
VALLEY MATTERS 3: 11/12 passed
(tail)
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS VM27 the host is spoken of once, by two who stand to lose by the other's way; she remembers -- ["host_near", "[@interact] Put in a word with Tessa and Torwald", ["Tessa: My carts are out there, Captain.", "Torwald: So are a great many spears.", "Tessa: Shut the road and I lose the load.", "Torw
PASS VM37 the town comes to him once a day, by two at odds or by a runner (planted: without the rule it would come again) -- [false, true, false, { "phase": "", "hearing": false, "spot": [(-10.0, -26.0), (-8.8, -26.0)], "event": true, "runner": "", "called": false, "why": "nobody listened, 11 m" }]
PASS VM28 one runner at a time: the realm's goes first; one of the town's who is on his way already finishes, and the realm's waits -- [false, true, true]
VALLEY MATTERS 3: 11/12 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 10:09 UTC: test_sk_teachers_live, test_talk_scenes, test_talk_stays, test_orientation_live, test_place_word, test_valley_matters_3, test_every_script_loads, test_n_family_e2e, test_n_household_e2e.** What is not named here is free.

**test_n_household_e2e does not exist on 451cd799,** so it is not run.

**test_sk_teachers_live 9/11 (TL2, TL6): the test's fault, not the game's.** Same two rows as on a5ad306e: only Marta's `teach:charm` is missed, because it stands behind `menu:more` and the test presses only `menu:questions` and `menu:group:lessons`. Probes and the reason: RES_0101_075222_people-p5-a_gt8. A mended copy of the test, which also turns the page, is queued here on 451cd799; its result follows.

**test_sk_teachers_live, mended copy, on 451cd799: green (rc 0, 452 s).** The cure for the test is in its loop of pages: press `TalkMenu.QUESTIONS`, `TalkMenu.GROUP + "lessons"`, `"menu:more"`, `TalkMenu.GROUP + "lessons"`, and stop as soon as a button with `ValleyTeachers.ASK + skill` is there. No change to the game is needed.

**test_talk_stays 7 of 8: ST5's first row is red, and by the record the lens did not move.** Marta stays (0.0 m, seven rows and the hour). The one "move" is from "no picture yet" to the first picture (distance inf, its own word "speaker", 0.00 s). So one second after the talk opened the portrait had not been composed, and it came within the first answer. Green on a5ad306e here and on 5c9bd12e at GT10. Whether this is a slow frame on a full box or a late portrait I measure next, with a probe; result follows.

**test_every_script_loads: the red above is void, it is GT8's own.** The two scripts that do not load are copies of tests which I had left in my worktree from an older sha (`test_one_truth_mended.gd`, `test_orientation_line_mended.gd`). They are not in 451cd799. All other scripts of the 4050 loaded. Taken out; the suite runs again and the new line replaces this one.

**test_talk_stays again on 451cd799, with one printed line more: all green (rc 0, 312 s).** Here the first picture was there 1 s after the talk opened (37 frames, 956 ms), Marta and lens stood still through the seven rows and the hour. So ST5's red is one run in two on this sha, and what it caught was the first picture coming late, not a lens that moved. Why it came late in the first run I do not know; the box was full. If the row should not depend on that, let the test wait until `vt.shot` has "at" before it takes its first measure.

**test_n_family_e2e is not run here any more:** the run on 451cd799 was killed for want of memory (no verdict), and PEOPLE has since asked for it on newer shas (9a647eef, c52c96c1), where other runners have it. test_every_script_loads, run again without my leftover files: green, 4049 scripts.

**test_valley_matters_3 on 451cd799: 11 of 12, VM21 red; I had closed this page without a word on it (11:17), which was wrong.** VM21 asks Orin, Marta and Lyra about themselves, and each should name the other two who want the guild seat. Orin does. Marta answers with her two habits and a line of the world ("Nothing out there that a good dog can't smell, stranger.") and not with her wish; what Lyra says of hers is cut off in the test's line. A probe on the newer f03ba09a prints all three whole, each asked twice; the result goes on the page of 0101_103911_people-p5-g.

