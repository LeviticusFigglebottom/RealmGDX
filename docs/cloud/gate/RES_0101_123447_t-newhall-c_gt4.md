# Result 0101_123447_t-newhall-c_gt4 (FINAL)
- branch: claude/cloud-t-newhall; run on 26435220, ab2dc55a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 10 pass, 1 not green; SCRIPT ERROR 0

**Green on ab2dc55a: first_evening_keys 14/14, twice, first_ten_minutes_hall 6/6, z_one_on_the_way 9/9, n_hall_keys.**
**first_ten_minutes: one row, TM01, and it is the suite's:** it wants 18:00 after "until dusk", the clock says 20:00. Dusk is the sun's now (`ValleyRest.dusk_minute()`), and the journey stands in the seventh month. Ask for `ValleyRest.dusk_minute()` instead of 1080.
GT4 has besides: test_first_evening_keys twice, and the three of cloud-t-close 26435220 (test_close_settles_loads, test_region_close, test_flagon_door).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_first_ten_minutes_hall | - | PASS | 252 | 5.6 | 0 | - | ab2dc55a |
| test_z_one_on_the_way | - | PASS | 216 | 5.0 | 0 | - | ab2dc55a |
| test_n_hall_keys | - | PASS | 221 | 6.3 | 0 | - | ab2dc55a |
| test_first_ten_minutes | - | RED (exit 1) | 455 | 6.0 | 0 | - | ab2dc55a |
| test_first_evening_keys | - | PASS | 304 | 5.6 | 0 | - | ab2dc55a |
| test_no_template_words | - | PASS | 143 | 6.0 | 0 | - | ab2dc55a |
| test_inn_purse | - | PASS | 210 | 6.5 | 0 | - | ab2dc55a |
| test_first_evening_keys (second) | - | PASS | 303 | 5.4 | 0 | - | ab2dc55a |
| test_close_settles_loads (26435220) | - | PASS | 58 | 3.7 | 0 | - | 26435220 |
| test_region_close (26435220) | - | PASS | 691 | 6.3 | 0 | - | 26435220 |
| test_flagon_door (26435220) | - | PASS | 158 | 6.1 | 0 | - | 26435220 |

test_first_ten_minutes_hall, the lines asked for:
```
INFO the goal outside: Find a bed for the night at the Sunken Flagon. | cards [] | prompt  | step flagon
INFO the street: from (3.55, 3.259167, 7.87) by [(-23.0, -16.8125)]
INFO marta called: 'Wilkin?'
INFO she says 'Wilkin? ... No. I'm sorry, I took you for somebody else. Come in and sit down. I'm Marta, this is my house.' | ["Who is Wilkin?", "I need a bed.", "Goodbye."]
INFO she says 'My sister's boy. He's sixteen. I sent him to Ithenholt with the wagon, for lamp oil and salt, and he should have been back the day before yesterday. There are men up on the crag, by the south road. They've stopped two wagons since spring. Those drivers walked home. Wilkin hasn't.' | ["Has nobody gone to look?", "I need a bed.", "I\'ll go and look for him.", "I\'m sorry. It isn\'t my business.", "Goodbye."]
INFO last 'You would? There's light left. Ask Ser Aldric first, he's seen their camp. His yard is on the far side of the green. And there's a bed here tonight, whatever you find.
INFO at the bar at 15:26: '', the card ["wait_hour", "wait_beds", "wait_dusk", "house", "leave"]
INFO page dice: 'card:Bone dice at the Flagon', 15 texts
INFO page songs: 'card:The performer's barrel', 10 texts
INFO engine errors: 0 []
```

test_z_one_on_the_way, the lines asked for:
```
PASS OW2 and the same one after a load -- [["companion comp_alden"], { "companions#comp_alden": 1, "companions": 1 }, { "ok": true, "path": "xdg/0101_123447_t-newhall-c_gt4__test_z_one_on_the_way/godot/app_userdata/Realm/life_tmp_z_one_way/z_one_way_saves/world-000000000000000b/quick.rlmsav", "format_version": 3, "theme_id": "fantasy", "chunks": ["KNOB", "PERS", "HOUS", "SETL", "BLDG", "PROV", "FCTN", "PRTY", "SITE", "EVNT", "INFO", "RELN", "SITU", "ANML", "PSLT", "SCHD", "JRNL", "KEYF", "VOXD", "BUBL", "LDGR", "PLYR", "QDIR", "DUNG", "GATH", "LAIR", "NOTB", "CRIM", "PROG", "TRVL", "ECON", "RSCH"], "chronicle_state_hash": "0x9dd1d999802985f5", "tick": 2875140, "date": "y  5 m07", "envelope": { "format_version": 3, "cont
```

