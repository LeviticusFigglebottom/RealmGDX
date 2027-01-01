# Result 0101_004159_people-join2-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-people-p4-join @ 81029ceb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 1

**Taken by GT9, 00:44 UTC: test_talk_scenes, test_first_evening_hall, test_orientation_live, test_to_the_crag, test_hurt_on_the_way, test_talk_menu, test_talk_stakes, test_talk_stays.** What is not named here is free.

**test_orientation_live: 27 of 27 rows green, red only for one SCRIPT ERROR that GT3 has explained** (RES_1231_233507_quests-ss_gt3): howe_keeper.gd comes with the dungeons branch and is not in this join, so `OrientationLine._keeper()` is null in valley_fireside.gd:80. No fault in play; the OL11 row "not the buyer's" compares nothing until DUNGEONS is joined.

**test_talk_stakes TS2 is new with the join** (green on 7aeca291 and c91375b2, the menu alone). Asked for a bed while her worry about Wilkin stands open, Marta names the price, but the page keeps QUESTS' three rows (who is Wilkin, I need a bed, goodbye): neither "take it" nor the row to talk the price down (`stake:bed`) is there. test_first_evening_hall gets its bed on the same commit, so the bed can be had by "I need a bed". Whether the haggling can still be reached from there in the game I have not looked at: if not, the stake is lost for the first evening; if so, the test's setup should go by that row or finish her scene first.

**test_talk_menu: every row of the game is green; red are two planted ones, MU10.** With the page rule switched off on purpose the suite finds nothing wrong on its page: the page it stands on is now QUESTS' scene (accept, refuse, why, goodbye), which is short by itself. The planted half needs a talk outside the first line to bite again.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_scenes | 81029ceb | pass | 126 | 6.2 | 0 |
| test_first_evening_hall | 81029ceb | pass | 309 | 5.5 | 0 |
| test_orientation_live | 81029ceb | **FAIL** rc=99 | 267 | 5.1 | 1 |
| test_to_the_crag | 81029ceb | pass | 245 | 5.6 | 0 |
| test_hurt_on_the_way | 81029ceb | pass | 152 | 4.9 | 0 |
| test_talk_menu | 81029ceb | **FAIL** rc=1 | 419 | 5.8 | 0 |
| test_talk_stakes | 81029ceb | **FAIL** rc=1 | 102 | 4.8 | 0 |
| test_talk_stays | 81029ceb | pass | 198 | 5.6 | 0 |

**test_orientation_live** @ 81029ceb (rc=99, 267 s)
```
SCRIPT ERROR: Cannot call method 'get_script_constant_map' on a null value.
```

**test_talk_menu** @ 81029ceb (rc=1, 419 s)
```
  [FAIL] MU10 :: planted: no rule, and MU1 and MU3 are red -- []
  [FAIL] MU10 :: planted: a question answered stands there again -- ["scene:row:accept", "scene:row:refuse", "scene:row:why", "farewell"]
TALK MENU: FAIL (39 checks, 2 failed; 116 talks, 1213 pages, 6 rows at most)
SUMMARY 0/0
```

**test_talk_stakes** @ 81029ceb (rc=1, 102 s)
```
  [FAIL] TS2 :: setup: she lets a room -- [["Under the eaves. 7 copper, and I\'ll have you up at 07:00. Mind the third stair; it has opinions."], [{ "id": "scene:row:who", "label": "Who is Wilkin?" }, { "id": "scene:row:bed", "label": "I need a bed." }, { "id": "farewell", "label": "Goodbye." }]]
TALK STAKES: FAIL (16 checks, 1 failed)
```
