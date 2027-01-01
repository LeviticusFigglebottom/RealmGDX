# Result 0101_075224_people-p5-b_gt4 (FINAL)
- branch: claude/prod-people-p5; run on a5ad306e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 2 not green; SCRIPT ERROR 0

**Correction of my note of this morning: HP3 is not (only) PEOPLE's menu. I pressed "I have some questions" and "more" in my copy of the play, and HP3 stays red.** I printed the talk's own menu: the row "hamlet:ask:hamlet_1" is not in it at all, for anybody asked.
**The cause: the play asks strangers about a matter its player has not heard of yet, and the game closes that on purpose** (MQ 35c76373c9, 31 December, `HamletBook.heard_of`). It was green on 81cc0420 and 1da52b0d only because a village's own mark "rich" or "poor" counted as "he has heard of it"; the matter here carries "rich" (HP5's line shows it), and the commits since leave that mark out (`WEALTH`). So: the game is as it is meant, the play is older than the rule.
**Cure in the play (MQ):** first whoever it concerns (`_with(run, goal's who)`: that one speaks of it unasked, and "asked" is set), then `_ask_anybody`. Looking at the thing outside first, as I wrote at 09:29, does not do: it stays shut until somebody has told him (`trace_open`, "needs"); tried, HP3 red all the same. The library's `say` must press the questions besides; PEOPLE has that on 5c9bd12e. **The right order is proven there: HP3 is green on 5c9bd12e with that one line more.**
**One thing for MQ to weigh, not a fault by your rule:** he has overheard two of the village on this very matter (HP2: "They sent it back. All."), and still cannot ask anybody about it, because what is overheard does not count as heard.
**HP4 was the menu: green in my trial, with the questions opened.** HP6 stays red in it, and that is a slip of the same hand: when the row asked for is not there, `say` stays on the page of the questions, and "rebuild" and "shut" stand on the first page. So `say` should press `menu:back` when it has not found its row. PEOPLE's library on 5c9bd12e does not go back either; what comes of it there I write in 0101_093517_people-p5-c.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_followups | --fixed-fps 60 | PASS | 85 | 5.3 | 0 | - | a5ad306e |
| test_story_scene | - | PASS | 48 | 3.4 | 0 | - | a5ad306e |
| test_hamlet_play | - | RED (exit 1) | 790 | 5.7 | 0 | 2 | a5ad306e |
| test_hamlet_play (trial: the thing looked at first, the questions opened) | - | RED (exit 1) | 1184 | 6.0 | 0 | 2 | a5ad306e |

test_hamlet_play, the failing lines:
```
FAIL HP3 one who has no part in it says whom to ask; the journal has it, and its place  [ | ]
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "quarrier": 6, "hewer": 1, "trace": 1 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
SUMMARY 6/9
```

test_hamlet_play (trial: the thing looked at first, the questions opened), the failing lines:
```
FAIL HP3 one who has no part in it says whom to ask; the journal has it, and its place  [ | ]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
SUMMARY 8/10
```

