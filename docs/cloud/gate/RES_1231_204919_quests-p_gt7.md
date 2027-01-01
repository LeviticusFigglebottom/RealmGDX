# RES 1231_204919_quests-p_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 09:17 UTC. claude/prod-quests-p4 094956133. **Taken by GT7, 20:56 UTC: test_orientation_live, test_talk_scenes, test_first_evening_hall, test_first_look, test_own_past, test_z_first_hour, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 4 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_first_evening_hall: three runs.** The first came past the arrival's card (EH1 green, twice) and was killed for memory, no verdict. The second stopped at that very card: Enter was pressed 30 frames after it came, right after a hitch of 3278 ms, and it stayed open. So the stop comes and goes; a third run stands below.
**test_talk_scenes TS6 (7 rows):** on Marta's page stands this branch's own scene, `wilkin_marta` (rows who, bed, farewell), where the test expects its example scene. It looks like the two scenes compete for her page; the test may have to put the quest's scene aside first. Read from the answers, not tried.

Third run of test_first_evening_hall: green, 316 s. test_first_look, test_own_past and test_z_first_hour run on the branch's newer commit 7c55e52ce (1231_211704_quests-s); the table names the commit.
**test_first_look FL03 and FL04 on 7c55e52ce:** in this test's journey (the wizard's, seed 11, "market_craft") no start card came within 60 s, so nothing was there to answer. In the guided journey of test_first_evening_hall the card does come. All its other rows are green; the base run stands below. Whether an unguided journey should still be asked is for the lane to say; if not, the two rows are out of date.

test_z_first_hour was not run here: superseded by 1231_214550_quests-cc, where GT7 runs it on the branch's newest commit.

## Red
- `test_talk_scenes` rc 1, 123 s, 0 SCRIPT ERROR, peak 5902 MB, 1 beside at start
    - [FAIL] TS6 :: only the scene's rows on her page -- [["who", "bed", "farewell"], ["who", "bed", "farewell"], "You\'re back. Sit down."]
    - [FAIL] TS6 :: six rows: Leave stands at the edge -- [P: (521.0, 772.0), S: (61.0, 39.0)]
    - [FAIL] TS6 :: Escape leaves at once, and it goes on where it stood -- [true, "You\'re back. Sit down.", ["who", "bed", "farewell"]]
    - [FAIL] TS6 :: a click on Leave leaves --
    - [FAIL] TS6 :: a bed asked for and refused: the scene's rows again, the bed among them -- [["who", "bed", "farewell"], "", ["who", "bed", "farewell"]]
    - [FAIL] TS6 :: her story gone in mid-talk: the usual menu -- ["who", "bed", "farewell"]
    - [FAIL] TS6 :: after the end: her last word, and the usual menu -- { "npc": 72057594037927937, "player": 72057594037927955, "speaker": "Marta Quillfeather", "lines": [], "menu": [{ "id": "scene:row:who", "label": "Who is Wilkin?" }, { "id": "scene:row:bed", "label": "I need a bed." }, { "id": "farewell", "label": "Goodbye." }], "closed": false, "outcome": "", "scene": "wilkin_marta" }
    - [FAIL] TS7 :: spoken to where he stands; his last word is read; then he is no candidate -- [{ "key": "boy", "name": "Wilkin", "pos": (2.532912, 3.259167, 6.147927), "role": "", "age": "adult", "activity": "", "placed": true, "reach": 2.8, "distance_m": 2.00000023841858 }, { "npc": -193487504, "player": 72057594037927955, "speaker": "Wilkin", "lines": [{ "who": -193487504, "text": "Yes?", "kind": "scene" }], "menu": [
    - [FAIL] TS9 :: the mouse leaves; after the end: her usual menu, the bed in it -- [false, ["scene:keep:past", "flagon:room", "farewell"]]
    - TALK SCENES: FAIL (30 checks, 9 failed)
    - base fab4e31a8: still to run
- `test_first_evening_hall` rc -9 (killed, memory?), 179 s, 0 SCRIPT ERROR, peak 4843 MB, 1 beside at start
    - no FAIL line; last lines:
    - PASS EH1 by W through the open door into the hall, in the same valley -- ["Get a bed for the night at the Sunken Flagon.", "keys", "keys", ""]
    - PASS EH1 the arrival is counted -- ["flagon", "Get a bed for the night at the Sunken Flagon."]
    -     TOAST [d1 15:22 +22m] Journey saved.
    - region settlement hamlet_1 "Draunbrook" at (280, -520): fish, green round well_square, 28 buildings, clanfolk, mixed_forest
    - region settlement hamlet_2 "Ithenholt" at (140, 560): trade, street round market, 29 buildings, clanfolk, witchwood
    - region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 114 buildings, clanfolk, mixed_forest
- `test_first_evening_hall` rc 1, 141 s, 0 SCRIPT ERROR, peak 4756 MB, 1 beside at start
    - FAIL STOP the driver waits for: the arrival's card to close -- ["", "", "", (3.55, 3.259167, 7.87), "flagon"]
- `test_first_evening_hall` rc 0, 316 s, 0 SCRIPT ERROR, peak 5256 MB, 2 beside at start **green this time**
    - base fab4e31a8: still to run
- `test_first_look` rc 1, 193 s, 0 SCRIPT ERROR, peak 4951 MB, 1 beside at start
    - [FAIL] [FL03] the start choice has the screen to itself -- card during the settle=false asking=false
    - [FAIL] [FL04] the second key answers -- asking=false input=true pending=false
    - base fab4e31a8: green 153 s
- `test_own_past` rc 7, 589 s, 0 SCRIPT ERROR, peak 4960 MB, 1 beside at start
    - [FAIL] OP3 he has said that he goes -- { "heard": 1, "spoke": 1 }
    - [FAIL] OP3 the row is on the page, and they do not begin with it -- [["scene:row:bed", "scene:row:go_late", "scene:row:no", "farewell"], "You\'re back. Sit down."]
    - [FAIL] OP3 and their own page is there again -- ["scene:row:bed", "scene:row:go_late", "scene:row:no", "farewell"]
    - [FAIL] OP4 it is over, and 30 coppers changed hands -- [{ "caller": "Dain Holloway", "day": 916, "key": "dain_copper", "kind": "rival", "op": -35, "own": true, "pid": "0", "quiet": 1319970, "role": "", "sid": "216172782113783809", "start": 916, "state": "taken", "step": 1, "sum": 0, "v": 1, "world": "" }, 150, 150]
    - [FAIL] OP4 the row is gone -- ["scene:keep:past", "topic:rumours", "matters:claim", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:prices", "topic:reasons", "topic:town", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "rumours:map", "rumours:tales", "rumours:other_side", "teach:roguery", "farewell"]
    - [FAIL] OP5 an errand is a kindness -- []
    - [FAIL] OP8 and nobody of the walked town says he owes them too -- [[], "marta_quillfeather"]
    - == own past: 7 FAILED ==
    - base fab4e31a8: still to run

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_orientation_live | 094956133 | pass | 276 | 4.9 | 0 |
| test_every_script_loads | 094956133 | pass | 131 | 3.3 | 0 |
