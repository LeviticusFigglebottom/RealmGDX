# Result 1231_214550_quests-cc_gt4 (FINAL)
- branch: claude/prod-quests-p4; run on 76dd2bb5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

test_orientation_line, test_own_life_unasked, test_own_life_beggar: superseded by 1231_215034_quests-ff, run there on 1e4043fb.

**test_talk_scenes on 76dd2bb5: 23 of 30. TS7 (Wilkin) is green now. Six reds are TS6 again and one TS9, and I read them as the same cause with another scene:** this time the debt of the hero's own past stands on Marta's page ("It's still a hundred and twenty coppers", rows pay, later, refuse, how), where the test expects its example scene; before, it was `wilkin_marta`. Each new scene of hers will do that. The test only adds its own owner (`ts.own("example", o)`); if it first put the others aside (TalkScenes keeps them in `_owners`), no later scene could stand before it. Read from the code, not tried. The clicks on Leave (TS6, TS9) are the small window of a headless game, known.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_talk_scenes | - | RED (exit 1) | 305 | 5.9 | 0 | - | 76dd2bb5 |

test_talk_scenes, the failing lines:
```
  [FAIL] TS6 :: only the scene's rows on her page -- [["pay", "later", "refuse", "how", "farewell"], ["pay", "later", "refuse", "how", "farewell"], "It\'s still a hundred and twenty coppers. The slate says what it said."]
  [FAIL] TS6 :: six rows: Leave stands at the edge -- [P: (385.0, 716.0), S: (61.0, 39.0)]
  [FAIL] TS6 :: Escape leaves at once, and it goes on where it stood -- [false, "It\'s still a hundred and twenty coppers. The slate says what it said.", ["pay", "later", "refuse", "how", "farewell"]]
  [FAIL] TS6 :: a click on Leave leaves -- aloguePanel/DialogueRoot/DialogueRow/DialogueColumn/DialogueBody/SpeechColumn/SpeechScroll of LeaveButton, mouse mode 0, at (441.5, 761.5) in (1600.0, 900.0)
  [FAIL] TS6 :: a bed asked for and refused: the scene's rows again, the bed among them -- [["pay", "later", "refuse", "how", "farewell"], "", ["pay", "later", "refuse", "how", "farewell"]]
  [FAIL] TS6 :: after the end: her last word and goodbye, and no small talk -- { "npc": 72057594037927937, "player": 72057594037927955, "speaker": "Marta Quillfeather", "lines": [], "menu": [{ "id": "scene:row:pay", "label": "Here it is, all of it." }, { "id": "scene:row:later", "label": "You\'ll have it when I have it." }, { "id": "scene:row:refuse", "label": "I owe you nothing." }, { "id": "scene:row:how", "label": "How did it come to that much?" }, { "id": "farewell", "label": "Goodbye." }], "closed": false, "outcome": "", "scene": "past_slate" }
  [FAIL] TS9 :: the mouse leaves; after the end: a bed and a goodbye -- [true, "nnEvening/@CanvasLayer@4221/DialogueRoot/DialogueRow/DialogueColumn/SpeakerRow/LeaveButton of LeaveButton, mouse mode 0, at (1293.5, 656.5) in (1600.0, 900.0)", ["scene:keep:past", "scene:keep:wilkin_after_all", "flagon:room", "farewell"]]
```
