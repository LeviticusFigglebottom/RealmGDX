# Result 0101_112628_t-newhall-a_gt4 (FINAL)
- branch: claude/cloud-t-newhall; run on 8fabf5d2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 3 not green; SCRIPT ERROR 0

GT4 has test_first_evening_keys, test_first_ten_minutes_hall and test_z_one_on_the_way; test_z_audit2 is GT6's (they took it first).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_z_one_on_the_way | - | RED (exit 1) | 206 | 4.7 | 0 | - | 8fabf5d2 |
| test_first_ten_minutes_hall | - | RED (exit 1) | 299 | 5.4 | 0 | - | 8fabf5d2 |
| test_first_evening_keys | - | RED (exit 1) | 400 | 5.7 | 0 | - | 8fabf5d2 |

test_z_one_on_the_way, the failing lines:
```
FAIL OW3 then the next, and only the next; the first still answers -- [["stray hound", "companion comp_alden"], { "companions": -10, "companions#comp_alden": -10, "pets": 17 }]
ONE ON THE WAY: 8/9 passed
```

test_z_one_on_the_way, the lines asked for:
```
PASS OW2 and the same one after a load -- [["companion comp_alden"], { "companions#comp_alden": 1, "companions": 1 }, { "ok": true, "path": "xdg/0101_112628_t-newhall-a_gt4__test_z_one_on_the_way/godot/app_userdata/Realm/life_tmp_z_one_way/z_one_way_saves/world-000000000000000b/quick.rlmsav", "format_version": 3, "theme_id": "fantasy", "chunks": ["KNOB", "PERS", "HOUS", "SETL", "BLDG", "PROV", "FCTN", "PRTY", "SITE", "EVNT", "INFO", "RELN", "SITU", "ANML", "PSLT", "SCHD", "JRNL", "KEYF", "VOXD", "BUBL", "LDGR", "PLYR", "QDIR", "DUNG", "GATH", "LAIR", "NOTB", "CRIM", "PROG", "TRVL", "ECON", "RSCH"], "chronicle_state_hash": "0x9dd1d999802985f5", "tick": 2875140, "date": "y  5 m07", "envelope": { "format_version": 3, "cont
FAIL OW3 then the next, and only the next; the first still answers -- [["stray hound", "companion comp_alden"], { "companions": -10, "companions#comp_alden": -10, "pets": 17 }]
```

test_first_ten_minutes_hall, the failing lines:
```
FAIL HT1 half a minute in the hall at dusk, and two of them have said something -- {  }
FIRST TEN MINUTES IN THE HALL: 5/6 passed
```

test_first_ten_minutes_hall, the lines asked for:
```
INFO the goal outside: Find a bed for the night at the Sunken Flagon. | cards [] | prompt  | step flagon
INFO the street: from (3.55, 3.259167, 7.87) by [(-23.0, -16.8125)]
INFO marta called: 'Wilkin?'
INFO she says 'Wilkin? ... No. I'm sorry, I took you for somebody else. Come in and sit down. I'm Marta, this is my house.' | ["Who is Wilkin?", "I need a bed.", "Goodbye."]
INFO she says 'My sister's boy. He's sixteen. I sent him to Ithenholt with the wagon, for lamp oil and salt, and he should have been back the day before yesterday. There are men up on the crag, by the south road. They've stopped two wagons since spring. Those drivers walked home. Wilkin hasn't.' | ["Has nobody gone to look?", "I need a bed.", "I\'ll go and look for him.", "I\'m sorry. It isn\'t my business.", "Goodbye."]
INFO last 'You would? There's light left. Ask Ser Aldric first, he's seen their camp. His yard is on the far side of the green. And there's a bed here tonight, whatever you find.
INFO at the bar at 15:38: '', the card ["wait_hour", "wait_beds", "wait_dusk", "house", "leave"]
FAIL HT1 half a minute in the hall at dusk, and two of them have said something -- {  }
INFO page dice: 'card:Bone dice at the Flagon', 15 texts
INFO page songs: 'card:The performer's barrel', 12 texts
INFO engine errors: 0 []
```