test_n_hall_keys, the lines asked for:
```
INFO to the door: keys; the prompt: [@interact] Enter the Sunken Flagon
INFO set down at turn 0
INFO to the post: set down (1.6 m short); it offers { &"kind": "inn_activity", &"station_id": "inn_bounty_post", &"name": "Bounty Post", &"prompt_label": "Read Flagon Bounty & Rumour Post", &"verb": "Read the bou
INFO he reads: "An answer has come from the capital" (3 days until it is settled, with you or without). It is nailed over the plate of the column, for all to read. Those who can read have gone quiet. Ask Bette Furrow, on the green. / "The Ledger" (3 days left). Leofric owes Delia 28 coppers, and Delia will have it, or the loom. Somebody with a cool head is asked for. Ask for Leofric, at the jetty, by day. / "Stone for the walls" (8 days left). There is stone enough for now. The walls always want more. Bring 3 loads of stone here to the board. The town pays 51 coppers.
INFO he takes it: You take down "An answer has come from the capital", fold it and put it away. It is in your journal.
```

test_first_ten_minutes, the failing lines:
```
  [FAIL] [TM01] the wait until dusk brings the valley to 18:00 -- 20:00
SLICE_WS2_FIRST_TEN_MINUTES_SUMMARY: passed=9 failed=1 total=10
```

test_first_ten_minutes, the lines asked for:
```
  [FAIL] [TM01] the wait until dusk brings the valley to 18:00 -- 20:00
  FAILURE: [TM01] the wait until dusk brings the valley to 18:00 -- 20:00
```

