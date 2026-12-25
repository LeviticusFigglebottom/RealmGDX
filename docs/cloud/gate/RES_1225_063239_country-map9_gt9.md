# Result 1225_063239_country-map9_gt9 (complete, by GT9)
- branch: claude/prod-ui-country-map @ d49463a6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 6; leak or orphan lines: 8

**Taken by GT9, 06:38 UTC: test_quest_where, test_kin_greets, test_merchant_shop, test_town_matter, test_town_three_days, test_town_home_journey, test_story_play_past.** What is not named here is free.

**test_town_three_days, red at its first row, TD0:** the New Journey comes up, but this seed's country has no village any more, and the suite wants one: Quenarbrook 169 buildings, Morowyn 71, Corathas 88. On 5ab585d8 it was green (GT4). **Batch 9 itself, dca0b2f0, is red in the same way (row "base"): not the map's.** For CT and Z: the suite should take a seed with a village, or ask for the smallest town there is.

**test_kin_greets, 6 of 12, with 3 SCRIPT ERRORs of the test (test_kin_greets.gd:88, `_card_text`, no card to read):** for each of the three he greets (history_forged, market_craft, culture_kin; seed 11) KG02 and KG03 are red: no card stands where the test reads one, so the want is never met. **Batch 9 itself, dca0b2f0, has all six rows and the three errors (row "base"): not the map's.** For PR: what he hears no longer opens a card where line 88 looks for it.

test_quest_where, test_merchant_shop, test_town_matter, test_town_home_journey and test_story_play_past are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_quest_where | d49463a6 | pass | 189 | 4.3 | 0 |
| test_kin_greets | d49463a6 | **FAIL** rc=1 | 279 | 4.7 | 3 |
| test_merchant_shop | d49463a6 | pass | 215 | 4.5 | 0 |
| test_town_matter | d49463a6 | pass | 40 | 3.1 | 0 |
| test_town_three_days | d49463a6 | **FAIL** rc=1 | 215 | 4.3 | 0 |
| test_town_home_journey | d49463a6 | pass | 279 | 4.8 | 0 |
| test_story_play_past | d49463a6 | pass | 776 | 4.8 | 0 |
| test_town_three_days (base) | dca0b2f0 | **FAIL** rc=1 | 205 | 4.3 | 0 |
| test_kin_greets (base) | dca0b2f0 | **FAIL** rc=1 | 279 | 4.7 | 3 |

**test_kin_greets** @ d49463a6 (rc=1, 279 s)
```
SCRIPT ERROR: Cannot call method 'find_children' on a null value.
CHECK FAIL KG02 seed 11 history_forged: his name, the tie, the same person ["Osric Redbrook", "mentor", "Yvain of Halilwyn", "Yvain of Halilwyn", true, ""]
CHECK FAIL KG03 seed 11 history_forged: the want is met [false, "", "due", 0, 15, 0, 35]
SCRIPT ERROR: Cannot call method 'find_children' on a null value.
CHECK FAIL KG02 seed 11 market_craft: his name, the tie, the same person ["Aldwin Wainwright", "debt_owed", "Aldric of Elilmar", "Aldric of Elilmar", true, ""]
CHECK FAIL KG03 seed 11 market_craft: the want is met [true, "", "due", 0, -24, 0, -15]
SCRIPT ERROR: Cannot call method 'find_children' on a null value.
CHECK FAIL KG02 seed 11 culture_kin: his name, the tie, the same person ["Rowan of the Ford", "kin", "Yvain of Halilwyn", "Yvain of Halilwyn", true, ""]
CHECK FAIL KG03 seed 11 culture_kin: the want is met [false, "", "due", 0, 20, 0, 45]
TEST kin_greets_1 FAIL (12 checks, 6 failed)
```

**test_town_three_days** @ d49463a6 (rc=1, 215 s)
```
FAIL TD0 New Journey boots with the country, and it has a village  [{ "new_game_button": true, "experience_button": true, "knob:world.generator": true, "knob:settlement.size_distribution": true, "begin_button": true, "ok": true }]
```

**test_town_three_days (base)** @ dca0b2f0 (rc=1, 205 s)
```
FAIL TD0 New Journey boots with the country, and it has a village  [{ "new_game_button": true, "experience_button": true, "knob:world.generator": true, "knob:settlement.size_distribution": true, "begin_button": true, "ok": true }]
```

**test_kin_greets (base)** @ dca0b2f0 (rc=1, 279 s)
```
SCRIPT ERROR: Cannot call method 'find_children' on a null value.
CHECK FAIL KG02 seed 11 history_forged: his name, the tie, the same person ["Osric Redbrook", "mentor", "Yvain of Halilwyn", "Yvain of Halilwyn", true, ""]
CHECK FAIL KG03 seed 11 history_forged: the want is met [false, "", "due", 0, 15, 0, 35]
SCRIPT ERROR: Cannot call method 'find_children' on a null value.
CHECK FAIL KG02 seed 11 market_craft: his name, the tie, the same person ["Aldwin Wainwright", "debt_owed", "Aldric of Elilmar", "Aldric of Elilmar", true, ""]
CHECK FAIL KG03 seed 11 market_craft: the want is met [true, "", "due", 0, -24, 0, -15]
SCRIPT ERROR: Cannot call method 'find_children' on a null value.
CHECK FAIL KG02 seed 11 culture_kin: his name, the tie, the same person ["Rowan of the Ford", "kin", "Yvain of Halilwyn", "Yvain of Halilwyn", true, ""]
CHECK FAIL KG03 seed 11 culture_kin: the want is met [false, "", "due", 0, 20, 0, 45]
TEST kin_greets_1 FAIL (12 checks, 6 failed)
```
