# Result 0101_112628_t-newhall-a_gt4 (FINAL)
- branch: claude/cloud-t-newhall; run on 8fabf5d2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 3 not green; SCRIPT ERROR 0

**The reds in the new hall: four rows are the suites' own (the cause stands beside each, read in the code), one is open.**
- **first_evening_keys FE4:** the prompt of somebody who sits is two lines joined by three spaces ("[@interact] Talk to Pip Larkspur   [@sit] Sit down"), and `_names_nobody` calls every text with two spaces nameless. Split at the three spaces first.
- **first_evening_keys FE3, Ser Aldric:** he called him over himself ("Answer Ser Aldric"), so his talk was open before E; `out["named"]` is only read when it is not. All else of that talk is right.
- **first_evening_keys FE3, planted:** the lens set elsewhere is not counted (0 in 4 pages), so the green "one place for the lens" beside it proves nothing yet. Likely there is no shot without a screen for these guests (`shot.at` INF); not tried.
- **z_one_on_the_way OW3:** as on f20781d5 and 44d5866a: no great story stands by the way in the first evening any more; the walk itself is right.
- **first_ten_minutes_hall HT1: open.** Half a minute in the hall at dusk, and nobody says a word over his head: `hud._said_over` stayed empty ({}). Whether the hall is silent for the player too, or the lines go another way now, is worth a look before the test is changed.
GT4 has test_first_evening_keys, test_first_ten_minutes_hall and test_z_one_on_the_way; test_z_audit2 is GT6's.
FINAL

test_first_ten_minutes_hall, the last 20 lines:
```
  [d1 20:30 +330m] (-21,-22) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Ser Aldric is here tonight. Ask him about the crag.' | prompt '[@interact] Talk to Torwald Reed' | panel '' |  | slow 81 ms
    GOAL [d1 20:34 +334m] ''
INFO page songs: 'card:The performer's barrel', 12 texts
    GOAL [d1 20:35 +335m] 'Ser Aldric is here tonight. Ask him about the crag.'
PASS HT2 the hall's own pages open -- 
    GOAL [d1 20:39 +339m] ''
  [d1 20:40 +340m] (-21,-22) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL '' | prompt '[@interact] Ask for a bed for the night' (HUD '') | panel 'card:The Sunken Flagon' | purse 150->117 | slow 84 ms
    GOAL [d1 20:41 +341m] 'Ser Aldric is here tonight. Ask him about the crag.'
PASS HT3 one ware, paid once, and the six places that show the purse agree -- [{ "authority": 117, "ledger": 117, "deeds": 117, "m8": 117, "trials": 117, "underworld": 117, "family": 117, "political": 117, "m13_civic": 117, "market": 117, "inventory": 117, "companions": 117 }, 8, { "authority": 109, "ledger": 109, "deeds": 109, "m8": 109, "trials": 109, "underworld": 109, "family": 109, "political": 109, "m13_civic": 109, "market": 109, "inventory": 109, "companions": 109 }]
    TOAST [d1 20:41 +341m] Journey saved.
    GOAL [d1 20:42 +342m] ''
    GOAL [d1 20:43 +343m] 'Ser Aldric is here tonight. Ask him about the crag.'
region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
    TOAST [d1 20:41 +341m] Journey restored.
PASS HT3 a second ware after F5 is undone by F9, on all six -- [109, 8, { "authority": 109, "ledger": 109, "deeds": 109, "m8": 109, "trials": 109, "underworld": 109, "family": 109, "political": 109, "m13_civic": 109, "market": 109, "inventory": 109, "companions": 109 }]
PASS HT2 no template's word and no bare key on any of it -- {  }
INFO engine errors: 0 []
FIRST TEN MINUTES IN THE HALL: 5/6 passed
```

