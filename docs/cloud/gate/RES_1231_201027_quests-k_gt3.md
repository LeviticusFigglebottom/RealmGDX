# Result 1231_201027_quests-k_gt3 (part, 1 to come, 20:18 UTC, by GT3)
- branch: claude/prod-quests-p4 @ acf206cf9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: MY_COPY_test_orientation_live_probe.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_orientation_live on acf206cf96: 6 rows red. First reading; a probe runs now to prove it.**
- **OL10 at Maud, OL3 and OL6 look like one fault of the game's: Maud never opens her own scene** (wilkin_maud), only the ordinary menu of 16 rows, so she does not lend Bramble, and at home there is no Bramble to give.
- **OL8, three times "saved and read", looks like the test's:** it compares `facts.hash()`, and the hash of a Dictionary depends on the order of its keys (tried here: {a,b} and {b,a} are equal, their hashes are not). Compare the dictionaries themselves.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_orientation_live | **red** | 280 | 5.0 | 1 |

test_orientation_live:
```
  [FAIL] OL8 saved and read after Marta -- [["aldric", 517296916, 1], ["aldric", 2820178728, 1]]
  [FAIL] OL10 Escape at maud_harrow settles nothing -- [true, "", "crag", { "heard": 1, "yes": 1, "aldric": 1 }, { "heard": 1, "yes": 1, "aldric": 1 }]
  [FAIL] OL3 Bramble is lent -- [{ "first": ["scene:keep:wilkin_course", "topic:rumours", "matters:claim", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:reasons", "family:court", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "teach:leadership", "farewell"], "missing": "both of [\"scene:keep:wilkin_course\", \"topic:rumours\", \"matte
  [FAIL] OL8 saved and read after the tally -- [["barrow", 3564784377, 1], ["barrow", 3843504200, 1]]
  [FAIL] OL8 saved and read after Wilkin has run -- [["home", 3885850667, 1], ["home", 1483563787, 1]]
  [FAIL] OL6 home: 100 coppers, the bed for nothing, Bramble is his, the entry is closed -- [{ "first": ["scene:row:buyer_plain", "scene:row:boy", "scene:row:glad", "farewell"], "missing": "", "scene": "wilkin_home_marta" }, 100, { "owned": false, "horse_id": "bramble", "name": "Bramble", "state": "none", "pos": (14.06547, 3.0, 41.5314), "stamina": 100.0 }, "completed"]
TEST orientation_live FAIL (6)
```
