# Result 0101_115609_t-newhall-b_gt4 (FINAL)
- branch: claude/cloud-t-newhall; run on 706bb134; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_first_evening_keys on 706bb134: FE4 and Ser Aldric's FE3 are green now. Three rows are red.**
- **FE3, twice: there is no picture without a screen.** `lens_seen` is 0 in all 14 pages, so neither the one place nor the planted one can be seen here; the two rows want the window.
- **FE5, he strikes at the baker for 90 s and the baker lives (hp 0, floored, then up again with 16 and gone).** Your printing shows it: he lies 1.19 to 1.20 m off and **thirty swings in a row meet nothing**; the two that met him came from 1.16 m and 0.95 m. The play only steps nearer from 1.35 m on. At the end he lies 2.06 m off and the play no longer gets nearer (something stands between). So nearer to one who lies (0.9 m), and round the table, should do it. For the lead's ear: a player who stands 1.2 m from a man on the floor strikes past him too.

test_first_ten_minutes_hall, test_z_one_on_the_way, test_first_ten_minutes, test_n_hall_keys: superseded by 0101_123447_t-newhall-c, see there (ab2dc55a).

FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_first_evening_keys | - | RED (exit 1) | 343 | 5.8 | 0 | - | 706bb134 |

test_first_evening_keys, the failing lines:
```
FAIL FE3 one place for the lens in each conversation -- [["baker", 0, 0, 10], ["ser_aldric", 0, 0, 4]]
FAIL FE3 PLANTED: a lens set elsewhere in the middle of a talk is counted -- [0, 4]
FAIL FE5 he strikes a man dead by the mouse -- { "clicks": 51, "dead": "" }
FIRST EVENING BY KEYS: 7/10 passed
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
INFO at the bar at 15:40: '', the card ["wait_hour", "wait_beds", "wait_dusk", "house", "leave"]
INFO talked: { "open": true, "shots": 0, "said": ["Don\'t mind me, I\'m only thinking.\nNew boots, or new here? They count us every ten years. I\'ve been counted twice, and once as a barn, stranger.", "All right. What is it?", "Best harvest I can remember. We\'ll feast tonight!", "Belorgard is on the maps of the Empire of Caelenwyn, if you know where to look. I had to be shown.\nThe ruler\'s a fool. And fools in crowns are the worst sort.\nF", "I get up when the others come home. We nod at each other.", "By the ovens. The rest of the world thinks morning starts at dawn.\nI can tell you who made a thing by looking at it. That comes with the years.", "Take two. I\'d only have to carry it back in.\nMore timber than sense, this month. Somebody bought at the wrong time, and now we all have to hear about it. They\'r", "Lost? It happens. Where to?", "That\'s it there. You\'ve as good as found it.\n[i][color=#342014]Marked on your map: Ser Aldric.[/color][/i]", "As you like."], "asked": ["menu:questions", "topic:town", "topic:ruler", "topic:self", "raised:ask", "topic:prices", "menu:where", "menu:where:task", "menu:back"], "by_himself": false, "how": "keys", "named": "[@interact] Talk to Goodwife Annis Tull", "named_them": true, "lens_seen": 0, "closed": true, "key": "baker" }
INFO talked: { "open": true, "shots": 0, "said": ["Marta sent you? Good. I\'d begun to think nobody would ask.\nThere are three. Gorm has a great axe. When he takes his time and puts his whole weight behind it, no", "Not in here. Marta would have my hide. Come to the yard in the morning, I\'m there early.", "Then she\'ll want to know that too.", "Then I\'ll save my breath. Take linen with you; Maelis sells it by the market cross. And stop at Harrow\'s, across the lane. Maud saw the wagon go by."], "asked": ["scene:row:axe_tomorrow", "scene:row:dead", "scene:row:able"], "by_himself": true, "how": "keys", "named_them": false, "lens_seen": 0, "closed": true, "key": "ser_aldric" }
FAIL FE3 one place for the lens in each conversation -- [["baker", 0, 0, 10], ["ser_aldric", 0, 0, 4]]
FAIL FE3 PLANTED: a lens set elsewhere in the middle of a talk is counted -- [0, 4]
INFO in the hall: ["baker", "ser_aldric", "tobble", "odile_vane", "harl_tenpenny", "brannoc", "dain_copper", "vela_loom", "tessa_road", "maelis_coin", "mags", "orin_forge"]; he goes for baker
INFO click 1 at 0.8 s: baker 1.33 m off, startled, hp 46.0; it met { "hit": false, "whom": "" }; 1 are in it
INFO click 2 at 2.0 s: baker 1.05 m off, windup, hp 21.0; it met { "hit": true, "whom": "resident:7917703164534620579" }; 2 are in it
INFO click 3 at 2.8 s: baker 0.95 m off, floored, hp 0.0; it met { "hit": true, "whom": "resident:7917703164534620579" }; 3 are in it
INFO click 4 at 5.2 s: baker 1.65 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 5 at 10.0 s: baker 1.59 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 6 at 14.8 s: baker 1.59 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 7 at 19.6 s: baker 1.16 m off, floored, hp 0.0; it met { "hit": true, "whom": "resident:7917703164534620579" }; 3 are in it
INFO click 8 at 20.4 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 9 at 21.0 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 10 at 21.7 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 11 at 22.5 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 12 at 23.2 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 13 at 24.0 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 14 at 24.7 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 15 at 25.4 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 16 at 26.1 s: baker 1.19 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 17 at 26.9 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 18 at 27.7 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 19 at 28.5 s: baker 1.19 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 20 at 29.5 s: baker 1.19 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 21 at 30.2 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 22 at 31.0 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 23 at 31.8 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 24 at 32.5 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 25 at 33.3 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 26 at 34.1 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 27 at 34.9 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 28 at 35.7 s: baker 1.19 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 29 at 36.4 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 30 at 37.3 s: baker 1.19 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 31 at 38.0 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 32 at 39.0 s: baker 1.19 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 33 at 39.7 s: baker 1.19 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 34 at 40.6 s: baker 1.19 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 35 at 41.3 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 36 at 42.1 s: baker 1.19 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 37 at 42.9 s: baker 1.20 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 38 at 43.7 s: baker 1.20 m off, on_foot, hp 16.1; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 39 at 44.4 s: baker 0.56 m off, startled, hp 16.1; it met { "hit": false, "whom": "resident:7917703164534620579" }; 2 are in it
INFO click 40 at 45.2 s: baker 0.95 m off, floored, hp 0.0; it met { "hit": true, "whom": "resident:7917703164534620579" }; 3 are in it
INFO click 41 at 48.1 s: baker 2.50 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 42 at 52.5 s: baker 2.07 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 43 at 57.3 s: baker 2.07 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 44 at 62.2 s: baker 2.07 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 45 at 67.1 s: baker 2.07 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 3 are in it
INFO click 46 at 71.0 s: baker 2.06 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 47 at 75.2 s: baker 2.06 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 48 at 79.4 s: baker 2.06 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 49 at 83.6 s: baker 2.06 m off, floored, hp 0.0; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 50 at 87.9 s: baker 3.41 m off, on_foot, hp 16.1; it met { "hit": false, "whom": "" }; 2 are in it
INFO click 51 at 92.7 s: baker 9.35 m off, on_foot, hp 16.1; it met { "hit": false, "whom": "" }; 2 are in it
FAIL FE5 he strikes a man dead by the mouse -- { "clicks": 51, "dead": "" }
INFO engine errors: 0 []
INFO where the keys did not carry him: []
```
