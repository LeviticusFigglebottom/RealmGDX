# Result 0101_075222_people-p5-a_gt8 (FINAL, 08:28 UTC, by GT8)
- branch: claude/prod-people-p5@a5ad306e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| probe_marta_lesson | PASS | 0 | 166 | 0 | 1 |
| probe_marta_more | PASS | 0 | 180 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 160 | 0 | 0 |
| test_hamlet_book | PASS | 0 | 253 | 0 | 0 |
| test_sk_teachers_live | **FAIL** | 1 | 445 | 0 | 1 |
| test_talk_menu | PASS | 0 | 501 | 0 | 1 |
| test_talk_scenes | PASS | 0 | 236 | 0 | 0 |
| test_talk_stakes | PASS | 0 | 145 | 0 | 0 |
| test_talk_stays | PASS | 0 | 388 | 0 | 1 |

**probe_marta_lesson** (rc=0, 166 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 64 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (500, 440): timber, street round timber_yard, 31 buildings, fenfolk, pine_upland
region settlement hamlet_3 "Beliawyn" at (-340, 540): grain, green round green, 30 buildings, fenfolk, temperate_meadow
INFO away with the levy: { "tessa_road": "levy", "dain_copper": "levy", "orin_forge": "levy" }
PASS TL0 nothing speaks of teachers before he asks
PASS TL1 the smith is met on foot, asked by a row in his talk, and teaches for coin and two hours  [[{ "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 943 }, { "id": "learn", "text": "Take the lesson", "enabled": true, "hint": "45 coppers, 2 hours." }, "[{ \"k\": \"How you stand\", \"v\": \"A stranger still\" }, { \"k\": \"Can take you to\", \"v\": \"85, your own limit for now; you are at 10\" }, { \"k\": \"After this lesson\", \"v\": \"about 22\" }, { \"k\": \"Your purse\", \"v\": \"500 coppers\" }]", 455, 22, 119, "Mastersmith Orin Hartley makes you draw out the same nail nine times. The ninth is a nail."]]
PROBE marta_quillfeather day 36196 min 1076 opens with ["scene:row:pay=\'1. Here it is, all of it.\'", "scene:row:later=\'2. You\'ll have it when I have it.\'", "scene:row:refuse=\'3. I owe you nothing.\'", "scene:row:how=\'4. How did it come to that much?\'", "farewell=\'5. Goodbye.\'"] | 'I had my mind on the boy when you came in, and took you for a stranger. I know you now.
You drank here last winter, and it's on the slate: a'
PROBE   after 'menu:questions': ["scene:row:pay=\'1. Here it is, all of it.\'", "scene:row:later=\'2. You\'ll have it when I have it.\'", "scene:row:refuse=\'3. I owe you nothing.\'", "scene:row:how=\'4. How did it come to that much?\'", "farewell=\'5. Goodbye.\'"]
PROBE   after 'menu:group:lessons': ["scene:row:pay=\'1. Here it is, all of it.\'", "scene:row:later=\'2. You\'ll have it when I have it.\'", "scene:row:refuse=\'3. I owe you nothing.\'", "scene:row:how=\'4. How did it come to that much?\'", "farewell=\'5. Goodbye.\'"]
PROBE   puts off by 'scene:row:later'
PROBE   then: open true ["scene:keep:past=\'1. About my slate.\'", "scene:keep:wilkin_asked=\'2. You keep looking at the door.\'", "farewell=\'3. Goodbye.\'"] | 'It's waited since the snow. It can wait a bit longer. Only don't make me ask in front of people.'
PROBE marta_quillfeather day 36196 min 1077 opens with ["scene:keep:wilkin_asked=\'1. You keep looking at the door.\'", "scene:keep:past=\'2. About my slate.\'", "flagon:room=\'3. Have you a room for the night?\'", "menu:questions=\'4. I have some questions.\'", "farewell=\'5. Goodbye.\'"] | 'You have an honest face. Can you ask a man for money without starting a fight?'
PROBE   after 'menu:questions': ["errand:ask=\'1. I can. Who owes you?\'", "menu:group:goods=\'2. Do you sell anything to read? Or a map?\'", "topic:town=\'3. What\'s the news?\'", "stories:ask=\'4. Is there any work to be had?\'", "menu:more=\'5. I\'d like to ask something else.\'", "menu:back=\'6. Never mind.\'"]
PROBE   after 'menu:group:lessons': ["errand:ask=\'1. I can. Who owes you?\'", "menu:group:goods=\'2. Do you sell anything to read? Or a map?\'", "topic:town=\'3. What\'s the news?\'", "stories:ask=\'4. Is there any work to be had?\'", "menu:more=\'5. I\'d like to ask something else.\'", "menu:back=\'6. Never mind.\'"]
INFO her lesson: {  }, '"Your arm's done for today, whatever you say. Come back tomorrow."', 455 coppers
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 1068 }, true, "\"Your arm\'s done for today, whatever you say. Come back tomorrow.\"", { "met": true, "row": "", "card": false, "at": 1077 }, false, "full", { "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 488 }, true]]
PROBE end
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**probe_marta_more** (rc=0, 180 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 64 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (500, 440): timber, street round timber_yard, 31 buildings, fenfolk, pine_upland
region settlement hamlet_3 "Beliawyn" at (-340, 540): grain, green round green, 30 buildings, fenfolk, temperate_meadow
INFO away with the levy: { "tessa_road": "levy", "dain_copper": "levy", "orin_forge": "levy" }
PASS TL0 nothing speaks of teachers before he asks
FAIL TL1 the smith is met on foot, asked by a row in his talk, and teaches for coin and two hours  [[{ "met": true, "row": "", "card": false, "at": 943 }, {  }, "[]", 500, 10, 0, ""]]
PROBE marta_quillfeather day 36196 min 948 opens with ["scene:row:pay=\'1. Here it is, all of it.\'", "scene:row:later=\'2. You\'ll have it when I have it.\'", "scene:row:refuse=\'3. I owe you nothing.\'", "scene:row:how=\'4. How did it come to that much?\'", "farewell=\'5. Goodbye.\'"] | 'I had my mind on the boy when you came in, and took you for a stranger. I know you now.
You drank here last winter, and it's on the slate: a'
PROBE   after 'menu:questions': ["scene:row:pay=\'1. Here it is, all of it.\'", "scene:row:later=\'2. You\'ll have it when I have it.\'", "scene:row:refuse=\'3. I owe you nothing.\'", "scene:row:how=\'4. How did it come to that much?\'", "farewell=\'5. Goodbye.\'"]
PROBE   after 'menu:more': ["scene:row:pay=\'1. Here it is, all of it.\'", "scene:row:later=\'2. You\'ll have it when I have it.\'", "scene:row:refuse=\'3. I owe you nothing.\'", "scene:row:how=\'4. How did it come to that much?\'", "farewell=\'5. Goodbye.\'"]
PROBE   after 'menu:group:lessons': ["scene:row:pay=\'1. Here it is, all of it.\'", "scene:row:later=\'2. You\'ll have it when I have it.\'", "scene:row:refuse=\'3. I owe you nothing.\'", "scene:row:how=\'4. How did it come to that much?\'", "farewell=\'5. Goodbye.\'"]
PROBE   puts off by 'scene:row:later'
PROBE   then: open true ["scene:keep:past=\'1. About my slate.\'", "scene:keep:wilkin_asked=\'2. You keep looking at the door.\'", "farewell=\'3. Goodbye.\'"] | 'It's waited since the snow. It can wait a bit longer. Only don't make me ask in front of people.'
PROBE marta_quillfeather day 36196 min 949 opens with ["scene:keep:wilkin_asked=\'1. You keep looking at the door.\'", "scene:keep:past=\'2. About my slate.\'", "flagon:room=\'3. Have you a room for the night?\'", "menu:questions=\'4. I have some questions.\'", "farewell=\'5. Goodbye.\'"] | 'You have an honest face. Can you ask a man for money without starting a fight?'
PROBE   after 'menu:questions': ["errand:ask=\'1. I can. Who owes you?\'", "menu:group:goods=\'2. Do you sell anything to read? Or a map?\'", "topic:town=\'3. What\'s the news?\'", "stories:ask=\'4. Is there any work to be had?\'", "menu:more=\'5. I\'d like to ask something else.\'", "menu:back=\'6. Never mind.\'"]
PROBE   after 'menu:more': ["teach:charm=\'1. You put everybody at ease. How is it done?\'", "people:72057594037927938=\'2. What do you make of Orin Hartley?\'", "topic:self=\'3. Tell me about yourself.\'", "raised:ask=\'4. What trade did you grow up in?\'", "menu:more=\'5. I\'d like to ask something else.\'", "menu:back=\'6. Never mind.\'"]
PROBE   after 'menu:group:lessons': ["teach:charm=\'1. You put everybody at ease. How is it done?\'", "people:72057594037927938=\'2. What do you make of Orin Hartley?\'", "topic:self=\'3. Tell me about yourself.\'", "raised:ask=\'4. What trade did you grow up in?\'", "menu:more=\'5. I\'d like to ask something else.\'", "menu:back=\'6. Never mind.\'"]
INFO her lesson: { "id": "learn", "text": "Take the lesson", "enabled": true, "hint": "35 coppers, an hour and a half." }, '"Ask them something and then hold your tongue. It's the second half people can't manage."', 500 coppers
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "", "card": false, "at": 944 }, true, "", { "met": true, "row": "1. You put everybody at ease. How is it done?", "card": true, "at": 949 }, true, "full", { "met": true, "row": "", "card": false, "at": 488 }, false]]
PROBE end
```

**test_every_script_loads** (rc=0, 160 s)
```
```

**test_hamlet_book** (rc=0, 253 s)
```
SUMMARY 12/12
```

**test_sk_teachers_live** (rc=1, 445 s)
```
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 1068 }, true, "\"Your arm\'s done for today, whatever you say. Come back tomorrow.\"", { "met": true, "row": "", "card": false, "at": 1076 }, false, "full", { "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 488 }, true]]
FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["charm", { "met": true, "row": "", "card": false, "at": 974 }, "\"First, stop looking at what you want. They can see you looking. Now, what is this worth? No. What is it worth to me?\""]]; ["smithing: orin_forge 11:12 (-18, 14)", "trade: maelis_coin 16:07 (12, -17)", "charm: marta_quillfeather 16:14 (-20, -22)", "medicine: edyth_barrow 16:24 (-23, 15)", "stewardship: rowan_ash 17:36 (-9, -29)", "scouting: lyra_fenwick 17:49 (38, 14)", "tactics: torwald_reed 18:05 (-22, -24)", "unarmed: garren_pike 18:13 (5, 4)", "leadership: ser_aldric 18:17 (-8, -7)", "roguery: dain_copper 18:23 (-27, -24)", "athletics: tessa_road 18:24 (-24, -25)", "riding: maud_harrow 18:40 (13, 43)"]; heir 0 -> 1]
SK teachers live: 9/11 checks passed
```

**test_talk_menu** (rc=0, 501 s)
```
SUMMARY 0/0
```

**test_talk_scenes** (rc=0, 236 s)
```
```

**test_talk_stakes** (rc=0, 145 s)
```
```

**test_talk_stays** (rc=0, 388 s)
```
SUMMARY 0/0
```

**In short: the one red, test_sk_teachers_live TL2 and TL6, is the test's. A player reaches Marta's lesson; it does not hold the build.**

**GT8 has all seven.**

**test_sk_teachers_live on a5ad306e: 9 of 11, the same two rows as on a3292b54** (TL2 and TL6, Marta's charm alone: met, her talk open, no row for the lesson). **What her talk offers, press by press** (probe_marta_lesson, a copy of the suite that prints the rows; whole above):
1. She opens with the slate: pay, later, refuse, how, goodbye. "Later" is taken, and the scene ends as it should: "It's waited since the snow ...", with `scene:keep:past`, `scene:keep:wilkin_asked` and goodbye.
2. Asked again a minute later she gives the usual page: the two kept matters, the room, `menu:questions`, goodbye. So both rules work.
3. Behind `menu:questions` stand four rows, `errand:ask`, `menu:group:goods`, `topic:town`, `stories:ask`, and then **`menu:more` "I'd like to ask something else."** No `menu:group:lessons` on this page.
The test presses `menu:questions` and then the group of the lessons, never `menu:more`; she has more to say than the others, so hers slip to the next page. 

**Proved by the second probe (probe_marta_more, one press more): behind `menu:more` the first row is `teach:charm`, "You put everybody at ease. How is it done?"** The cure for the test, in `_ask`: between `menu:questions` and the group of the lessons press `menu:more` as long as the page has neither `teach:<skill>` nor `menu:group:lessons`. With her it stands as a row of its own, without the group.

talk_menu, talk_scenes, talk_stakes, talk_stays, hamlet_book and every_script_loads are green on a5ad306e.

