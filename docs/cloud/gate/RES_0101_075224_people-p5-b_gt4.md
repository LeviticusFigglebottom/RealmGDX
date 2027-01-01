# Result 0101_075224_people-p5-b_gt4 (part, 09:28 UTC, 1 to come)
- branch: claude/prod-people-p5; run on a5ad306e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

**Correction of my note of this morning: HP3 is not (only) PEOPLE's menu. I pressed "I have some questions" and "more" in my copy of the play, and HP3 stays red.** I printed the talk's own menu: the row "hamlet:ask:hamlet_1" is not in it at all, for anybody asked.
**The cause: the play asks strangers about a matter its player has not heard of yet, and the game closes that on purpose** (MQ 35c76373c9, 31 December, `HamletBook.heard_of`). It was green on 81cc0420 and 1da52b0d only because a village's own mark "rich" or "poor" counted as "he has heard of it"; the matter here carries "rich" (HP5's line shows it), and the commits since leave that mark out (`WEALTH`). So: the game is as it is meant, the play is older than the rule.
**Cure in the play (MQ):** let him look at the thing before the workhouse first (`_outside(run)`, that sets "asked"), then `_ask_anybody`; and the library's `say` must press `menu:questions` / `menu:more`, since the row is a question and stands behind them. MQ's ea548f59fb mends HP1 only.
**One thing for MQ to weigh, not a fault by your rule:** he has overheard two of the village on this very matter (HP2: "They sent it back. All."), and still cannot ask anybody about it, because what is overheard does not count as heard.
HP4 (the quarrier sought out six times) and HP6 may hang on the same or on the menu. I have not shown either: the play runs here once more to its end with both cures in my copy.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_followups | --fixed-fps 60 | PASS | 85 | 5.3 | 0 | - | a5ad306e |
| test_story_scene | - | PASS | 48 | 3.4 | 0 | - | a5ad306e |
| test_hamlet_play | - | RED (exit 1) | 790 | 5.7 | 0 | 2 | a5ad306e |
| test_hamlet_play (probe) | - | PASS | 612 | 5.5 | 0 | 2 | a5ad306e |

test_hamlet_play, the failing lines:
```
FAIL HP3 one who has no part in it says whom to ask; the journal has it, and its place  [ | ]
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "quarrier": 6, "hewer": 1, "trace": 1 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
SUMMARY 6/9
```

test_hamlet_play (probe), the lines asked for:
```
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE no row farewell; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "topic:self", "weather:ask", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE no row farewell; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE no row farewell; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "people:72057594037927976", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE no row farewell; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "people:72057594037927943", "menu:who", "topic:self", "menu:more", "menu:back"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:more; page ["topic:prices", "menu:where", "menu:more", "menu:back"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:more; page ["topic:rumours", "people:72057594037927943", "menu:who", "topic:self", "menu:more", "menu:back"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:more; page ["topic:prices", "menu:where", "menu:more", "menu:back"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:more; page ["topic:rumours", "people:72057594037927943", "menu:who", "topic:self", "menu:more", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE no row farewell; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "people:72057594037927976", "topic:self", "menu:where", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE no row farewell; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:questions; page ["topic:rumours", "school:ask", "menu:who", "topic:self", "menu:more", "menu:back"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:more; page ["topic:prices", "menu:where", "menu:more", "menu:back"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:more; page ["topic:rumours", "school:ask", "menu:who", "topic:self", "menu:more", "menu:back"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:more; page ["topic:prices", "menu:where", "menu:more", "menu:back"]
PROBE wants hamlet:ask:hamlet_1; pressed menu:more; page ["topic:rumours", "school:ask", "menu:who", "topic:self", "menu:more", "menu:back"]
PROBE no row hamlet:ask:hamlet_1; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "school:ask", "farewell"]
PROBE no row farewell; offered ["topic:rumours", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:prices", "attitude:charm", "attitude:bribe", "attitude:threaten", "school:ask", "farewell"]
FAIL HP3 one who has no part in it says whom to ask; the journal has it, and its place  [ | ]
```

To come: test_hamlet_play (trial: the thing looked at first, the questions opened)