test_first_evening_keys, the last 20 lines:
```
PASS FE5 nobody sits on beside the dead -- []
    TOAST [d1 21:02 +362m] Journey saved.
INFO F5 after it: <null>
    STUCK 4 m short at (-20.5, 3.1, -19.3) heading (-23,-16): h0.1: VoxelDressing/CraftCollision_64_0 at 0.4 m; h0.4: VoxelDressing/CraftCollision_64_0 at 0.4 m; h0.8: VoxelDressing/CraftCollision_64_0 at 0.4 m; h1.2: VoxelDressing/CraftCollision_64_0 at 0.4 m; under: VoxelDressing/CraftCollision_64_0; on_floor true; ground_y 3.00 body_y 3.07
PASS FE6 out by the door, and the price of a killing is on his head -- ["keys+step(stuck 4m short)", 320, (-22.5, 3.1, -16.9)]
region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
    TOAST [d1 21:02 +362m] Journey restored.
    GOAL [d1 21:04 +364m] ''
  [d1 21:10 +370m] (-18,-20) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL '' | prompt '[@interact] Rest at the tavern' (HUD '') | panel 'card:Captain Torwald Reed' |  | slow 84 ms
PASS FE7 loaded again: the charge stands, and the dead is dead -- [320, false, "<null>"]
    GOAL [d1 21:10 +370m] 'Find Wilkin's wagon at the Watchtower Crag.'
    STUCK 4 m short at (-20.5, 3.1, -19.3) heading (-23,-17): h0.1: VoxelDressing/CraftCollision_64_0 at 0.4 m; h0.4: VoxelDressing/CraftCollision_64_0 at 0.4 m; h0.8: VoxelDressing/CraftCollision_64_0 at 0.4 m; h1.2: VoxelDressing/CraftCollision_64_0 at 0.4 m; under: VoxelDressing/CraftCollision_64_0; on_floor true; ground_y 3.00 body_y 3.07
PASS FE7 in again: nobody of his name sits at his place -- [true, "baker", &"indoors"]
INFO engine errors: 0 []
INFO where the keys did not carry him: [{ "at": "d1 21:05", "pos": "(-20.5, 3.1, -19.3)", "to": "(-23.0, -16.3)", "left_m": 3.9, "on": "h0.1: VoxelDressing/CraftCollision_64_0 at 0.4 m; h0.4: VoxelDressing/CraftCollision_64_0 at 0.4 m; h0.8: VoxelDressing/CraftCollision_64_0 at 0.4 m; h1.2: VoxelDressing/CraftCollision_64_0 at 0.4 m; under: VoxelDressing/CraftCollision_64_0; on_floor true; ground_y 3.00 body_y 3.07", "doing": "" }, { "at": "d1 21:14", "pos": "(-20.5, 3.1, -19.3)", "to": "(-23.0, -16.8)", "left_m": 3.5, "on": "h0.1: VoxelDressing/CraftCollision_64_0 at 0.4 m; h0.4: VoxelDressing/CraftCollision_64_0 at 0.4 m; h0.8: VoxelDressing/CraftCollision_64_0 at 0.4 m; h1.2: VoxelDressing/CraftCollision_64_0 at 0.4 m; under: VoxelDressing/CraftCollision_64_0; on_floor true; ground_y 3.00 body_y 3.07", "doing": "" }]
FIRST EVENING BY KEYS: 13/16 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

test_z_one_on_the_way, the last 20 lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
region settlement hamlet_1 "Halafell" at (160, -680): fish, strand round well_square, 29 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS OW1 one of them before the welcome -- [["companion comp_alden"], ["companion comp_alden", "companion comp_bram", "companion comp_hilda", "companion comp_maren", "companion comp_torin", "companion comp_vespera", "stray hound", "stray cat", "barrel"], { "companions#comp_alden": 1, "companions": 1 }]
PASS OW5 who he stops before answers him -- ["companion comp_vespera", ["companion comp_vespera"], { "companions#comp_alden": 1, "companions": 1, "companions#comp_vespera": 8 }]
region settlement hamlet_1 "Halafell" at (160, -680): fish, strand round well_square, 29 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS OW2 and the same one after a load -- [["companion comp_alden"], { "companions#comp_alden": 1, "companions": 1 }, { "ok": true, "path": "xdg/0101_112628_t-newhall-a_gt4__test_z_one_on_the_way/godot/app_userdata/Realm/life_tmp_z_one_way/z_one_way_saves/world-000000000000000b/quick.rlmsav", "format_version": 3, "theme_id": "fantasy", "chunks": ["KNOB", "PERS", "HOUS", "SETL", "BLDG", "PROV", "FCTN", "PRTY", "SITE", "EVNT", "INFO", "RELN", "SITU", "ANML", "PSLT", "SCHD", "JRNL", "KEYF", "VOXD", "BUBL", "LDGR", "PLYR", "QDIR", "DUNG", "GATH", "LAIR", "NOTB", "CRIM", "PROG", "TRVL", "ECON", "RSCH"], "chronicle_state_hash": "0x9dd1d999802985f5", "tick": 2875140, "date": "y  5 m07", "envelope": { "format_version": 3, "cont
PASS OW6 before the welcome the open door has no verb, and no bed is offered past Marta -- [true, {  }, ""]
PASS OW6a from dusk, when rooms are let, a tired man may ask for a bed, welcomed or not -- [{  }, "[@interact] Ask for a bed for the night"]
PASS OW6b after it a bed can be asked for by day again (this is what OW6 would see) -- [{  }, "[@interact] Ask for a bed for the night"]
PASS OW3a Marta has welcomed him -- ask
FAIL OW3 then the next, and only the next; the first still answers -- [["stray hound", "companion comp_alden"], { "companions": -10, "companions#comp_alden": -10, "pets": 17 }]
PASS OW4 planted: unpaced they all come up -- ["companion comp_alden", "companion comp_bram", "companion comp_hilda", "companion comp_maren", "companion comp_torin", "companion comp_vespera", "stray hound", "stray cat", "barrel"]
ONE ON THE WAY: 8/9 passed
```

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
