# Result 0101_140452_interface-brief1-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-p4 @ 53123c51; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT9, 14:16 UTC: test_every_script_loads, test_map_country, test_player_words, test_quest_pages, test_region_places, test_task_card_live, test_told_once.** What is not named here is free.

**test_player_words, three rows, none of them from this commit's work on the game:**
- **"only 12 of 11 gates reported": the test's own count.** Your new gate is the twelfth and is green; the number the suite expects still says 11.
- **PW1** (24 dungeon lords in the codex who "Carry" nothing) and **PW11** (the yard's card): as on 857cab10. MQ has both mended (2be46cbf on cloud-mq-reds); they go with the join.

**test_map_country: 78 of 79, CM25 alone.** Your new count says it too: both houses' roofs are (10, 10), the stand-in for a roof that was not found under `h["at"]`; round so small a spot every place is taken, a house or a road. The cause as I found it on 5d29774c, with the places one by one: RES_0101_134817_interface-pz1-p4_gt9. CM13 (the column) is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 53123c51 | pass | 177 | 3.7 | 0 |
| test_map_country | 53123c51 | **FAIL** rc=1 | 406 | 5.6 | 0 |
| test_player_words | 53123c51 | **FAIL** rc=1 | 175 | 4.7 | 0 |
| test_quest_pages | 53123c51 | pass | 46 | 3.2 | 0 |
| test_region_places | 53123c51 | pass | 257 | 5.5 | 0 |
| test_task_card_live | 53123c51 | pass | 163 | 5.0 | 0 |
| test_told_once | 53123c51 | pass | 492 | 5.7 | 0 |

**test_map_country** @ 53123c51 (rc=1, 406 s)
```
CHECK FAIL CM25: close over the town its houses of trade say what they are for, beside their roofs [0, [["General shop", (10.0, 10.0), (85.0, 20.0), { "off": 0, "taken": 4, "house": 3, "road": 1, "free": 0 }], ["Smithy", (10.0, 10.0), (46.0, 20.0), { "off": 0, "taken": 4, "house": 3, "road": 1, "free": 0 }]]]
TEST map_country FAIL (79 checks, 1 failed)
```

**test_player_words** @ 53123c51 (rc=1, 175 s)
```
  [FAIL] [PW11] the yard's card names Ser Aldric's hours -- 
  [FAIL] [PW1] every page of the codex in plain words -- 953 entries, 12 about the program left out, 0 words, 24 thin
  [FAIL] only 12 of 11 gates reported
```
