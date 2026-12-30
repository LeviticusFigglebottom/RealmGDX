# Result 1230_idle_z-r29-full_gt9 (complete, by GT9)
- branch: claude/cloud-z-r29 @ fe6863b6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **48 pass, 7 red, 0 to come**; SCRIPT ERROR lines: 318; leak or orphan lines: 4

**Nobody asked for this; any request goes before it.** On claude/cloud-z-r29 fe6863b680: first GT9's two new reds of the core round (test_db_bosses_e2e BE5, test_n_water_e2e: cured or not?), then of what the profile `full` has beyond `core` (420 suites, by the alphabet) **rows 276 to 318, which stood on nobody's page.** A red runs once more, then on 86ae59887d.

**Taken by GT9, 06:24 UTC:** test_db_bosses_e2e, test_n_water_e2e, test_rng, test_road_encounters_integrated, test_roadside, test_royal_apiaries_integrated, test_royal_armoury_integrated, test_royal_assize_integrated, test_royal_banquets_integrated, test_royal_icehouses_integrated, test_royal_menagerie_integrated, test_royal_mint_integrated, test_saddle_fight, test_said_gestures, test_saltworks_fishery_integrated, test_save_behind_play, test_save_long_war, test_save_memory, test_sculptor_foundry_integrated, test_settle_drain, test_settlement_animals, test_settlement_build, test_settlement_dress, test_settlement_looks, test_settlement_placement, test_settlement_places, test_settlement_planner, test_settlement_reasons, test_settlement_services, test_settlement_tiers, test_shipwreck_salvage_integrated, test_shipyards_armada_integrated, test_shoulder_attach, test_shoulder_closed, test_shut_leaf, test_siege_fortifications_integrated, test_siege_journey, test_signal_relay_integrated, test_site_dungeon_plan, test_site_dungeon_story, test_site_ladders, test_skirts, test_soles, test_soundscape_integrated, test_stables_falconry_integrated.

- **test_db_bosses_e2e BE5: NOT cured on fe6863b680.** Same row, same cause (valley_hud.gd `_toast_waits` cuts the newest line when four wait; proved in RES_1229_222413_lead-core_gt9; INBOX_LEAD row V58): after a boss falls the player is not told what he left. Not repeated here: red on every commit since 6cde8006, green on 86ae59887d.
- **test_soundscape_integrated, two rows red: the TEST's pin.** It counts 37 biomes; the game has 40, and all 40 have valid sound and day profiles ("40/37"). Cure: the number in the row, or count the table. OLD: 86ae59887d has the same two rows.
- **test_save_long_war LW1 and its 159 SCRIPT ERRORs: OLD, the TEST's.** On d7bfed25 of 25 December the same red with the same 159. LW1 asks for a save of more than 20 MB to try a large one; thirty days into a war it is 3.5 MB today, so the test no longer tries what it means to. The errors are its own `_diff` (test_save_long_war.gd:32), which compares a Dictionary with a number; `typeof(a) == typeof(b)` before the `==` ends them. The other four checks are green.
- **test_save_memory M5, 5 of 6: the planted row only.** One save kept decoded is 39.2 MB, less than what M2's limit lets through, so the plant no longer shows that M2 bites. The game's own rows are green. By reading the same cause as test_save_long_war: saves have become smaller. The limit of M2 can come down. OLD: 86ae59887d has the same row (38.4 MB).

**Also taken by GT9, 07:46 UTC: test_player_screens, test_stall_manned, test_ui_reskin**, the last three of the 420 that stood on nobody's page. With them the whole profile full is named.

**GT8: from the END of your list of 08:32 UTC, none begun by then, taken by GT9 at 08:41 UTC: test_two_rooms, test_two_players, test_two_journeys, test_two_countries.** Please leave them out; if one runs with you already, both rows count. The commit is fe6863b680 (yours 11fb704d).