test_hamlet_play (trial: the thing looked at first, the questions opened), the lines asked for:
```
ok   HP1 walked by the road to Fenarbrook (stone, village); no matter before he came  [10 m left, 656 m walked]
ok   HP2 things stand before the workhouse, and two of the village are overheard  [["cart_body", "rubble", "rubble", "rubble"]; ["They sent it back. All.", "Don\'t touch it."]]
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "people:72057594037927976", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE said farewell: 'Watch the roads at night. Not everything on them is a traveller... forty-one, forty-two... ' full menu []
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE said farewell: 'And remember, you heard it from Hettie! ' full menu []
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE said farewell: 'Go carefully. The road eats the careless. ' full menu []
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE said farewell: 'Safe travels. Wave at the gibbet for me. ' full menu []
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE said farewell: 'Farewell! If you meet my brother on the road, don't lend him anything. ' full menu []
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "people:72057594037927976", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE said farewell: 'Oh - goodbye. Sorry. Goodbye. *Counts on their fingers* ' full menu []
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "people:72057594037927976", "people:72057594037927980", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE said farewell: 'Right, then. Count the crows. More than three, run. ' full menu []
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE said farewell: 'Don't let the crows get you. ' full menu []
FAIL HP3 one who has no part in it says whom to ask; the journal has it, and its place  [ | ]
ok   HP2m the matter is said alone: no greeting, news or gossip in the same breath  [[]]
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE his ways in the menu []; on the page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE said farewell: 'Go on, then. The door knows the way out, even if you don't. ' full menu []
ok   HP5 saved in the middle, loaded: the same knowledge, the same goal  [["rich", "returned", "met_quarrier"]]
ok   HP2m the matter is said alone: no greeting, news or gossip in the same breath  [[]]
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["hamlet:do:hamlet_1:hush", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE his ways in the menu []; on the page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE said farewell: 'That's you sorted. Wipe your feet when you come back. *Rhymes something under their breath* ' full menu []
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["hamlet:ask:hamlet_1", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
PROBE said hamlet:ask:hamlet_1: 'Winett listens until you've finished with the old graves. "The best stone in the whole hill, and it lies under the fever year. My mother's down there. We struck one block, one, and it rang like a bell' full menu ["hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:menu", "saved_for:ask", "farewell"]
PROBE his ways in the menu ["hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig"]; on the page ["hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:menu"]
PROBE no row farewell; offered ["hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:menu", "saved_for:ask", "farewell"]
ok   HP2m the matter is said alone: no greeting, news or gossip in the same breath  [[]]
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE his ways in the menu []; on the page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE said farewell: 'Mind yourself. Try not to die. ' full menu []
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["hamlet:do:hamlet_1:dig", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "saved_for:ask", "farewell"]
PROBE his ways in the menu ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig"]; on the page ["hamlet:do:hamlet_1:dig", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
  he says: hamlet:do:hamlet_1:rebuild
PROBE no row hamlet:do:hamlet_1:rebuild; offered ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "saved_for:ask", "farewell"]
PROBE his ways in the menu ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig"]; on the page ["hamlet:do:hamlet_1:dig", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
  he says: hamlet:do:hamlet_1:rebuild
PROBE no row hamlet:do:hamlet_1:rebuild; offered ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "saved_for:ask", "farewell"]
PROBE his ways in the menu ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig"]; on the page ["hamlet:do:hamlet_1:dig", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
  he says: hamlet:do:hamlet_1:rebuild
PROBE no row hamlet:do:hamlet_1:rebuild; offered ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "saved_for:ask", "farewell"]
PROBE said farewell: 'Go on, then. The door knows the way out, even if you don't. ' full menu []
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["hamlet:do:hamlet_1:dig", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "family:court", "attitude:charm", "attitude:bribe", "attitude:threaten", "saved_for:ask", "farewell"]
PROBE his ways in the menu ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig"]; on the page ["hamlet:do:hamlet_1:dig", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
  he says: hamlet:do:hamlet_1:rebuild
PROBE no row hamlet:do:hamlet_1:rebuild; offered ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "family:court", "attitude:charm", "attitude:bribe", "attitude:threaten", "saved_for:ask", "farewell"]
PROBE his ways in the menu ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig"]; on the page ["hamlet:do:hamlet_1:dig", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
  he says: hamlet:do:hamlet_1:rebuild
PROBE no row hamlet:do:hamlet_1:rebuild; offered ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "family:court", "attitude:charm", "attitude:bribe", "attitude:threaten", "saved_for:ask", "farewell"]
PROBE his ways in the menu ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig"]; on the page ["hamlet:do:hamlet_1:dig", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
  he says: hamlet:do:hamlet_1:rebuild
PROBE no row hamlet:do:hamlet_1:rebuild; offered ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "family:court", "attitude:charm", "attitude:bribe", "attitude:threaten", "saved_for:ask", "farewell"]
PROBE said farewell: 'May your purse stay heavy and your grave stay empty. ' full menu []
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["hamlet:do:hamlet_1:dig", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "family:court", "attitude:charm", "attitude:bribe", "attitude:threaten", "saved_for:ask", "farewell"]
PROBE his ways in the menu ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig"]; on the page ["hamlet:do:hamlet_1:dig", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
  he says: hamlet:do:hamlet_1:rebuild
PROBE no row hamlet:do:hamlet_1:rebuild; offered ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "family:court", "attitude:charm", "attitude:bribe", "attitude:threaten", "saved_for:ask", "farewell"]
PROBE his ways in the menu ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig"]; on the page ["hamlet:do:hamlet_1:dig", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
  he says: hamlet:do:hamlet_1:rebuild
PROBE no row hamlet:do:hamlet_1:rebuild; offered ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "family:court", "attitude:charm", "attitude:bribe", "attitude:threaten", "saved_for:ask", "farewell"]
PROBE his ways in the menu ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig"]; on the page ["hamlet:do:hamlet_1:dig", "topic:rumours", "topic:self", "saved_for:ask", "menu:where", "menu:back"]
  he says: hamlet:do:hamlet_1:rebuild
PROBE no row hamlet:do:hamlet_1:rebuild; offered ["hamlet:do:hamlet_1:rebuild", "hamlet:do:hamlet_1:shut", "hamlet:do:hamlet_1:dig", "topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "family:court", "attitude:charm", "attitude:bribe", "attitude:threaten", "saved_for:ask", "farewell"]
PROBE said farewell: 'Farewell! If you meet my brother on the road, don't lend him anything. ' full menu []
ok   HP4 the goal led him to its people, outside, and into Uliamund  [{ "quarrier": 6, "hewer": 1, "trace": 1, "mason": 1 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found", "owned", "hurt", "met_mason"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
ok   HP9 no SCRIPT ERROR  [[]]
HAMLET PLAY seed 5: 2 FAILED
```
