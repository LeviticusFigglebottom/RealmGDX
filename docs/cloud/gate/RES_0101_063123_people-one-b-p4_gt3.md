# Result 0101_063123_people-one-b-p4_gt3 (part, 6 to come, 06:49 UTC, by GT3)
- branch: claude/prod-people-p4-join @ 9c5667d79; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_sk_house_burns.again, test_sk_house_burns.base, test_sk_magic_tutor, test_sk_teachers, test_sk_teachers_live, test_sk_teachers_live.base.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**GT3's here on 9c5667d79d: test_errands_walked, test_sk_teachers_live, test_sk_house_burns, test_sk_magic_tutor, test_sk_teachers.**

**test_sk_teachers_live is red in TL1 to TL4, and it was green without the menu** (GT5, 0101_033235, 0110c22acc). In the talk of the smith, the trader, Marta, the steward, the scout, the tactician and the wrestler the row that asks for a lesson does not come (`"row": ""`); only the healer has it ("Would you teach me to tend the hurt and the sick?", TL5 green). The suite runs on; the same on Z's tip without the menu (1a12eb20eb) follows, to place it beyond doubt.
```
INFO away with the levy: { "tessa_road": "levy", "dain_copper": "levy", "orin_forge": "levy" }
FAIL TL1 the smith is met on foot, asked by a row in his talk, and teaches for coin and two hours  [[{ "met": true, "row": "", "card": false, "at": 943 }, {  }, "[]", 500, 10, 0, ""]]
INFO her lesson: {  }, '', 500 coppers
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "", "card": false, "at": 944 }, true, "", { "met": true, "row": "", "card": false, "at": 948 }, false, "full", { "met": true, "row": "", "card": false, "at": 488 }, false]]
FAIL TL3 one he dislikes is sent away in words, a friend pays half  [{ "hated": { "body": "", "learn": {  }, "facts": "[]", "clicked": false }, "friend": { "body": "", "learn": {  }, "facts": "[]", "clicked": false } }]
FAIL TL4 nor one the watch is asking after
PASS TL5 the healer takes four bunches of herbs from one who has no coin  [[{ "met": true, "row": "Would you teach me to tend the hurt and the sick?", "card": true, "at": 550 }, true, true, 3, 0, 14]]
INFO smithing: orin_forge 23:30 (-17, -17) ''
INFO trade: maelis_coin 23:33 (-28, -24) ''
INFO charm: marta_quillfeather 17:06 (-24, -23) ''
INFO medicine: edyth_barrow 17:44 (-22, 14) 'Would you teach me to tend the hurt and the sick?'
INFO stewardship: rowan_ash 17:55 (-22, -16) ''
INFO scouting: lyra_fenwick 00:09 (-2, -19) ''
INFO tactics: torwald_reed 05:43 (11, -22) ''
INFO unarmed: garren_pike 05:44 (14, -20) ''
```

**test_errands_walked, EW1: an old red** (red on 3260f0880a and eb1142ca43, with the new beginning and as before: GT8, GT5), and here it meets the stair besides: after his first night he wakes upstairs and the walker of fun_qa_lib cannot leave the room, as in test_pleas_left (RES_0101_013209_t-player-rest-p4_gt3).
```
WALK stuck at (-19.3,6.8,-23.8) on the way to (-23,-16); HUD '[@interact] Rest at the tavern'; 1 snags; nothing open
FAIL EW1 three errands of three people in three days, by keys, each spoken of first by the one who has it -- [[], { "E": 4, "click": 4 }]
```

**test_sk_house_burns, HB3 is red: whom he talks with (Marta) says nothing of the fire** (`["marta_quillfeather", true, ""]`: she goes, with no words). All else green, the town comes with water. GT4 had the suite green on c624268b0f. Once more here and once on Z's tip follow.

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_errands_walked, test_sk_house_burns

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_errands_walked | **red** | 445 | 5.1 | 1 |
| test_sk_house_burns | **red** | 192 | 5.0 | 1 |

test_errands_walked:
```
FAIL EW1 three errands of three people in three days, by keys, each spoken of first by the one who has it -- [[], { "E": 4, "click": 4 }]
```

test_sk_house_burns:
```
FAIL HB3 whom he talks with says there is a fire, and goes  [["marta_quillfeather", true, ""]]
```
