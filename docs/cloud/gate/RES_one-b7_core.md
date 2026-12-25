# RES one-b7_core
- **in work, 289 to go**, GT7, 2026-12-25 05:04 UTC. claude/pc-country-b7 **b94740585** (batch 7, taken by the lead; nobody asked, this fills the gaps between requests by the brief's rule for an empty queue). Its core profile has 855 suites; seen.py calls 843 of 855 RUN: 192 have no green row on any commit it knows, 123 changed themselves since, 528 only stand behind new libraries or other causes. **Only the first two kinds run here, 315 suites, the never green first;** the others wait for a sha that is named final. Rows are free for any runner from the bottom, if named.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **21 green, 7 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 12 suites.

## Red
- `test_camp_mod_e2e` rc 1, 242 s, 0 SCRIPT ERROR, peak 3681 MB, 2 beside at start
    - CHECK FAIL K4: flint for a hide, hides for a third blade, three blades for a string of shells [{ "ok": false, "at": "choice barter:7", "ids": ["barter:0 (shut)", "barter:1", "barter:2", "barter:3 (shut)", "barter:4 (shut)", "barter:7 (shut)"] }, "[@interact] Barter with Ama Two-Rivers", (-25.77886, 2.508866, 30.94127)]
    - CHECK FAIL K4: the pack's good is in the player's hands
    - TEST camp_mod_e2e FAIL (28 checks, 2 failed)
- `test_camp_days_e2e` rc 1, 665 s, 0 SCRIPT ERROR, peak 3944 MB, 2 beside at start
    - CHECK FAIL planted: the same said by another on that day is found
    - TEST camp_days_e2e FAIL (88 checks, 1 failed)
- `test_camp_pay_e2e` rc 1, 384 s, 0 SCRIPT ERROR, peak 3903 MB, 2 beside at start
    - CHECK FAIL P6: and every one shuts
    - CHECK FAIL P6: a page opens with F1
    - CHECK FAIL P6: and every one shuts
    - CHECK FAIL P6: of 679 lines that may be called across the camp none names coin, drawn or not { "A copper says that crow goes first.": "copper" }
    - CHECK FAIL planted: one coin word put back among them is found
    - TEST camp_pay_e2e FAIL (57 checks, 5 failed)
- `test_db_barrow_e2e` rc 1, 304 s, 0 SCRIPT ERROR, peak 4488 MB, 2 beside at start
    - [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys+step(stuck 73m short), keys
    - SUMMARY: 10/11 PASS, 1 FAIL
- `test_dg_alive_fire_e2e` rc 1, 760 s, 0 SCRIPT ERROR, peak 5283 MB, 2 beside at start
    - [FAIL] COST :: looking after the pieces costs the main thread under 2 ms a step, the step in which one goes under 4, and letting the cold house go, once, under 8 (holds false, with the fault false) -- 4183 us, 3416 us, 2750 us
- `test_dg_bot_e2e` rc -9 (killed, memory?), 308 s, 0 SCRIPT ERROR, peak 4772 MB, 1 beside at start
    - no FAIL line; last lines:
    - region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 132 buildings, clanfolk, mixed_forest
    -   [PASS] ORE :: a pick of the foreman's, in hand by the key; fault caught -- You take the pick in hand.
    -   a seam at (-11, 42, -635), 1 cells down, 23 m from the quarry
    -   [PASS] ORE :: from ore to ore he digs a measure of iron out of the ground; fault caught -- 4 ore cells, 41 blows, 12 cells dug, parts { "stone": 6, "red_ore": 0, "stained": 1 }; Red ore, and heavy. A measure of iron.
    -   [PASS] SOLD :: the buyer at the market cross pays for the ore; fault caught -- 13 copper; 'The buyer weighs it and counts out 13 for 1 Iron (13 each).'
    -   [PASS] HUT :: he has a mallet and a saw of the smith; fault caught
- `test_dg_country_build_e2e` rc 1, 354 s, 2 SCRIPT ERROR, peak 4823 MB, 2 beside at start
    - [FAIL] HOUSE :: a house goes up whole on the country's ground (holds false, with the fault false) -- (258.0, 30.19271, -376.0), 6 pieces
    - [FAIL] PLACE :: two houses and a hearth are no place (holds false, with the fault true) -- 0 houses
    - [FAIL] PLACE :: three houses and a hearth stand on the page (holds false, with the fault false) -- 0
    - [FAIL] PLACE :: E at the hearth opens its card and it asks for a name (holds false, with the fault false)
    - [FAIL] FOLK :: a household has come to live there (holds false, with the fault false) -- 0 people after 60 days
    - SCRIPT ERROR: Invalid access to property or key 'population' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'id' on a base object of type 'Dictionary'.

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