test_first_evening_keys, the lines asked for:
```
INFO the goal outside: Find a bed for the night at the Sunken Flagon. | cards [] | prompt  | step flagon
INFO the street: from (3.55, 3.259167, 7.87) by [(-23.0, -16.8125)]
INFO marta called: 'Wilkin?'
INFO she says 'Wilkin? ... No. I'm sorry, I took you for somebody else. Come in and sit down. I'm Marta, this is my house.' | ["Who is Wilkin?", "I need a bed.", "Goodbye."]
INFO she says 'My sister's boy. He's sixteen. I sent him to Ithenholt with the wagon, for lamp oil and salt, and he should have been back the day before yesterday. There are men up on the crag, by the south road. They've stopped two wagons since spring. Those drivers walked home. Wilkin hasn't.' | ["Has nobody gone to look?", "I need a bed.", "I\'ll go and look for him.", "I\'m sorry. It isn\'t my business.", "Goodbye."]
INFO she says 'Ser Aldric went. They shot at him before he reached the bend. They know him, and they know his horse. They don't know you.' | ["I need a bed.", "I\'ll go and look for him.", "I\'m sorry. It isn\'t my business.", "Goodbye."]
INFO last 'You would? There's light left. Ask Ser Aldric first, he's seen their camp. His yard is on the far side of the green. And there's a bed here tonight, whatever you find.
INFO marta: { "open": true, "pages": [["scene:row:who", "scene:row:bed", "farewell"], ["scene:row:look", "scene:row:bed", "scene:row:go", "scene:row:no", "farewell"], ["scene:row:bed", "scene:row:go", "scene:row:no", "farewell"]], "most": 5, "scene": "SSS", "took": ["who", "look", "go"], "how": "keys", "prompt": "", "called": "Wilkin?", "words": "Wilkin? ... No. I\'m sorry, I took you for somebody else. Come in and sit down. I\'m Marta, this is my house.", "by_itself": true, "after": ["scene:keep:ways_marta", "flagon:room", "farewell"], "closed": true }
INFO at the bar at 15:32: '', the card ["wait_hour", "wait_beds", "wait_dusk", "house", "leave"]
INFO talked: { "open": true, "shots": 0, "said": ["Don\'t mind me, I\'m only thinking.\nNew boots, or new here? They count us every ten years. I\'ve been counted twice, and once as a barn, stranger.", "All right. What is it?", "Best harvest I can remember. We\'ll feast tonight!", "Come back after market day. Somebody will have done something foolish.\nYou hear things: something haunts flour in Fenothas. Half a mile south-west along the roa", "Belorgard is on the maps of the Empire of Caelenwyn, if you know where to look. I had to be shown.\nThe ruler\'s a fool. And fools in crowns are the worst sort.\nF", "They say Godric of Halormar means to have the chair of the Empire of Caelenwyn. Could be worse. Is worse, some days.", "I get up when the others come home. We nod at each other.", "By the ovens. The rest of the world thinks morning starts at dawn.\nI can tell you who made a thing by looking at it. That comes with the years.", "Take two. I\'d only have to carry it back in.\nMore timber than sense, this month. Somebody bought at the wrong time, and now we all have to hear about it. They\'r", "Lost? It happens. Where to?", "That\'s it there. You\'ve as good as found it.\n[i][color=#342014]Marked on your map: Ser Aldric.[/color][/i]", "As you like."], "asked": ["menu:questions", "topic:town", "topic:rumours", "topic:ruler", "matters:claim", "topic:self", "raised:ask", "topic:prices", "menu:where", "menu:where:task", "menu:back"], "by_himself": false, "how": "keys", "named": "[@interact] Talk to Goodwife Annis Tull", "named_them": true, "lens_seen": 0, "closed": true, "key": "baker" }
INFO talked: { "open": true, "shots": 0, "said": ["Marta sent you? Good. I\'d begun to think nobody would ask.\nThere are three. Gorm has a great axe. When he takes his time and puts his whole weight behind it, no", "Not in here. Marta would have my hide. Come to the yard in the morning, I\'m there early.", "Then she\'ll want to know that too.", "Then I\'ll save my breath. Take linen with you; Maelis sells it by the market cross. And stop at Harrow\'s, across the lane. Maud saw the wagon go by."], "asked": ["scene:row:axe_tomorrow", "scene:row:dead", "scene:row:able"], "by_himself": true, "how": "keys", "named_them": false, "lens_seen": 0, "closed": true, "key": "ser_aldric" }
INFO in the hall: ["ser_aldric", "odile_vane", "brannoc", "baker", "dain_copper", "harl_tenpenny", "tobble", "vela_loom", "maelis_coin", "tessa_road", "orin_forge", "mags"]; he goes for ser_aldric
INFO click 1 at 0.8 s: ser_aldric 1.31 m off, startled, hp 46.0; it met { "hit": false, "whom": "resident:4432331687965503511" }; 1 are in it
INFO click 2 at 1.8 s: ser_aldric 0.98 m off, windup, hp 12.3; it met { "hit": true, "whom": "resident:4432331687965503511" }; 2 are in it
INFO click 3 at 2.5 s: ser_aldric 0.92 m off, floored, hp 0.0; it met { "hit": true, "whom": "resident:4432331687965503511" }; 3 are in it
INFO click 4 at 3.9 s: ser_aldric 1.70 m off, floored, hp 0.0; it met { "hit": true, "whom": "resident:4432331687965503511" }; 3 are in it
INFO click 5 at 4.7 s: ser_aldric 1.22 m off, no fight, hp -; it met { "hit": true, "whom": "resident:4432331687965503511" }; 2 are in it
INFO F5 after it: <null>
INFO engine errors: 0 []
INFO where the keys did not carry him: []
```

