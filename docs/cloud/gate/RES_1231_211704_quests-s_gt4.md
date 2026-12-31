# Result 1231_211704_quests-s_gt4 (FINAL)
- branch: claude/prod-quests-p4; run on 7c55e52c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**test_talk_scenes on 7c55e52c: 22 of 30, eight reds, not new ones:** seven are TS6, on Marta's page: this branch's own scene `wilkin_marta` (rows who, bed, farewell) stands there where the test expects its example scene, and the 2 by 2 window of a headless game takes no click on Leave. The first is on RES_1231_204919_quests-p_gt7, the second on RES_1231_185149_people-key-p4_gt7. The eighth is TS7, on the page of Wilkin ("boy"); not looked into.
test_orientation_line: superseded by 1231_214215_quests-bb, runs there on f2e9024a.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_to_the_crag | - | PASS | 425 | 5.2 | 0 | - | 7c55e52c |
| test_talk_scenes | - | RED (exit 1) | 301 | 6.1 | 0 | - | 7c55e52c |

test_talk_scenes, the failing lines:
```
  [FAIL] TS6 :: only the scene's rows on her page -- [["who", "bed", "farewell"], ["who", "bed", "farewell"], "You\'re back. Sit down."]
  [FAIL] TS6 :: six rows: Leave stands at the edge -- [P: (521.0, 772.0), S: (61.0, 39.0)]
  [FAIL] TS6 :: Escape leaves at once, and it goes on where it stood -- [true, "You\'re back. Sit down.", ["who", "bed", "farewell"]]
  [FAIL] TS6 :: a click on Leave leaves -- aloguePanel/DialogueRoot/DialogueRow/DialogueColumn/DialogueBody/SpeechColumn/SpeechScroll of LeaveButton, mouse mode 0, at (577.5, 817.5) in (1600.0, 900.0)
  [FAIL] TS6 :: a bed asked for and refused: the scene's rows again, the bed among them -- [["who", "bed", "farewell"], "", ["who", "bed", "farewell"]]
  [FAIL] TS6 :: her story gone in mid-talk: the usual menu -- ["who", "bed", "farewell"]
  [FAIL] TS6 :: after the end: her last word, and the usual menu -- { "npc": 72057594037927937, "player": 72057594037927955, "speaker": "Marta Quillfeather", "lines": [], "menu": [{ "id": "scene:row:who", "label": "Who is Wilkin?" }, { "id": "scene:row:bed", "label": "I need a bed." }, { "id": "farewell", "label": "Goodbye." }], "closed": false, "outcome": "", "scene": "wilkin_marta" }
  [FAIL] TS7 :: spoken to where he stands; his last word is read; then he is no candidate -- [{ "key": "boy", "name": "Wilkin", "pos": (2.532912, 3.259167, 6.147927), "role": "", "age": "adult", "activity": "", "placed": true, "reach": 2.8, "distance_m": 2.00000023841858 }, { "npc": -193487504, "player": 72057594037927955, "speaker": "Wilkin", "lines": [{ "who": -193487504, "text": "Yes?", "kind": "scene" }], "menu": [{ "id": "scene:row:e", "label": "I\'ll get you out." }, { "id": "farewell", "label": "Goodbye." }], "closed": false, "outcome": "", "scene": "door" }, { "npc": -193487504, "playe
```
