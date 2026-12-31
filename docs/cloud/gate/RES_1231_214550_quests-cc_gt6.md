# Result 1231_214550_quests-cc_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-quests-p4 @ 76dd2bb5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_martas_room, test_own_past, 21:46 UTC. **What is not named here is free.**

**test_martas_room on 76dd2bb5: 6 of 7. The game's side of it is mended:** on Marta's page in the village stands `scene:row:bed` now, by day and at seven. MR4 is still red because the test looks for the old row (`FlagonRoom.ASK`) and sends that choice, not the new one. Whether `scene:row:bed` really leads to price and night this run does not show; it runs once more here with the test pressing the new row (in my own tree, nothing pushed): the row "presses_the_new_row".

**With the new row pressed, test_martas_room is green on 76dd2bb5 (7 of 7):** `scene:row:bed` leads to "take it" and "not now" at seven in the evening, 7 coppers are paid (123 to 116) and he sleeps. The game's side is right. The lane's own test says so too on 6d6fbaf1 (RES_1231_215741_quests-gg_gt6).

**test_own_past on 76dd2bb5: 4 red (702 s).** The four other pasts (kin, vow, rival, heirloom) are green.
- **OP3, three times, `drive.debt`: one cause, and it is the test's.** Line by line it presses `who`, `look`, `go`; at that hour the row is `go_late` (wilkin_marta.json:89), so he never says yes (`{"heard": 1, "spoke": 1}`), and her page stays the boy's in the two rows after it. test_first_evening_hall:374, test_to_the_crag:21 and test_own_life_unasked:65 already ask `WilkinLine.is_late(...)`; the same here should do. So this run does not say yet whether the debt stands on her page once he has said yes: that was the fault on 13edd001.
- **OP8, new:** a journey begun without the creator: nobody of the walked town claims the debt (the list is empty, good), but `ValleyOpening.partner_key` still names `marta_quillfeather` where nobody (0) is asked for. Either somebody still holds Marta for his creditor, or the row is stricter than the game needs; not traced.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_martas_room | 76dd2bb5 | **FAIL** rc=1 | 138 | 6.2 | 0 |
| test_own_past | 76dd2bb5 | **FAIL** rc=4 | 704 | 5.2 | 0 |
| test_martas_room (presses_the_new_row) | 76dd2bb5 | pass | 159 | 6.2 | 0 |

**test_martas_room** @ 76dd2bb5 (rc=1, 138 s)
```
  [FAIL] MR4 :: in the village the same word and the same night -- [72057594037927937, ["scene:row:who", "scene:row:bed", "farewell"], ["scene:row:who", "scene:row:bed", "farewell"], 123, 116]
MARTAS ROOM: FAIL (7 checks, 1 failed)
```

**test_own_past** @ 76dd2bb5 (rc=4, 704 s)
```
  [FAIL] OP3 he has said that he goes -- { "heard": 1, "spoke": 1 }
  [FAIL] OP3 the row is on the page, and they do not begin with it -- [["scene:row:bed", "scene:row:go_late", "scene:row:no", "farewell"], "You\'re back. Sit down."]
  [FAIL] OP3 and their own page is there again -- ["scene:row:bed", "scene:row:go_late", "scene:row:no", "farewell"]
  [FAIL] OP8 and nobody of the walked town says he owes them too -- [[], "marta_quillfeather"]
== own past: 4 FAILED ==
```

test_martas_room (presses_the_new_row) @ 76dd2bb5, lines asked for:
```
  [PASS] MR6 :: at three in the afternoon she lets no room, at seven in the evening she does -- 901
  [PASS] MR1 :: her word about the room: price, hour, and a way back -- ["Marta Quillfeather |  | [1]–[9] choose · [Esc] leave | Leave | Hold up, stranger — I know that face. A hundred and twenty coppers you still owe on my slate from last winter, and I have not rubbed a mark off.\nMy cousin went to see the capital. He writes that he\'s nearly there. That was in spring.\nMarta hums tunelessly.\nUnder the eaves. 7 coppers, and I\'ll have you up at 07:00. Mind the third stair; it has opinions. | 1. About my slate. | 2. I\'ll take it (7 coppers, wake at 07:00) | 3. Not tonight | ", "Marta Quillfeather |  | [1]–[9] choose · [Esc] leave | My cousin went to see the capital. He writes that he\'s nearly there. That was in spring.\nMarta hums tunelessly.\nUnder the eaves. 7 coppers, and I\'ll have you up at 07:00. Mind the third stair; it has opinions.\nSuit yourself. It\'ll keep. | 1. About my slate. | 2. Heard any rumours? | 3. Tell me about someone. | 4. Tell me about yourself. | 5. Small talk. | 6. What do you make of the rulers here? | 7. How\'s trade? | 8. Have you a room for the night? | 9. (Charm) | (Bribe) | (Threaten) | Anyone need a hand? | Farewell. | "]
  [PASS] MR5 :: planted: a guest sells no room -- ["attitude:charm", "farewell"]
  [PASS] MR3 :: too light a purse: she says so -- Under the eaves, 7 copper. You've 6, love. Come back when your purse is heavier.
  [PASS] MR2 :: taken inside: he comes out at seven, the price paid once, and Marta watches her door -- [7.04085187676768, 130, 7, 123, "ask"]
       GT6 page after asking: ["scene:row:who", "scene:row:bed", "farewell"]
  [PASS] MR6 :: in the village by day she says from when -- Marta Quillfeather |  | [1]–[9] choose · [Esc] leave | I'm sorry. I look up every time that door goes, and it's never him.
       GT6 page after asking: ["flagon:room_take", "flagon:room_no"]
  [PASS] MR4 :: in the village the same word and the same night -- [72057594037927937, ["scene:row:who", "scene:row:bed", "farewell"], ["flagon:room_take", "flagon:room_no"], 123, 116]
```
