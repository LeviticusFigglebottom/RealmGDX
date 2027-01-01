# Result 0101_112628_t-newhall-a_gt5 (FINAL, 12:43 UTC, by GT5; 3 of 3)
- taken by GT5, 2027-01-01 11:29 UTC
- branch: claude/cloud-t-newhall @ 8fabf5d2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_first_evening_keys | **red** (exit 1) | 469 | 5.6 | 0 | 1 |
| test_first_ten_minutes_hall | **red** (exit 1) | 396 | 5.6 | 0 | 0 |
| test_first_evening_old_room | PASS | 382 | 6.8 | 0 | 1 |



### test_first_evening_keys: failing lines
```
FAIL FE3 E opens the talk of whom the prompt names, two more guests, and Esc ends it -- [["baker", true, "[@interact] Talk to Goodwife Annis Tull", 9, ""], ["ser_aldric", true, "", 3, ""]]
FAIL FE3 PLANTED: a lens set elsewhere in the middle of a talk is counted -- [0, 4]
FAIL FE4 no goal, prompt or line names nobody -- ["[@interact] Answer Ser Aldric   [@sit] Sit down", "[@interact] Talk to Ser Aldric   [@sit] Sit down", "[@interact] Talk to Pip Larkspur   [@sit] Sit down", "[@interact] Talk to Goodwife Annis Tull   [@sit] Sit down"]
```

### test_first_ten_minutes_hall: failing lines
```
FAIL HT1 half a minute in the hall at dusk, and two of them have said something -- {  }
```

## Notes
- **FE4 is the test's own:** `_names_nobody` calls every text with two spaces in a row nameless, and a prompt with two keys is written "... Talk to Pip Larkspur   [@sit] Sit down". All four that it lists name somebody.
**FE3, two guests:** the baker's talk is as asked (named, 9 rows). Ser Aldric's is counted out because no prompt was read: his talk was open already when the player stood before him, so he spoke first (the code reads the prompt only while no talk is open); 3 rows, closed by Esc. The test's own, I think.
**FE3 PLANTED** [0, 4]: the moved lens was not counted in the second talk with the baker. The row counts only while neither of the two has moved 5 cm; whether that is the reason I did not measure.