test_first_evening_keys, the failing lines:
```
FAIL FE3 E opens the talk of whom the prompt names, two more guests, and Esc ends it -- [["baker", true, "[@interact] Talk to Goodwife Annis Tull", 9, ""], ["ser_aldric", true, "", 3, ""]]
FAIL FE3 PLANTED: a lens set elsewhere in the middle of a talk is counted -- [0, 4]
FAIL FE4 no goal, prompt or line names nobody -- ["[@interact] Answer Ser Aldric   [@sit] Sit down", "[@interact] Talk to Ser Aldric   [@sit] Sit down", "[@interact] Talk to Pip Larkspur   [@sit] Sit down", "[@interact] Talk to Goodwife Annis Tull   [@sit] Sit down"]
FIRST EVENING BY KEYS: 13/16 passed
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
INFO at the bar at 15:36: '', the card ["wait_hour", "wait_beds", "wait_dusk", "house", "leave"]
INFO talked: { "open": true, "shots": 0, "said": ["Don\'t mind me, I\'m only thinking.\nNew boots, or new here? They count us every ten years. I\'ve been counted twice, and once as a barn, stranger.", "All right. What is it?", "Best harvest I can remember. We\'ll feast tonight!", "Belorgard is on the maps of the Empire of Caelenwyn, if you know where to look. I had to be shown.\nThe ruler\'s a fool. And fools in crowns are the worst sort.\nF", "I get up when the others come home. We nod at each other.", "By the ovens. The rest of the world thinks morning starts at dawn.\nI can tell you who made a thing by looking at it. That comes with the years.", "Take two. I\'d only have to carry it back in.\nMore timber than sense, this month. Somebody bought at the wrong time, and now we all have to hear about it. They\'r", "Lost? It happens. Where to?", "That\'s it there. You\'ve as good as found it.\n[i][color=#342014]Marked on your map: Ser Aldric.[/color][/i]", "As you like."], "asked": ["menu:questions", "topic:town", "topic:ruler", "topic:self", "raised:ask", "topic:prices", "menu:where", "menu:where:task", "menu:back"], "how": "keys", "named": "[@interact] Talk to Goodwife Annis Tull", "named_them": true, "closed": true, "key": "baker" }
INFO talked: { "open": true, "shots": 0, "said": ["Marta sent you? Good. I\'d begun to think nobody would ask.\nThere are three. Gorm has a great axe. When he takes his time and puts his whole weight behind it, no", "Not in here. Marta would have my hide. Come to the yard in the morning, I\'m there early.", "Then she\'ll want to know that too.", "Then I\'ll save my breath. Take linen with you; Maelis sells it by the market cross. And stop at Harrow\'s, across the lane. Maud saw the wagon go by."], "asked": ["scene:row:axe_tomorrow", "scene:row:dead", "scene:row:able"], "how": "keys", "named_them": false, "closed": true, "key": "ser_aldric" }
FAIL FE3 E opens the talk of whom the prompt names, two more guests, and Esc ends it -- [["baker", true, "[@interact] Talk to Goodwife Annis Tull", 9, ""], ["ser_aldric", true, "", 3, ""]]
FAIL FE3 PLANTED: a lens set elsewhere in the middle of a talk is counted -- [0, 4]
FAIL FE4 no goal, prompt or line names nobody -- ["[@interact] Answer Ser Aldric   [@sit] Sit down", "[@interact] Talk to Ser Aldric   [@sit] Sit down", "[@interact] Talk to Pip Larkspur   [@sit] Sit down", "[@interact] Talk to Goodwife Annis Tull   [@sit] Sit down"]
INFO in the hall: ["baker", "ser_aldric", "tobble", "odile_vane", "harl_tenpenny", "brannoc", "dain_copper", "vela_loom", "tessa_road", "maelis_coin", "mags", "orin_forge"]; he goes for baker
INFO F5 after it: <null>
INFO engine errors: 0 []
INFO where the keys did not carry him: [{ "at": "d1 21:05", "pos": "(-20.5, 3.1, -19.3)", "to": "(-23.0, -16.3)", "left_m": 3.9, "on": "h0.1: VoxelDressing/CraftCollision_64_0 at 0.4 m; h0.4: VoxelDressing/CraftCollision_64_0 at 0.4 m; h0.8: VoxelDressing/CraftCollision_64_0 at 0.4 m; h1.2: VoxelDressing/CraftCollision_64_0 at 0.4 m; under: VoxelDressing/CraftCollision_64_0; on_floor true; ground_y 3.00 body_y 3.07", "doing": "" }, { "at": "d1 21:14", "pos": "(-20.5, 3.1, -19.3)", "to": "(-23.0, -16.8)", "left_m": 3.5, "on": "h0.1: VoxelDressing/CraftCollision_64_0 at 0.4 m; h0.4: VoxelDressing/CraftCollision_64_0 at 0.4 m; h0.8: VoxelDressing/CraftCollision_64_0 at 0.4 m; h1.2: VoxelDressing/CraftCollision_64_0 at 0.4 m; under: VoxelDressing/CraftCollision_64_0; on_floor true; ground_y 3.00 body_y 3.07", "doing": "" }]
```