**Given back, 09:39 UTC: test_two_countries, test_tree_switch, test_tree_stock (GT8's again).** test_two_countries had run 11 minutes here with no verdict; I stopped it for the owner's build.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_bosses_e2e | fe6863b6 | **FAIL** rc=1 | 345 | 5.5 | 0 |
| test_n_water_e2e | fe6863b6 | pass | 460 | 5.3 | 0 |
| test_rng | fe6863b6 | pass | 2 | 0.0 | 0 |
| test_road_encounters_integrated | fe6863b6 | pass | 96 | 3.3 | 0 |
| test_roadside | fe6863b6 | pass | 185 | 4.0 | 0 |
| test_royal_apiaries_integrated | fe6863b6 | pass | 88 | 3.4 | 0 |
| test_royal_armoury_integrated | fe6863b6 | pass | 107 | 3.4 | 0 |
| test_royal_assize_integrated | fe6863b6 | pass | 99 | 3.3 | 0 |
| test_royal_banquets_integrated | fe6863b6 | pass | 100 | 3.4 | 0 |
| test_royal_icehouses_integrated | fe6863b6 | pass | 86 | 3.2 | 0 |
| test_royal_menagerie_integrated | fe6863b6 | pass | 84 | 3.2 | 0 |
| test_royal_mint_integrated | fe6863b6 | pass | 80 | 3.4 | 0 |
| test_saddle_fight [--fixed-fps 60] | fe6863b6 | pass | 84 | 3.1 | 0 |
| test_said_gestures | fe6863b6 | pass | 66 | 3.2 | 0 |
| test_saltworks_fishery_integrated | fe6863b6 | pass | 66 | 3.4 | 0 |
| test_save_behind_play | fe6863b6 | pass | 1553 | 6.4 | 0 |
| test_save_long_war | fe6863b6 | **FAIL** rc=1 | 346 | 4.7 | 159 |
| test_save_memory | fe6863b6 | **FAIL** rc=1 | 579 | 5.1 | 0 |
| test_sculptor_foundry_integrated | fe6863b6 | pass | 113 | 3.4 | 0 |
| test_settle_drain [--fixed-fps 60] | fe6863b6 | pass | 484 | 5.2 | 0 |
| test_settlement_animals | fe6863b6 | pass | 120 | 3.2 | 0 |
| test_settlement_build | fe6863b6 | pass | 221 | 6.5 | 0 |
| test_settlement_dress | fe6863b6 | pass | 132 | 3.2 | 0 |
| test_settlement_looks | fe6863b6 | pass | 113 | 3.2 | 0 |
| test_settlement_placement | fe6863b6 | pass | 257 | 3.2 | 0 |
| test_settlement_places | fe6863b6 | pass | 84 | 3.2 | 0 |
| test_settlement_planner | fe6863b6 | pass | 265 | 3.2 | 0 |
| test_settlement_reasons | fe6863b6 | pass | 231 | 4.5 | 0 |
| test_settlement_services | fe6863b6 | pass | 217 | 3.3 | 0 |
| test_settlement_tiers | fe6863b6 | pass | 309 | 3.3 | 0 |
| test_shipwreck_salvage_integrated | fe6863b6 | pass | 101 | 3.3 | 0 |
| test_shipyards_armada_integrated | fe6863b6 | pass | 80 | 3.3 | 0 |
| test_shoulder_attach | fe6863b6 | pass | 62 | 3.3 | 0 |
| test_shoulder_closed | fe6863b6 | pass | 526 | 3.5 | 0 |
| test_shut_leaf | fe6863b6 | pass | 387 | 3.8 | 0 |
| test_siege_fortifications_integrated | fe6863b6 | pass | 143 | 3.4 | 0 |
| test_siege_journey | fe6863b6 | pass | 1353 | 5.3 | 0 |
| test_signal_relay_integrated | fe6863b6 | pass | 115 | 3.4 | 0 |
| test_site_dungeon_plan | fe6863b6 | pass | 1651 | 3.2 | 0 |
| test_site_dungeon_story | fe6863b6 | pass | 259 | 3.2 | 0 |
| test_site_ladders [--fixed-fps 60] | fe6863b6 | pass | 175 | 3.8 | 0 |
| test_skirts | fe6863b6 | pass | 151 | 3.2 | 0 |
| test_soles [--fixed-fps 60] | fe6863b6 | pass | 66 | 3.4 | 0 |
| test_soundscape_integrated | fe6863b6 | **FAIL** rc=1 | 72 | 3.2 | 0 |
| test_stables_falconry_integrated | fe6863b6 | pass | 98 | 3.4 | 0 |
| test_db_bosses_e2e (base 86ae5988) | 86ae5988 | pass | 209 | 5.0 | 0 |
| test_soundscape_integrated (base 86ae5988) | 86ae5988 | **FAIL** rc=1 | 76 | 3.3 | 0 |
| test_save_long_war (base 86ae5988) | 86ae5988 | **FAIL** rc=2 | 293 | 4.8 | 159 |
| test_save_memory (base 86ae5988) | 86ae5988 | **FAIL** rc=1 | 537 | 5.2 | 0 |
| test_player_screens [--fixed-fps 30] | fe6863b6 | pass | 74 | 3.2 | 0 |
| test_stall_manned | fe6863b6 | pass | 58 | 3.2 | 0 |
| test_ui_reskin [--fixed-fps 60] | fe6863b6 | pass | 96 | 4.9 | 0 |
| test_two_rooms | fe6863b6 | pass | 301 | 5.1 | 0 |
| test_two_players [--fixed-fps 60] | fe6863b6 | pass | 60 | 3.2 | 0 |
| test_two_journeys | fe6863b6 | pass | 496 | 5.1 | 0 |

**test_db_bosses_e2e** @ fe6863b6 (rc=1, 345 s)
```
  [FAIL] BE5 what he kept is told on the screen: "The last page of a physician's notes: "It came up with the root, and I carried it from house to house in my own bag. The spring behind the wall is clean. Whoever reads this: wash the root there, and say the words I had no right to say." Learnt: a blessing burns the sickness out, and water from the clean spring would let Physician Maud Harrow lie down at last."
SUMMARY: 11/12 PASS, 1 FAIL
```

**test_save_long_war** @ fe6863b6 (rc=1, 346 s)
```
FAIL LW1 thirty days and six nights into a war: the save is 3.5 MB
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
```

**test_save_memory** @ fe6863b6 (rc=1, 579 s)
```
FAIL M5 planted: one save kept decoded by its reader and its memo is 39.2 MB, which M2 would not pass
SAVE MEMORY: FAIL (5/6)
```

**test_soundscape_integrated** @ fe6863b6 (rc=1, 72 s)
```
FAIL [biomes.count_37]: got 40
FAIL [biomes.all_37_valid_acoustic_and_diurnal_profiles]: 40/37
```

**test_soundscape_integrated (base 86ae5988)** @ 86ae5988 (rc=1, 76 s)
```
FAIL [biomes.count_37]: got 40
FAIL [biomes.all_37_valid_acoustic_and_diurnal_profiles]: 40/37
```

**test_save_long_war (base 86ae5988)** @ 86ae5988 (rc=2, 293 s)
```
FAIL LW1 thirty days and six nights into a war: the save is 3.5 MB
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
SCRIPT ERROR: Invalid operands 'Dictionary' and 'float' in operator '=='.
```

**test_save_memory (base 86ae5988)** @ 86ae5988 (rc=1, 537 s)
```
FAIL M5 planted: one save kept decoded by its reader and its memo is 38.4 MB, which M2 would not pass
SAVE MEMORY: FAIL (5/6)
```