test_first_evening_keys (second), the lines asked for:
```
INFO the goal outside: Find a bed for the night at the Sunken Flagon. | cards [] | prompt  | step flagon
INFO the street: from (3.55, 3.259167, 7.87) by [(-23.0, -16.8125)]
INFO marta called: 'Wilkin?'
INFO she says 'Wilkin? ... No. I'm sorry, I took you for somebody else. Come in and sit down. I'm Marta, this is my house.' | ["Who is Wilkin?", "I need a bed.", "Goodbye."]
INFO she says 'My sister's boy. He's sixteen. I sent him to Ithenholt with the wagon, for lamp oil and salt, and he should have been back the day before yesterday. There are men up on the crag, by the south road. They've stopped two wagons since spring. Those drivers walked home. Wilkin hasn't.' | ["Has nobody gone to look?", "I need a bed.", "I\'ll go and look for him.", "I\'m sorry. It isn\'t my business.", "Goodbye."]
INFO she says 'Ser Aldric went. They shot at him before he reached the bend. They know him, and they know his horse. They don't know you.' | ["I need a bed.", "I\'ll go and look for him.", "I\'m sorry. It isn\'t my business.", "Goodbye."]
INFO last 'You would? There's light left. Ask Ser Aldric first, he's seen their camp. His yard is on the far side of the green. And there's a bed here tonight, whatever you find.
INFO marta: { "open": true, "pages": [["scene:row:who", "scene:row:bed", "farewell"], ["scene:row:look", "scene:row:bed", "scene:row:go", "scene:row:no", "farewell"], ["scene:row:bed", "scene:row:go", "scene:row:no", "farewell"]], "most": 5, "scene": "SSS", "took": ["who", "look", "go"], "how": "keys", "prompt": "", "called": "Wilkin?", "words": "Wilkin? ... No. I\'m sorry, I took you for somebody else. Come in and sit down. I\'m Marta, this is my house.", "by_itself": true, "after": ["scene:keep:ways_marta", "flagon:room", "farewell"], "closed": true }
INFO at the bar at 15:32: '', the card ["wait_hour", "wait_beds", "wait_dusk", "house", "leave"]
INFO talked: { "open": true, "shots": 0, "said": ["Don\'t mind me, I\'m only thinking.\nNew boots, or new here? They count us every ten years. I\'ve been counted twice, and once as a barn, stranger.", "All right. What is it?", "Best harvest I can remember. We\'ll feast tonight!", "Come back after market day. Somebody will have done something foolish.\nYou hear things: something haunts flour in Fenothas. Half a mile south-west along the roa", "Belorgard is on the maps of the Empire of Caelenwyn, if you know where to look. I had to be shown.\nThe ruler\'s a fool. And fools in crowns are the worst sort.\nF", "They say Godric of Halormar means to have the chair of the Empire of Caelenwyn. Could be worse. Is worse, some days.", "I get up when the others come home. We nod at each other.", "By the ovens. The rest of the world thinks morning starts at dawn.\nThere\'s one who does it better, and she\'s dead.", "Take two. I\'d only have to carry it back in.\nMore timber than sense, this month. Somebody bought at the wrong time, and now we all have to hear about it. They\'r", "Lost? It happens. Where to?", "That\'s it there. You\'ve as good as found it.\n[i][color=#342014]Marked on your map: Ser Aldric.[/color][/i]", "As you like."], "asked": ["menu:questions", "topic:town", "topic:rumours", "topic:ruler", "matters:claim", "topic:self", "raised:ask", "topic:prices", "menu:where", "menu:where:task", "menu:back"], "by_himself": false, "how": "keys", "named": "[@interact] Talk to Goodwife Annis Tull", "named_them": true, "lens_seen": 0, "closed": true, "key": "baker" }
INFO talked: { "open": true, "shots": 0, "said": ["Marta sent you? Good. I\'d begun to think nobody would ask.\nThere are three. Gorm has a great axe. When he takes his time and puts his whole weight behind it, no", "Not in here. Marta would have my hide. Come to the yard in the morning, I\'m there early.", "Then she\'ll want to know that too.", "Then I\'ll save my breath. Take linen with you; Maelis sells it by the market cross. And stop at Harrow\'s, across the lane. Maud saw the wagon go by."], "asked": ["scene:row:axe_tomorrow", "scene:row:dead", "scene:row:able"], "by_himself": true, "how": "keys", "named_them": false, "lens_seen": 0, "closed": true, "key": "ser_aldric" }
INFO in the hall: ["ser_aldric", "odile_vane", "brannoc", "baker", "dain_copper", "harl_tenpenny", "tobble", "vela_loom", "maelis_coin", "tessa_road", "orin_forge", "mags"]; he goes for ser_aldric
INFO click 1 at 0.8 s: ser_aldric 1.30 m off, startled, hp 46.0; it met { "hit": false, "whom": "resident:4432331687965503511" }; 1 are in it
INFO click 2 at 1.7 s: ser_aldric 1.00 m off, windup, hp 12.3; it met { "hit": true, "whom": "resident:4432331687965503511" }; 2 are in it
INFO click 3 at 2.5 s: ser_aldric 0.92 m off, floored, hp 0.0; it met { "hit": true, "whom": "resident:4432331687965503511" }; 3 are in it
INFO click 4 at 3.9 s: ser_aldric 1.61 m off, floored, hp 0.0; it met { "hit": true, "whom": "resident:4432331687965503511" }; 3 are in it
INFO click 5 at 4.7 s: ser_aldric 1.22 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 6 at 5.4 s: ser_aldric 0.99 m off, no fight, hp -; it met { "hit": true, "whom": "resident:4432331687965503511" }; 2 are in it
INFO F5 after it: <null>
INFO engine errors: 0 []
INFO where the keys did not carry him: []
```
