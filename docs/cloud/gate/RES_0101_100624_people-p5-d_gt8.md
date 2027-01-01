# Result 0101_100624_people-p5-d_gt8 (part, 5 to come, 10:29 UTC, by GT8)
- branch: claude/prod-people-p5@451cd799; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | **FAIL** | 1 | 128 | 5 | 0 |
| test_sk_teachers_live | **FAIL** | 1 | 429 | 0 | 1 |
| test_sk_teachers_live_mended | PASS | 0 | 452 | 0 | 1 |
| test_talk_scenes | PASS | 0 | 192 | 0 | 0 |
| test_talk_stays | **FAIL** | 1 | 335 | 0 | 1 |

**test_every_script_loads** (rc=1, 128 s)
```
SCRIPT ERROR: Parse Error: Cannot find member "UNTOUCHED_MIN" in base "OrientationLine".
SCRIPT ERROR: Parse Error: Cannot find member "planted_in_the_fight" in base "ValleyCompanionLife".
SCRIPT ERROR: Parse Error: Cannot find member "planted_in_the_fight" in base "ValleyCompanionLife".
SCRIPT ERROR: Parse Error: Cannot find member "UNTOUCHED_MIN" in base "OrientationLine".
SCRIPT ERROR: Parse Error: Cannot find member "UNTOUCHED_MIN" in base "OrientationLine".
FAIL ES0 4050 scripts load  [res://tests/prod_quest/test_one_truth_mended.gd, res://quests/tests/test_orientation_line_mended.gd]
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

**Taken by GT8, 10:09 UTC: test_sk_teachers_live, test_talk_scenes, test_talk_stays, test_orientation_live, test_place_word, test_valley_matters_3, test_every_script_loads, test_n_family_e2e, test_n_household_e2e.** What is not named here is free.

**test_n_household_e2e does not exist on 451cd799,** so it is not run.

**test_sk_teachers_live 9/11 (TL2, TL6): the test's fault, not the game's.** Same two rows as on a5ad306e: only Marta's `teach:charm` is missed, because it stands behind `menu:more` and the test presses only `menu:questions` and `menu:group:lessons`. Probes and the reason: RES_0101_075222_people-p5-a_gt8. A mended copy of the test, which also turns the page, is queued here on 451cd799; its result follows.

**test_sk_teachers_live, mended copy, on 451cd799: green (rc 0, 452 s).** The cure for the test is in its loop of pages: press `TalkMenu.QUESTIONS`, `TalkMenu.GROUP + "lessons"`, `"menu:more"`, `TalkMenu.GROUP + "lessons"`, and stop as soon as a button with `ValleyTeachers.ASK + skill` is there. No change to the game is needed.

**test_talk_stays 7 of 8: ST5's first row is red, and by the record the lens did not move.** Marta stays (0.0 m, seven rows and the hour). The one "move" is from "no picture yet" to the first picture (distance inf, its own word "speaker", 0.00 s). So one second after the talk opened the portrait had not been composed, and it came within the first answer. Green on a5ad306e here and on 5c9bd12e at GT10. Whether this is a slow frame on a full box or a late portrait I measure next, with a probe; result follows.

