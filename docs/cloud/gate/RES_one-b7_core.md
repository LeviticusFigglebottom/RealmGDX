# RES one-b7_core
- **FINAL**, GT7, 2026-12-25 21:49 UTC. **Closed 13:12 UTC: batch 9 has a request of its own for the whole core list (1225_111441_z-b9-core); what had no run here goes there.** claude/cloud-z-batch9 **6535d6f39** since 08:33 UTC, 63154ca6c since 06:33, dca0b2f01 since 05:45 (batch 7 b94740585 before it; every row says its commit). claude/pc-country-b7 **b94740585** (batch 7, taken by the lead; nobody asked, this fills the gaps between requests by the brief's rule for an empty queue). Its core profile has 855 suites; seen.py calls 843 of 855 RUN: 192 have no green row on any commit it knows, 123 changed themselves since, 528 only stand behind new libraries or other causes. **Only the first two kinds run here, 315 suites, the never green first;** the others wait for a sha that is named final. Rows are free for any runner from the bottom, if named.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **60 green, 29 red.** SCRIPT ERROR lines: 27. Orphan or leak lines: 52 suites.

- **For DG and Z: `test_dg_country_build_e2e` was red once on batch 7 (the first house at (258, 30, -376) did not go up whole, all else followed) and green the second time: 1 of 2, not a steady fault. `test_dg_hold_e2e` is red on batch 7, green on DG's own trees;** hold: besides two rows of milliseconds, a shot in the pit does not stop in its wall or floor (HO1), the passage under whole turf (HO5) and the horse in the shallow trench (HO2). It runs again alone.
- `test_dg_alive_fire_e2e` COST is milliseconds with two games beside; it runs again alone.
- **The camp (`test_camp_mod_e2e` K4, `test_camp_days_e2e` "planted", `test_camp_pay_e2e` P6)**: T has these mended in ade0b6197, which batch 7 does not hold; it comes with `claude/cloud-t-join`.
- `test_db_barrow_e2e` BE1: he walks by keys to Hollowbone Barrow's mouth and is stuck 73 m short; the prompt does come up in the end.
- `test_dg_bot_e2e`, `test_dg_earth_e2e` were killed for memory (4.8 GB each, three beside each other), no verdict; they run again.
- `test_dg_perils_dead_e2e` WHO: the dead one at the door is "Lamwin Tedrics", the one missing from the roll "Aga Tedrics": two of one house, the wrong name on one side; SAVED follows from it. COST (also in perils_beasts) is milliseconds beside other games.
- The camp on batch 9: `test_camp_mod_e2e` and `test_camp_days_e2e` green; **`test_camp_pay_e2e` P6 stays red:** F1's page does not open, and a line of the camp names coin ("A copper says that crow goes first.").
- **`test_inn_key_as_told` (dca0b2f01; killed for memory at 298 s, no verdict yet): the net under the inn's bodies caught the player 79 times**, "sunk 0.25 m into solid voxels" and put back at (-8.12, 3.05, 3.38), from the first place the test sets him on, (-2.22, 3.05, 1.98). Whether the test sets him down inside the floor or the inn's floor is wrong there, was not looked at; it runs again.
- `test_envoys` EMBASSY: in 614 days no neighbour's court turned to him (wanted within two and a half years); red on the switch's list too.
- `test_enlist_frontier`, `test_key_as_told_country` were killed for memory and run again.
- **For PR and Z: `test_kin_greets`, its parts 2 to 5, `_refused`, `_ruler` and `_servant`, all eight red alike on dca0b2f01 and 63154ca6c.** Whoever knows him from his past comes on the first evening and stands there, but at 1.6 m, looked at, **no prompt comes up** ("not heard: caller (3.28, 3.25, 9.97), prompt '', player (3.28, 3.25, 8.37)"), so nobody can be heard: KG02 and KG03 fail in every origin tried. The SCRIPT ERROR is the test's (`_card_text`, line 88, reads a card that never opened). The test itself is of 23 December. Whether the prompt is withheld by one of the batch's joins, or its place is taken, was not looked at.
- For X (63154ca6c): **`test_life_house_inside` HI0:** three houses, one in each hamlet (b24 of Halafell, b12 of Belunford, b9 of Beliawyn), have no inside with bed, chest and hearth. **`test_life_lines` LN1:** 105 of 856 sentences come from two or more mouths in one afternoon, under one in ten wanted.
- **For PR: `test_news_has_words` NW2** (63154ca6c): "a caravan lost is told as one": the words are there ("a line of wheel marks on Belorgard that goes off into the trees and doesn't come out"), but in the town where it is told they read "on Belorgard", "at Belorgard".
- For N: `test_n_city_e2e` CE6 (63154ca6c): saved and loaded in the city at eight, "same false" (day 2002 both, 240 out of doors a week later). Z names a cure of CE6 in 6535d6f39; GT8 has it there.

## Red
- `test_camp_mod_e2e` [b9474058] rc 1, 242 s, 0 SCRIPT ERROR, peak 3681 MB, 2 beside at start
    - CHECK FAIL K4: flint for a hide, hides for a third blade, three blades for a string of shells [{ "ok": false, "at": "choice barter:7", "ids": ["barter:0 (shut)", "barter:1", "barter:2", "barter:3 (shut)", "barter:4 (shut)", "barter:7 (shut)"] }, "[@interact] Barter with Ama Two-Rivers", (-25.77886, 2.508866, 30.94127)]
    - CHECK FAIL K4: the pack's good is in the player's hands
    - TEST camp_mod_e2e FAIL (28 checks, 2 failed)
- `test_camp_mod_e2e` [dca0b2f0] rc 0, 252 s, 0 SCRIPT ERROR, peak 3712 MB, 0 beside at start **green this time**
- `test_camp_days_e2e` [b9474058] rc 1, 665 s, 0 SCRIPT ERROR, peak 3944 MB, 2 beside at start
    - CHECK FAIL planted: the same said by another on that day is found
    - TEST camp_days_e2e FAIL (88 checks, 1 failed)
- `test_camp_days_e2e` [dca0b2f0] rc 0, 697 s, 0 SCRIPT ERROR, peak 4015 MB, 1 beside at start **green this time**
- `test_camp_pay_e2e` [b9474058] rc 1, 384 s, 0 SCRIPT ERROR, peak 3903 MB, 2 beside at start
    - CHECK FAIL P6: and every one shuts
    - CHECK FAIL P6: a page opens with F1
    - CHECK FAIL P6: and every one shuts
    - CHECK FAIL P6: of 679 lines that may be called across the camp none names coin, drawn or not { "A copper says that crow goes first.": "copper" }
    - CHECK FAIL planted: one coin word put back among them is found
    - TEST camp_pay_e2e FAIL (57 checks, 5 failed)
- `test_camp_pay_e2e` [dca0b2f0] rc 1, 413 s, 0 SCRIPT ERROR, peak 3971 MB, 2 beside at start
    - CHECK FAIL P6: and every one shuts
    - CHECK FAIL P6: a page opens with F1
    - CHECK FAIL P6: and every one shuts
    - CHECK FAIL P6: of 679 lines that may be called across the camp none names coin, drawn or not { "A copper says that crow goes first.": "copper" }
    - CHECK FAIL planted: one coin word put back among them is found
    - TEST camp_pay_e2e FAIL (57 checks, 5 failed)
- `test_db_barrow_e2e` [b9474058] rc 1, 304 s, 0 SCRIPT ERROR, peak 4488 MB, 2 beside at start
    - [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys+step(stuck 73m short), keys
    - SUMMARY: 10/11 PASS, 1 FAIL
- `test_dg_alive_fire_e2e` [b9474058] rc 1, 760 s, 0 SCRIPT ERROR, peak 5283 MB, 2 beside at start
    - [FAIL] COST :: looking after the pieces costs the main thread under 2 ms a step, the step in which one goes under 4, and letting the cold house go, once, under 8 (holds false, with the fault false) -- 4183 us, 3416 us, 2750 us
- `test_dg_bot_e2e` [b9474058] rc -9 (killed, memory?), 308 s, 0 SCRIPT ERROR, peak 4772 MB, 1 beside at start
    - no FAIL line; last lines:
    - region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 132 buildings, clanfolk, mixed_forest
    -   [PASS] ORE :: a pick of the foreman's, in hand by the key; fault caught -- You take the pick in hand.
    -   a seam at (-11, 42, -635), 1 cells down, 23 m from the quarry
    -   [PASS] ORE :: from ore to ore he digs a measure of iron out of the ground; fault caught -- 4 ore cells, 41 blows, 12 cells dug, parts { "stone": 6, "red_ore": 0, "stained": 1 }; Red ore, and heavy. A measure of iron.
    -   [PASS] SOLD :: the buyer at the market cross pays for the ore; fault caught -- 13 copper; 'The buyer weighs it and counts out 13 for 1 Iron (13 each).'
    -   [PASS] HUT :: he has a mallet and a saw of the smith; fault caught
- `test_dg_country_build_e2e` [b9474058] rc 1, 354 s, 2 SCRIPT ERROR, peak 4823 MB, 2 beside at start
    - [FAIL] HOUSE :: a house goes up whole on the country's ground (holds false, with the fault false) -- (258.0, 30.19271, -376.0), 6 pieces
    - [FAIL] PLACE :: two houses and a hearth are no place (holds false, with the fault true) -- 0 houses
    - [FAIL] PLACE :: three houses and a hearth stand on the page (holds false, with the fault false) -- 0
    - [FAIL] PLACE :: E at the hearth opens its card and it asks for a name (holds false, with the fault false)
    - [FAIL] FOLK :: a household has come to live there (holds false, with the fault false) -- 0 people after 60 days
    - SCRIPT ERROR: Invalid access to property or key 'population' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'id' on a base object of type 'Dictionary'.
- `test_dg_country_build_e2e` [b9474058] rc 0, 263 s, 0 SCRIPT ERROR, peak 5336 MB, 1 beside at start **green this time**
- `test_dg_earth_e2e` [b9474058] rc -9 (killed, memory?), 386 s, 0 SCRIPT ERROR, peak 4879 MB, 1 beside at start
    - no FAIL line; last lines:
    -   (info) shoulder: marked (250, 11, 141), struck (250, 11, 141), busy true, last { "ok": true, "broken": true, "mat": "turf", "dug": { "turf": 1 }, "goods": {  }, "deed": &"" }
    -   (info) shoulder: marked (249, 10, 143), struck (249, 10, 143), busy true, last { "ok": true, "broken": true, "mat": "turf", "dug": { "turf": 1 }, "goods": {  }, "deed": &"" }
    -   (info) shoulder: marked (249, 10, 145), struck (249, 10, 145), busy true, last { "ok": true, "broken": true, "mat": "turf", "dug": { "turf": 1 }, "goods": {  }, "deed": &"" }
    -   [PASS] GROUND :: over the shoulder too the blow lands where the mark was -- 4 of 4
    -   [PASS] TOOL :: the key changes spade for pick
    -   [PASS] GOODS :: there is bare stone to work by the quarry -- (17.03074, -148.1955)
- `test_dg_hold_e2e` [b9474058] rc 6, 222 s, 0 SCRIPT ERROR, peak 4332 MB, 2 beside at start
    - [FAIL] HO4 :: opening eight plots and more holds the main thread shortly -- 21805 us; 12 plots, 4 were open before
    - [FAIL] HO4 :: two hundred strokes: each job taken and started in time -- 78 cells; median frame 0 us, 95 of 100 under 3816 us, longest 12807 us; a stroke itself 5636 us at most; a sum of about half a millisecond took up to 522 us; worker job 214 ms; { "copy": 165, "task": 6838, "plot": 44, "floor": 12768, "plants": 7 }
    - [FAIL] HO1 :: a shot in the pit stops in its wall -- at (-37.57238, 4.0, 56.73736), -0.25 m under the grass
    - [FAIL] HO1 :: one from above in its floor -- (-46.66174, 3.995188, 56.73736)
    - [FAIL] HO5 :: he stands in a passage under whole turf and is let be -- (0.03125, 3.250193, 0.03125) of (-40.76173, 2.8, 56.63736)
    - [FAIL] HO2 :: and she scrambles out of it -- 0.0 m on
- `test_dg_perils_beasts_e2e` [b9474058] rc 1, 350 s, 0 SCRIPT ERROR, peak 5502 MB, 1 beside at start
    - [FAIL] COST :: a raid's own frames stay under 4 ms (holds false, with the fault false) -- us at most: planned 1917, a body 32742, else 7925
- `test_dg_perils_dead_e2e` [b9474058] rc 1, 404 s, 0 SCRIPT ERROR, peak 5614 MB, 1 beside at start
    - [FAIL] WHO :: the one who lies there is the one missing, and the others have the names they had (holds false, with the fault false) -- 'Lamwin Tedrics'; missing ["Aga Tedrics"]; 6 lived there, 5 do
    - [FAIL] SAVED :: raiders, the dead one at the door and those who stand are all there again (holds false, with the fault false) -- 3 raiders, 1 settlers out, 5 people; 'Lamwin Tedrics' 1.3 m from a door
    - [FAIL] COST :: a raid's own frames stay under 4 ms (holds false, with the fault false) -- us at most: planned 4529, a body 59738, else 4975
- `test_enlist_frontier` [b9474058] rc -9 (killed, memory?), 329 s, 0 SCRIPT ERROR, peak 4668 MB, 2 beside at start
    - no FAIL line; last lines:
    - PASS [SERVE] SIGNED: on the roll as a footman, the bounty in the one purse  (purse 225 -> 255, the Colony of Bramoias, until day 4177)
    - region settlement hamlet_1 "Zaniamere" at (-560, 400): grain, green round green, 8 buildings, hearthfolk, blossom_vale
    - region settlement hamlet_2 "Bramegard" at (-200, -560): timber, street round timber_yard, 10 buildings, hearthfolk, pine_upland
    - region settlement hamlet_3 "Osaias" at (-480, -100): stone, cross round shrine_close, 7 buildings, hearthfolk, mixed_forest
    - PASS [SAVE] F5/F9 in service: the same term, realm, wages and roll  ({ "status": "serving", "realm_name": "the Colony of Bramoias", "late": false, "spoke": false, "call": { "army": 432345564227567639, "enemy": 0, "town": 216172782113783821,
    -     { "status": "serving", "realm_name": "the Colony of Bramoias", "late": false, "spoke": false, "call": { "army": 432345564227567639, "due": 6005880, "enemy": 0, "town": 216172782113783821 }, "called": { "432345564227567639|21617278211378
- `test_envoys` [b9474058] rc 1, 590 s, 0 SCRIPT ERROR, peak 4154 MB, 2 beside at start
    - FAIL [EMBASSY] within two years and a half a neighbour's court turns to him by itself  (after 614 days, wars 1)
- `test_inn_key_as_told` [dca0b2f0] rc -9 (killed, memory?), 298 s, 0 SCRIPT ERROR, peak 5768 MB, 2 beside at start
    - no FAIL line; last lines:
    -      GDScript backtrace (most recent call first):
    -          [0] _respawn (res://actors/player/fall_net.gd:132)
    -          [1] check (res://actors/player/fall_net.gd:106)
    -          [2] _guard_bodies (res://scenes/inn/inn_bubble.gd:539)
    -          [3] _physics_process (res://scenes/inn/inn_bubble.gd:365)
    - InnEvening: FALL-THROUGH caught #79: actor 72057594037927946 at (14.25, 3.31, 14.96) sunk 0.25 m into solid voxels; respawned at (-8.12, 3.05, 3.38)
- `test_key_as_told_country` [dca0b2f0] rc -9 (killed, memory?), 361 s, 0 SCRIPT ERROR, peak 4756 MB, 2 beside at start
    - no FAIL line; last lines:
    -   [PASS] [KC1] 52 places, nests and lookouts have words  [without: []]
    - ValleyWorld arrival: Actor1001 held at (-317.95, 25.05, -592.97) until the ground there is live
    - ValleyWorld arrival: Actor1001 set down at (-317.95, 25.05, -592.97) after 3.2 s
    - ValleyWorld arrival: Actor1001 held at (472.10, 32.05, 499.75) until the ground there is live
    - ValleyWorld arrival: Actor1001 set down at (472.10, 32.05, 499.75) after 9.0 s
    - ValleyWorld arrival: Actor1001 held at (-773.75, 46.05, -180.00) until the ground there is live
- `test_kin_greets` [dca0b2f0] rc 1, 351 s, 3 SCRIPT ERROR, peak 4452 MB, 2 beside at start
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 11 history_forged: his name, the tie, the same person ["Osric Redbrook", "mentor", "Yvain of Halilwyn", "Yvain of Halilwyn", true, ""]
    - CHECK FAIL KG03 seed 11 history_forged: the want is met [false, "", "due", 0, 15, 0, 35]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 11 market_craft: his name, the tie, the same person ["Aldwin Wainwright", "debt_owed", "Aldric of Elilmar", "Aldric of Elilmar", true, ""]
    - CHECK FAIL KG03 seed 11 market_craft: the want is met [true, "", "due", 0, -24, 0, -15]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 11 culture_kin: his name, the tie, the same person ["Rowan of the Ford", "kin", "Yvain of Halilwyn", "Yvain of Halilwyn", true, ""]
    - CHECK FAIL KG03 seed 11 culture_kin: the want is met [false, "", "due", 0, 20, 0, 45]
    - TEST kin_greets_1 FAIL (12 checks, 6 failed)
- `test_kin_greets_2` [dca0b2f0] rc 1, 382 s, 3 SCRIPT ERROR, peak 4571 MB, 2 beside at start
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 11 local_calling: his name, the tie, the same person ["Gareth Wainwright", "rival", "Thora of Coramund", "Thora of Coramund", true, ""]
    - CHECK FAIL KG03 seed 11 local_calling: the want is met [false, "", "due", 0, 30, 0, -35]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 11 adopt_notable: his name, the tie, the same person ["Ivo of Zanebrook", "tally", "Aldric of Elilmar", "Maud of Nororias", true, ""]
    - CHECK FAIL KG03 seed 11 adopt_notable: the want is met [true, "", "due", 0, -14, 0, 0]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 23 history_forged: his name, the tie, the same person ["Decimus Vesper", "mentor", "Isolde of Draenfell", "Isolde of Draenfell", true, ""]
    - CHECK FAIL KG03 seed 23 history_forged: the want is met [false, "", "due", 0, 15, 0, 35]
    - TEST kin_greets_2 FAIL (12 checks, 6 failed)
- `test_kin_greets_3` [63154ca6] rc 1, 458 s, 3 SCRIPT ERROR, peak 4498 MB, 1 beside at start
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 23 market_craft: his name, the tie, the same person ["Cassian Marcellus", "debt_owed", "Juta of Torormund", "Juta of Torormund", true, ""]
    - CHECK FAIL KG03 seed 23 market_craft: the want is met [true, "", "due", 0, -24, 0, -15]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 23 culture_kin: his name, the tie, the same person ["Flavia Vesper", "kin", "Isolde of Draenfell", "Isolde of Draenfell", true, ""]
    - CHECK FAIL KG03 seed 23 culture_kin: the want is met [false, "", "due", 0, 20, 0, 45]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 23 local_calling: his name, the tie, the same person ["Aurelia Aurelian", "rival", "Thora of Variamere", "Thora of Variamere", true, ""]
    - CHECK FAIL KG03 seed 23 local_calling: the want is met [false, "", "due", 0, 30, 0, -35]
    - TEST kin_greets_3 FAIL (12 checks, 6 failed)
- `test_kin_greets_4` [63154ca6] rc 1, 466 s, 3 SCRIPT ERROR, peak 4497 MB, 2 beside at start
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 23 adopt_notable: his name, the tie, the same person ["Isolde of Belamere", "tally", "Isolde of Keludor", "Ivo of Evamere", true, ""]
    - CHECK FAIL KG03 seed 23 adopt_notable: the want is met [true, "", "due", 0, -14, 0, 0]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 5 history_forged: his name, the tie, the same person ["Cuthbert Redbrook", "mentor", "Njal of Keluford", "Njal of Keluford", true, ""]
    - CHECK FAIL KG03 seed 5 history_forged: the want is met [false, "", "due", 0, 15, 0, 35]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 5 market_craft: his name, the tie, the same person ["Edith Tanner", "debt_owed", "Jory of Halarstead", "Jory of Halarstead", true, ""]
    - CHECK FAIL KG03 seed 5 market_craft: the want is met [true, "", "due", 0, -24, 0, -15]
    - TEST kin_greets_4 FAIL (12 checks, 6 failed)
- `test_kin_greets_5` [63154ca6] rc 1, 492 s, 3 SCRIPT ERROR, peak 4566 MB, 1 beside at start
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 5 culture_kin: his name, the tie, the same person ["Osric Redbrook", "kin", "Njal of Keluford", "Njal of Keluford", true, ""]
    - CHECK FAIL KG03 seed 5 culture_kin: the want is met [false, "", "due", 0, 20, 0, 45]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 5 local_calling: his name, the tie, the same person ["Wulfric Redbrook", "rival", "Jory of Halarstead", "Jory of Halarstead", true, ""]
    - CHECK FAIL KG03 seed 5 local_calling: the want is met [false, "", "due", 0, 30, 0, -35]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 seed 5 adopt_notable: his name, the tie, the same person ["Njal of Keluford", "tally", "Jory of Halarstead", "Maud of Kelomere", true, ""]
    - CHECK FAIL KG03 seed 5 adopt_notable: the want is met [true, "", "due", 0, -14, 0, 0]
    - TEST kin_greets_5 FAIL (12 checks, 6 failed)
- `test_kin_greets_refused` [63154ca6] rc 1, 522 s, 2 SCRIPT ERROR, peak 4533 MB, 2 beside at start
    - CHECK FAIL KG04 it can be refused ["", { "v": 1, "sid": "216172782113783817", "kind": "kin", "pid": "72057594037928000", "key": "", "caller": "Yvain of Halilwyn", "role": "scholar", "op": 45, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170 }, 0]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG04 the next evening it is remembered, and can be made good [false, "", [], { "v": 1, "sid": "216172782113783817", "kind": "kin", "pid": "72057594037928000", "key": "", "caller": "Yvain of Halilwyn", "role": "scholar", "op": 45, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170 }]
    - CHECK FAIL KG05 finished after the load { "caller": "Yvain of Halilwyn", "day": 1996, "key": "", "kind": "kin", "op": 45, "pid": "72057594037928000", "quiet": 2875170, "role": "scholar", "sid": "216172782113783817", "start": 1996, "state": "due", "step": 0, "v": 1 }
    - CHECK FAIL KG06 a word given has a goal line ["Find work in town: the notice board by the market cross, or ask at the Flagon.", ""]
    - CHECK FAIL KG07 an older save plays on without it [0.07005466666665, {  }]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG09 where the history knows nobody, a townsman of the walked town stands in [0.05947199999998, "", { "v": 1, "sid": "216172782113783817", "kind": "debt_owed", "pid": "0", "key": "marta_quillfeather", "caller": "Marta Quillfeather", "role": "", "op": -15, "state": "due", "step": 0, "start": 1997, "day": 1997, "quiet": 2876733 }]
    - TEST kin_greets_refused FAIL (9 checks, 6 failed)
- `test_kin_greets_servant` [63154ca6] rc 1, 529 s, 4 SCRIPT ERROR, peak 4613 MB, 2 beside at start
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 servant seed 11: his name, the tie, the same person ["Thora of Coramund", "tally", "Aldric of Elilmar", "Maud of Nororias", true, ""]
    - CHECK FAIL KG03 servant seed 11: the want is met [true, "", "due", 0, -14, 0, 0]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 servant seed 23: his name, the tie, the same person ["Hamon of Zanunwick", "tally", "Isolde of Ashorwyn", "Maud of Zanilwick", true, ""]
    - CHECK FAIL KG03 servant seed 23: the want is met [true, "", "due", 0, -14, 0, 0]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 servant seed 5: his name, the tie, the same person ["Corwin of Wililias", "tally", "Njal of Alenmar", "Ivo of Kelendor", true, ""]
    - CHECK FAIL KG03 servant seed 5: the want is met [true, "", "due", 0, -14, 0, 0]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 guided seed 11: his name, the tie, the same person ["Osric Redbrook", "mentor", "Yvain of Halilwyn", "Yvain of Halilwyn", true, ""]
    - CHECK FAIL KG03 guided seed 11: the want is met [false, "", "due", 0, 15, 0, 35]
    - TEST kin_greets_servant FAIL (12 checks, 8 failed)
- `test_kin_greets_ruler` [63154ca6] rc 1, 712 s, 4 SCRIPT ERROR, peak 4686 MB, 2 beside at start
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 ruler seed 11: his name, the tie, the same person ["Odo of Selothas", "counsel", "Corwin of Fenorwyn", "Corwin of Fenorwyn", true, ""]
    - CHECK FAIL KG03 ruler seed 11: the want is met [false, "", "due", 0, 0, 0, 20]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 ruler seed 23: his name, the tie, the same person ["Ivo of Pellaeholt", "counsel", "Sigurd of Galemund", "Sigurd of Galemund", true, ""]
    - CHECK FAIL KG03 ruler seed 23: the want is met [false, "", "due", 0, 0, 0, 20]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 ruler seed 5: his name, the tie, the same person ["Emeric of Noromund", "counsel", "Godric of Gwyniawyn", "Godric of Gwyniawyn", true, ""]
    - CHECK FAIL KG03 ruler seed 5: the want is met [false, "", "due", 0, 0, 0, 20]
    - SCRIPT ERROR: Cannot call method 'find_children' on a null value.
    - CHECK FAIL KG02 the compass, seed 11: his name, the tie, the same person ["Osric Redbrook", "heirloom", "Aldric of Elilmar", "Aldric of Elilmar", true, ""]
    - CHECK FAIL KG03 the compass, seed 11: the want is met [true, "", "due", 0, -18, 0, 0]
    - CHECK FAIL KG03 the compass is in his pack
    - TEST kin_greets_ruler FAIL (13 checks, 9 failed)
- `test_life_dungeon_defeat` [63154ca6] rc -9 (killed, memory?), 189 s, 0 SCRIPT ERROR, peak 4135 MB, 2 beside at start
    - no FAIL line; last lines:
    - Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
    - region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 25 buildings, fenfolk, lakeland
    - region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
    - region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
- `test_life_house_inside` [63154ca6] rc 1, 227 s, 0 SCRIPT ERROR, peak 3948 MB, 2 beside at start
    - FAIL HI0 New Journey boots; each house has an inside with a bed, a chest and a hearth  [without: ["s216172782113783831:settlement_hamlet_1_b24", "s216172782113783847:settlement_hamlet_2_b12", "s216172782113783836:settlement_hamlet_3_b9"]]
- `test_life_lines` [63154ca6] rc 1, 230 s, 0 SCRIPT ERROR, peak 4470 MB, 2 beside at start
    - FAIL LN1 one afternoon, everybody asked: under one sentence in ten from two or more mouths  [105 of 856]
- `test_life_sentence` [63154ca6] rc -9 (killed, memory?), 287 s, 0 SCRIPT ERROR, peak 4544 MB, 2 beside at start
    - no FAIL line; last lines:
    - PASS BOOT New Journey boots the valley
    -   night 1996: theft by Broker Dain Holloway
    - PASS LS1a he has a seat on the bench, and a thief is met  [true]
    - PASS LS1 the watch comes and takes them by the arm; held until the bench opens, the case on its docket  [You shout for the watch. Watchman Jory Wick comes at a run. | led | { "id": 3, "day": 1997, "accused": 72057594037927941, "name": "Brok
    - PASS LS7 a theft nobody told of is no case; told of, it is one
    - PASS LS1b led to the lock-up on their own feet  [62 m, then 0.0 m]
- `test_news_has_words` [63154ca6] rc 1, 60 s, 0 SCRIPT ERROR, peak 3066 MB, 2 beside at start
    - CHECK FAIL NW2 a caravan lost is told as one ["There\'s a line of wheel marks on Belorgard that goes off into the trees and doesn\'t come out. Mark my words, there\'s more to it.", "Someone says the wagons never came through at Belorgard. The men on the crag had them, everybody says so."]
    - TEST news_has_words FAIL (5 checks, 1 failed)
- `test_n_city_e2e` [63154ca6] rc 1, 1123 s, 0 SCRIPT ERROR, peak 4929 MB, 2 beside at start
    - [FAIL] CE6 :: saved and loaded in the city at eight in the evening: the same day for everybody; a week on it is awake -- same false, day 2002 and 2002, 240 out of doors a week later at eleven

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| lint_player_singleton | b94740585 | pass | 2 | 0.0 | 0 |
| test_barrow_by_world | b94740585 | pass | 72 | 3.4 | 0 |
| test_any_sword | b94740585 | pass | 345 | 4.6 | yes |
| test_card_first_focus | b94740585 | pass | 48 | 3.0 | 0 |
| test_config_live_combat_valley | b94740585 | pass | 50 | 2.8 | 0 |
| test_config_live_fire | b94740585 | pass | 50 | 3.0 | 0 |
| test_days_pass | b94740585 | pass | 44 | 3.0 | 0 |
| test_db_archer | b94740585 | pass | 103 | 3.4 | 0 |
| test_db_by_the_door | b94740585 | pass | 183 | 4.0 | 0 |
| test_db_history | b94740585 | pass | 62 | 2.9 | 0 |
| test_db_pool_exit | b94740585 | pass | 48 | 3.0 | 0 |
| test_db_barrow_traps_e2e | b94740585 | pass | 326 | 4.7 | yes |
| test_delve_settings | b94740585 | pass | 40 | 2.9 | 0 |
| test_dg_alive_raid_e2e | b94740585 | pass | 370 | 5.4 | yes |
| test_db_posts | b94740585 | pass | 766 | 3.8 | 0 |
| test_dg_bodies_a | b94740585 | pass | 203 | 3.1 | 0 |
| test_dg_alive_walls_e2e | b94740585 | pass | 258 | 5.0 | yes |
| test_dg_bodies_b | b94740585 | pass | 314 | 3.1 | 0 |
| test_dg_cellar_e2e | b94740585 | pass | 318 | 4.7 | yes |
| test_dg_country_e2e | b94740585 | pass | 243 | 4.5 | yes |
| test_dg_hamlet_unit | b94740585 | pass | 48 | 3.0 | 0 |
| test_dg_hamlet_e2e | b94740585 | pass | 459 | 4.9 | yes |
| test_dg_ore_e2e | b94740585 | pass | 482 | 4.8 | yes |
| test_dg_perils_fire_e2e | b94740585 | pass | 529 | 5.6 | yes |
| test_dg_two_slots_e2e | b94740585 | pass | 259 | 5.3 | yes |
| test_dg_ways_cell_e2e | b94740585 | pass | 288 | 4.4 | yes |
| test_dg_ways_ground_e2e | b94740585 | pass | 378 | 4.8 | yes |
| test_dg_ways_siege_e2e | b94740585 | pass | 269 | 5.0 | yes |
| test_dg_ways_unit | b94740585 | pass | 189 | 3.0 | 0 |
| test_earth_ground | b94740585 | pass | 40 | 3.0 | 0 |
| test_dg_works_e2e | b94740585 | pass | 271 | 5.4 | yes |
| test_every_card | b94740585 | pass | 608 | 4.2 | yes |
| test_homes_enter | dca0b2f01 | pass | 155 | 4.1 | yes |
| test_horse_ride | dca0b2f01 | pass | 48 | 3.0 | yes |
| test_homes_inside | dca0b2f01 | pass | 133 | 3.1 | 0 |
| test_horse_river | dca0b2f01 | pass | 155 | 4.4 | yes |
| test_interior_blueprints | dca0b2f01 | pass | 56 | 3.0 | 0 |
| test_known_land | 63154ca6c | pass | 2 | 0.0 | 0 |
| test_life_companion_falls | 63154ca6c | pass | 422 | 4.7 | yes |
| test_life_captive | 63154ca6c | pass | 473 | 4.5 | yes |
| test_life_births_deaths | 63154ca6c | pass | 652 | 4.6 | yes |
| test_life_curfew | 63154ca6c | pass | 492 | 4.6 | yes |
| test_life_lock_purse | 63154ca6c | pass | 385 | 4.6 | yes |
| test_life_stealth | 63154ca6c | pass | 358 | 4.6 | yes |
| test_life_permadeath | 63154ca6c | pass | 1026 | 5.6 | yes |
| test_main_thread_priority | 63154ca6c | pass | 2 | 0.0 | 0 |
| test_lives_rules | 63154ca6c | pass | 60 | 3.1 | 0 |
| test_mix_desk | 63154ca6c | pass | 50 | 3.1 | 0 |
| test_modkit_pack_e2e | 63154ca6c | pass | 111 | 3.1 | 0 |
| test_n_city_day | 63154ca6c | pass | 146 | 3.0 | 0 |
| test_n_hands_unit | 63154ca6c | pass | 44 | 3.0 | 0 |
| test_n_horse_unit | 63154ca6c | pass | 54 | 3.1 | 0 |
| test_living_den | 63154ca6c | pass | 389 | 4.4 | yes |
| test_n_tavern_unit | 63154ca6c | pass | 48 | 3.1 | 0 |
| test_n_waking_unit | 63154ca6c | pass | 64 | 3.1 | 0 |
| test_opening_habits | 63154ca6c | pass | 46 | 3.1 | 0 |
| test_pack_refs | 63154ca6c | pass | 61 | 3.2 | 0 |
| test_pack_swim_words | 63154ca6c | pass | 218 | 4.3 | yes |
| test_pad_layout_routes | 63154ca6c | pass | 58 | 3.1 | 0 |
| test_n_roles_count | 63154ca6c | pass | 698 | 3.1 | 0 |