test_first_evening_keys, 12 of 15, red: FE3 twice, FE4. INFO lines and the last twenty:
```
INFO the goal outside: Find a bed for the night at the Sunken Flagon. | cards [] | prompt  | step flagon
INFO the street: from (3.55, 3.259167, 7.87) by [(-23.0, -16.8125)]
INFO marta called: 'Wilkin?'
INFO she says 'Wilkin? ... No. I'm sorry, I took you for somebody else. Come in and sit down. I'm Marta, this is my house.' | ["Who is Wilkin?", "I need a bed.", "Goodbye."]
INFO she says 'My sister's boy. He's sixteen. I sent him to Ithenholt with the wagon, for lamp oil and salt, and he should have been back the day before yesterday. There are men up on the crag, by the south road. They've stopped two wagons since spring. Those drivers walked home. Wilkin hasn't.' | ["Has nobody gone to look?", "I need a bed.", "I\'ll go and look for him.", "I\'m sorry. It isn\'t my business.", "Goodbye."]
INFO she says 'Ser Aldric went. They shot at him before he reached the bend. They know him, and they know his horse. They don't know you.' | ["I need a bed.", "I\'ll go and look for him.", "I\'m sorry. It isn\'t my business.", "Goodbye."]
INFO last 'You would? There's light left. Ask Ser Aldric first, he's seen their camp. His yard is on the far side of the green. And there's a bed here tonight, whatever you find.
INFO marta: { "open": true, "pages": [["scene:row:who", "scene:row:bed", "farewell"], ["scene:row:look", "scene:row:bed", "scene:row:go", "scene:row:no", "farewell"], ["scene:row:bed", "scene:row:go", "scene:row:no", "farewell"]], "most": 5, "scene": "SSS", "took": ["who", "look", "go"], "how": "keys", "prompt": "", "called": "Wilkin?", "words": "Wilkin? ... No. I\'m sorry, I took you for somebody else. Come in and sit down. I\'m Marta, this is my house.", "by_itself": true, "after": ["scene:kee
INFO at the bar at 15:42: '', the card ["wait_hour", "wait_beds", "wait_dusk", "house", "leave"]
INFO talked: { "open": true, "shots": 0, "said": ["Don\'t mind me, I\'m only thinking.\nNew boots, or new here? They count us every ten years. I\'ve been counted twice, and once as a barn, stranger.", "All right. What is it?", "Best harvest I can remember. We\'ll feast tonight!", "Belorgard is on the maps of the Empire of Caelenwyn, if you know where to look. I had to be shown.\nThe ruler\'s a fool. And fools in crowns are the worst sort.\nF", "I get up when the others come home. We nod at each 
INFO talked: { "open": true, "shots": 0, "said": ["Marta sent you? Good. I\'d begun to think nobody would ask.\nThere are three. Gorm has a great axe. When he takes his time and puts his whole weight behind it, no", "Not in here. Marta would have my hide. Come to the yard in the morning, I\'m there early.", "Then she\'ll want to know that too.", "Then I\'ll save my breath. Take linen with you; Maelis sells it by the market cross. And stop at Harrow\'s, across the lane. Maud saw the wagon go by."
INFO in the hall: ["baker", "ser_aldric", "tobble", "odile_vane", "harl_tenpenny", "brannoc", "dain_copper", "vela_loom", "tessa_road", "maelis_coin", "mags", "orin_forge"]; he goes for baker
INFO F5 after it: <null>
INFO engine errors: 0 []
INFO where the keys did not carry him: [{ "at": "d1 20:38", "pos": "(-21.9, 3.1, -19.8)", "to": "(-23.0, -16.3)", "left_m": 3.7, "on": "h0.1: VoxelDressing/CraftCollision_64_0 at 0.8 m; h0.4: VoxelDressing/CraftCollision_64_0 at 0.8 m; h0.8: VoxelDressing/CraftCollision_64_0 at 0.8 m; h1.2: VoxelDressing/CraftCollision_64_0 at 0.8 m; under: VoxelDressing/CraftCollision_64_0; on_floor true; ground_y 3.00 body_y 3.07", "doing": "" }, { "at": "d1 20:45", "pos": "(-21.9, 3.1, -19.8)", "to": "(-23.0,
...
    TOAST [d1 20:33 +333m] Journey saved.
INFO F5 after it: <null>
    STUCK 4 m short at (-21.9, 3.1, -19.8) heading (-23,-16): h0.1: VoxelDressing/CraftCollision_64_0 at 0.8 m; h0.4: VoxelDressing/CraftCollision_64_0 at 0.8 m; h0.8: VoxelDressing/CraftCollision_64_0 at 0.8 m; h1.2: VoxelDressing/CraftCollision_64_0 at 0.8 m; under: VoxelDressing/CraftCollision_64_0; on_floor true; ground_y 3.00 body_y 3.07
PASS FE6 out by the door, and the price of a killing is on his head -- ["keys+step(stuck 4m short)", 222, (-22.7, 3.1, -17.1)]
region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
    TOAST [d1 20:33 +333m] Journey restored.
    GOAL [d1 20:35 +335m] ''
  [d1 20:40 +340m] (-21,-20) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL '' | prompt '[@interact] Take what Goodwife Annis Tull has on them' (HUD '') | panel 'card:Captain Torwald Reed' |  | slow 84 ms
PASS FE7 loaded again: the charge stands, and the dead is dead -- [222, false, "<null>"]
    GOAL [d1 20:41 +341m] 'Find Wilkin's wagon at the Watchtower Crag.'
    STUCK 3 m short at (-21.9, 3.1, -19.8) heading (-23,-17): h0.1: VoxelDressing/CraftCollision_64_0 at 0.8 m; h0.4: VoxelDressing/CraftCollision_64_0 at 0.8 m; h0.8: VoxelDressing/CraftCollision_64_0 at 0.8 m; h1.2: VoxelDressing/CraftCollision_64_0 at 0.8 m; under: VoxelDressing/CraftCollision_64_0; on_floor true; ground_y 3.00 body_y 3.07
  [d1 20:50 +350m] (-23,-20) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Find Wilkin's wagon at the Watchtower Crag.' | prompt '[@interact] Rest at the tavern' | panel '' |  | slow 83 ms
PASS FE7 in again: nobody of his name sits at his place -- [true, "baker", &"indoors"]
INFO engine errors: 0 []
INFO where the keys did not carry him: [{ "at": "d1 20:38", "pos": "(-21.9, 3.1, -19.8)", "to": "(-23.0, -16.3)", "left_m": 3.7, "on": "h0.1: VoxelDressing/CraftCollision_64_0 at 0.8 m; h0.4: VoxelDressing/CraftCollision_64_0 at 0.8 m; h0.8: VoxelDressing/CraftCollision_64_0 at 0.8 m; h1.2: VoxelDressing/CraftCollision_64_0 at 0.8 m; under: VoxelDressing/CraftCollision_64_0; on_floor true; ground_y 3.00 body_y 3.07", "doing": "" }, { "at": "d1 20:45", "pos": "(-21.9, 3.1, -19.8)", "to": "(-23.0,
FIRST EVENING BY KEYS: 13/16 passed
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

test_first_ten_minutes_hall, 5 of 6: HT1, half a minute in the hall at dusk, nobody has said anything ({ }). INFO lines and the last twenty:
```
INFO the goal outside: Find a bed for the night at the Sunken Flagon. | cards [] | prompt  | step flagon
INFO the street: from (3.55, 3.259167, 7.87) by [(-23.0, -16.8125)]
INFO marta called: 'Wilkin?'
INFO she says 'Wilkin? ... No. I'm sorry, I took you for somebody else. Come in and sit down. I'm Marta, this is my house.' | ["Who is Wilkin?", "I need a bed.", "Goodbye."]
INFO she says 'My sister's boy. He's sixteen. I sent him to Ithenholt with the wagon, for lamp oil and salt, and he should have been back the day before yesterday. There are men up on the crag, by the south road. They've stopped two wagons since spring. Those drivers walked home. Wilkin hasn't.' | ["Has nobody gone to look?", "I need a bed.", "I\'ll go and look for him.", "I\'m sorry. It isn\'t my
INFO last 'You would? There's light left. Ask Ser Aldric first, he's seen their camp. His yard is on the far side of the green. And there's a bed here tonight, whatever you find.
INFO at the bar at 15:39: '', the card ["wait_hour", "wait_beds", "wait_dusk", "house", "leave"]
INFO page dice: 'card:Bone dice at the Flagon', 15 texts
INFO page songs: 'card:The performer's barrel', 12 texts
INFO engine errors: 0 []
...
    GOAL [d1 20:34 +334m] ''
INFO page songs: 'card:The performer's barrel', 12 texts
    GOAL [d1 20:35 +335m] 'Ser Aldric is here tonight. Ask him about the crag.'
PASS HT2 the hall's own pages open -- 
  [d1 20:40 +340m] (-21,-22) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL 'Ser Aldric is here tonight. Ask him about the crag.' | prompt '[@interact] Ask for a bed for the night' | panel '' | purse 150->117 | slow 82 ms
    GOAL [d1 20:40 +340m] ''
    GOAL [d1 20:43 +343m] 'Ser Aldric is here tonight. Ask him about the crag.'
PASS HT3 one ware, paid once, and the six places that show the purse agree -- [{ "authority": 117, "ledger": 117, "deeds": 117, "m8": 117, "trials": 117, "underworld": 117, "family": 117, "political": 117, "m13_civic": 117, "market": 117, "inventory": 117, "companions": 117 }, 8, { "authority": 109, "ledger": 109, "deeds": 109, "m8": 109, "trials": 109, "underworld": 109, "family": 109, "political
    TOAST [d1 20:43 +343m] Journey saved.
    GOAL [d1 20:46 +346m] ''
  [d1 20:50 +350m] (-21,-22) Belorgard Village |  | (ten-minute mark) => doing:  | GOAL '' | prompt '[@interact] Ask for a bed for the night' (HUD '') | panel 'card:The Sunken Flagon' | purse 117->109; needs ->A hot supper inside you (6 hours) | slow 80 ms
    GOAL [d1 20:50 +350m] 'Ser Aldric is here tonight. Ask him about the crag.'
region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
    TOAST [d1 20:43 +343m] Journey restored.
PASS HT3 a second ware after F5 is undone by F9, on all six -- [109, 8, { "authority": 109, "ledger": 109, "deeds": 109, "m8": 109, "trials": 109, "underworld": 109, "family": 109, "political": 109, "m13_civic": 109, "market": 109, "inventory": 109, "companions": 109 }]
PASS HT2 no template's word and no bare key on any of it -- {  }
INFO engine errors: 0 []
FIRST TEN MINUTES IN THE HALL: 5/6 passed
```
