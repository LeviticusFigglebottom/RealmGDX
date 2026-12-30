# Result 1229_222413_lead-core_gt9 (complete, by GT9)
- branch: claude/cloud-z-r29 @ 6cde8006; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **34 pass, 10 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 9

**In short (GT9, 30 December, 04:50 UTC): 37 rows, all run. 31 green, 6 not:**
- **One real, new fault of the game: test_db_bosses_e2e** (what the boss leaves behind is never told; below).
- New, the test's: test_n_water_e2e (by reading). No verdict: test_n_fights_e2e whole (cut on the road; its part "crag" is green).
- Old: test_health_and_minute HM4 (same numbers on 86ae59887d), test_vault_crypt_walk VK3 (comes and goes), test_z_audit2 ZC2.

**Taken by GT9, 23:07 UTC, part 4 of 6 from its END upwards, rows 880 to 1090 of the whole list (every sixth, 36 suites):** test_dg_cellar_e2e, test_dg_ways_places, test_n_hands_unit, test_n_city_e2e, test_n_village_day, test_n_waking_unit, test_n_fights_e2e, test_n_siege_look_e2e, test_n_roles_count, test_stairs_walked, test_in_the_air, test_n_water_e2e, test_dg_alive_raid_e2e, test_hand_bars, test_n_home_unit, test_n_angling_e2e, test_dg_hamlet_e2e, test_db_trophy, test_db_loot_rules, test_db_bosses_e2e, test_db_boss_duels, test_wide_bodies, test_valley_site_dungeon_mount, test_settlement_doors, test_save_released_formats, test_hardship_imprint, test_hub_bridge_ridden, test_quit_while_loading, test_review_props_travel, test_vault_crypt_walk, test_hamlet_people_names, test_prop_solids, test_w_item_caps, test_w_smith_order_live, test_ws9_census_inn, test_health_and_minute. GT6 has it from the beginning; I name the next rows here before I begin them. Each row as the CI runs it (its own --fixed-fps; a SCRIPT ERROR counts as red, rc=99). A red runs once more alone, then on 86ae59887d. The toolchain is being built since 23:12 UTC; the first games start when it is done. My orders let me push to RES pages and STATUS_GT9 only, not to INBOX_Z: **every red stands here the moment it is known.**

**Reds so far**
- **RED, NEW, row 976 test_db_bosses_e2e, BE5 "what he kept is told on the screen", 11 of 12: a REAL FAULT OF THE GAME, proved.** Red twice on 6cde8006 (once with nothing beside it), green on 86ae59887d; GT5 has the same row on 160fd36d. It is NOT load, as I first guessed here: whoever quoted that, please strike it.
  - **What the player loses:** the boss falls, and "You take The Well-Warden's Staff, The Sword That Burned Caelunmund, 11 cp ..." never comes on the screen. The things are in his pack. A copy of the test that waited 150 seconds did not see the line either.
  - **Why:** `ValleyHUD._toast_waits` (valley_hud.gd:1251) appends a line and then cuts the list to `TOAST_WAITING` = 4 from the front, so when four wait, the NEWEST is dropped without a word. As he falls, four are waiting already, printed by the probe: the physician's note, "You know now how ... may be fought", "On the landing you find ...", "... pulls a hand free of the roo(t)". `SiteLoot.on_hoard` says its line 3 seconds after the fall, while the blade still counts as at work, so it goes into that full list.
  - **The same list also says stale things:** the tell of the boss's blow is read 52 seconds after the boss is dead, "how he may be fought" after 38.
  - **Where it came from:** by reading, the feedback lines that wait during a fight (`if in_the_thick() ... _toast_waits(text)`), interface lane, after 86ae59887d; I have not bisected it.
  - **A cure to consider (not tried):** when the fight ends, take back the fight's own lines; when the list is full, drop the oldest of those and never a find; or let the hoard's line stand first. test_db_bosses_e2e is the proof.
- **row 1054 test_n_fights_e2e: NO VERDICT, cut at 3000 s.** Four journeys (seeds 12 to 15) and no two toll-takers on the road: the test's search, known to swing (GT14 had 2577 s and the same on 160fd36d, GT10 and GT6 as well). Not run whole again; its parts that need no road, "crag" and "careful", follow alone. (An earlier try was killed for memory.)
- **NEW, row 1024 test_n_water_e2e, RETURN "the card offers the return", one row red: the TEST's fault, by reading.** The boatwright's card has a new first line, "Thank him", when he has had the player out of the water (`_to_thank`, valley_water.gd:406; not in 86ae59887d nor fed5ee5cde), and this test has just let him be pulled out. It asks `ch2[0]`. The next row is green: the return works and the deposit comes back (524 -> 544). Cure: look for the choice with the id "return" and not for the first. Not run again: the cause is plain.
- row 1054 again: its part "crag" (parley and camp) is green, 295 s. Its part "careful" was cut at 1500 s, still on the road: that part looks for toll-takers too, so no verdict there.
**Taken by GT9, 04:19 UTC: row 862, test_z_audit2.** It was the only row of the 1093 that stood on nobody's page (all RES pages of this request read together at that hour).
- **row 916 test_vault_crypt_walk VK3: comes and goes (red, then PASS alone in 110 s). OLD, on GT3's list of reds that are the test's** (STATUS_GT3, handoff of 29 December): not to be chased. The hero is dead (health 0) on the way out. GT6 has it red on 86ae59887d as well, health 0 there too (RES_1229_172820_motion-r29i_gt6).
- **row 880 test_health_and_minute HM4 "an old save wakes him whole, as before", 1 of 6 checks red:** after loading a save without the fields his health is 23.0, what he had at the save, not full; the clock is at 0:00 as it should be. **OLD: 86ae59887d has the same row with the same numbers.** By reading: the load restores health only when the save holds it (valley_economy_binding.gd:940) and resets nothing else, so quick loading an old save into a running journey leaves him the health he had; Continue from the title was not tried here with such a save.
- **row 862 test_z_audit2 ZC2: OLD, on the list of reds that are the test's** (STATUS_GT3; INTERFACE names it as known too). The same row is red on 86ae59887d here too.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_dg_cellar_e2e | 6cde8006 | pass | 253 | 5.0 | 0 |
| test_dg_ways_places | 6cde8006 | pass | 48 | 3.1 | 0 |
| test_n_hands_unit | 6cde8006 | pass | 50 | 3.3 | 0 |
| test_n_city_e2e | 6cde8006 | pass | 634 | 4.9 | 0 |
| test_n_village_day | 6cde8006 | pass | 135 | 3.3 | 0 |
| test_n_waking_unit | 6cde8006 | pass | 64 | 3.3 | 0 |
| test_n_fights_e2e | 6cde8006 | **CUT at 3001 s** | 3001 | 5.5 | 0 |
| test_n_siege_look_e2e | 6cde8006 | pass | 191 | 4.9 | 0 |
| test_n_roles_count | 6cde8006 | pass | 582 | 3.3 | 0 |
| test_stairs_walked [--fixed-fps 60] | 6cde8006 | pass | 443 | 6.6 | 0 |
| test_in_the_air [--fixed-fps 60] | 6cde8006 | pass | 60 | 3.4 | 0 |
| test_n_water_e2e | 6cde8006 | **FAIL** rc=1 | 569 | 5.3 | 0 |
| test_dg_alive_raid_e2e | 6cde8006 | pass | 295 | 5.5 | 0 |
| test_hand_bars | 6cde8006 | pass | 2 | 0.0 | 0 |
| test_n_home_unit | 6cde8006 | pass | 44 | 3.3 | 0 |
| test_n_angling_e2e [--fixed-fps 60] | 6cde8006 | pass | 327 | 5.2 | 0 |
| test_dg_hamlet_e2e | 6cde8006 | pass | 355 | 5.3 | 0 |
| test_db_trophy | 6cde8006 | pass | 281 | 4.2 | 0 |
| test_db_loot_rules | 6cde8006 | pass | 46 | 3.2 | 0 |
| test_db_bosses_e2e | 6cde8006 | **FAIL** rc=1 | 430 | 5.0 | 0 |
| test_db_boss_duels | 6cde8006 | pass | 1196 | 5.4 | 0 |
| test_wide_bodies | 6cde8006 | pass | 612 | 3.6 | 0 |
| test_valley_site_dungeon_mount | 6cde8006 | pass | 411 | 6.4 | 0 |
| test_settlement_doors [--fixed-fps 60] | 6cde8006 | pass | 237 | 6.1 | 0 |
| test_save_released_formats | 6cde8006 | pass | 60 | 3.2 | 0 |
| test_hardship_imprint | 6cde8006 | pass | 2 | 0.0 | 0 |
| test_hub_bridge_ridden | 6cde8006 | pass | 92 | 4.0 | 0 |
| test_quit_while_loading | 6cde8006 | pass | 1187 | 9.1 | 0 |
| test_review_props_travel | 6cde8006 | pass | 149 | 4.5 | 0 |
| test_vault_crypt_walk | 6cde8006 | **FAIL** rc=1 | 141 | 5.0 | 0 |
| test_hamlet_people_names | 6cde8006 | pass | 64 | 3.2 | 0 |
| test_prop_solids | 6cde8006 | pass | 52 | 3.2 | 0 |
| test_w_item_caps | 6cde8006 | pass | 46 | 3.3 | 0 |
| test_w_smith_order_live | 6cde8006 | pass | 361 | 5.1 | 0 |
| test_ws9_census_inn | 6cde8006 | pass | 74 | 5.0 | 0 |
| test_health_and_minute | 6cde8006 | **FAIL** rc=1 | 355 | 5.0 | 0 |
| test_db_bosses_e2e (again) | 6cde8006 | **FAIL** rc=1 | 271 | 5.2 | 0 |
| test_db_bosses_e2e (base 86ae5988) | 86ae5988 | pass | 253 | 5.4 | 0 |
| test_n_fights_e2e (only crag) | 6cde8006 | pass | 295 | 4.8 | 0 |
| test_n_fights_e2e (only careful) | 6cde8006 | **CUT at 1500 s** | 1500 | 5.3 | 0 |
| test_z_audit2 | 6cde8006 | **FAIL** rc=1 | 331 | 5.9 | 0 |
| test_vault_crypt_walk (again) | 6cde8006 | pass | 110 | 5.2 | 0 |
| test_health_and_minute (base 86ae5988) | 86ae5988 | **FAIL** rc=1 | 319 | 5.0 | 0 |
| test_z_audit2 (base 86ae5988) | 86ae5988 | **FAIL** rc=1 | 289 | 5.8 | 0 |

**test_n_fights_e2e** @ 6cde8006 (rc=-9, 3001 s)
```
... last lines:
ValleyWorld arrival: a plant stands at (331.21, 24.98, 67.27); set down beside it at (331.96, 24.98, 67.27)
ValleyWorld arrival: a plant stands at (331.28, 24.98, 67.28); set down beside it at (332.03, 24.99, 67.28)
ValleyWorld arrival: a plant stands at (331.34, 24.99, 67.29); set down beside it at (332.09, 24.99, 67.29)
ValleyWorld arrival: a plant stands at (331.41, 24.99, 67.31); set down beside it at (332.16, 24.99, 67.31)
    TOAST [2864.2] Some people from Gwynenford are on the road to the pass with all they could carry. Raiders, they say.
    TOAST [2869.6] Kenric Fenn is on the road to Belorgard with boards from Yruwyn.
    TOAST [2873.9] Fen & Bog. A clear sky.
    TOAST [2883.8] Your scouting improves: level 10.
    TOAST [2889.4] Found: The farmstead
    TOAST [2895.2] Mixed Forest. A clear sky.
    TOAST [2907.8] Swallows hunt low over the grass. Rain soon.
    TOAST [2927.0] Tap, tap, tap, behind you, for longer than so short a name should take.
```

**test_n_water_e2e** @ 6cde8006 (rc=1, 569 s)
```
  [FAIL] RETURN :: the card offers the return -- { "id": "thank", "text": "Thank him", "hint": "He had you out of the water with a boathook.", "enabled": true }
```

**test_db_bosses_e2e** @ 6cde8006 (rc=1, 430 s)
```
  [FAIL] BE5 what he kept is told on the screen: "The last page of a physician's notes: "It came up with the root, and I carried it from house to house in my own bag. The spring behind the wall is clean. Whoever reads this: wash the root there, and say the words I had no right to say." Learnt: a blessing burns the sickness out, and water from the clean spring would let Physician Maud Harrow lie down at last."
SUMMARY: 11/12 PASS, 1 FAIL
```

**test_vault_crypt_walk** @ 6cde8006 (rc=1, 141 s)
```
  [FAIL] VK3 and out again into the hall, 0 jumps on the whole way; health 0
SUMMARY test_vault_crypt_walk: 2 passed, 1 failed
```

**test_health_and_minute** @ 6cde8006 (rc=1, 355 s)
```
  FAIL HM4 an old save wakes him whole, as before  [23.0, 0.0, 0]
HEALTH AND MINUTE: FAIL (6 checks, 1 failed)
```

**test_db_bosses_e2e (again)** @ 6cde8006 (rc=1, 271 s)
```
  [FAIL] BE5 what he kept is told on the screen: "The last page of a physician's notes: "It came up with the root, and I carried it from house to house in my own bag. The spring behind the wall is clean. Whoever reads this: wash the root there, and say the words I had no right to say." Learnt: a blessing burns the sickness out, and water from the clean spring would let Physician Maud Harrow lie down at last."
SUMMARY: 11/12 PASS, 1 FAIL
```

**test_n_fights_e2e (only careful)** @ 6cde8006 (rc=-9, 1500 s)
```
... last lines:
    TOAST [900.8] Your scouting improves: level 15.
    TOAST [929.4] Birch Hills. Fog lies on it.
    TOAST [953.7] You walk round her. Her laughter follows you down the road.
    TOAST [997.6] Mixed Forest. Fog lies on it.
    TOAST [1026.0] You wait in the hedge until the spears have gone by.
    TOAST [1098.5] White fog lies over the witchwood ahead.
    TOAST [1107.8] The rain comes half ice. Once it is through your coat, nothing chills you sooner.
    TOAST [1117.0] The wind has dropped and the far hills are going grey. Fog soon.
    TOAST [1126.5] A proclamation is nailed to the notice board: Cult leader: Frey of Uliaias
    TOAST [1131.6] There is a roof to the north-west, some 30 metres off. It would keep the wet off you. That is the witch's hut.
    TOAST [1329.0] White fog lies over the witchwood ahead.
    TOAST [1338.2] The birds fly high again. It will clear by noon.
```

**test_z_audit2** @ 6cde8006 (rc=1, 331 s)
```
FAIL ZC2 a second reading the same night is refused  [': The moon is just past full. You make out the Tide-Drifter among the stars, and will know it again.']
```

**test_health_and_minute (base 86ae5988)** @ 86ae5988 (rc=1, 319 s)
```
  FAIL HM4 an old save wakes him whole, as before  [23.0, 0.0, 0]
HEALTH AND MINUTE: FAIL (6 checks, 1 failed)
```

**test_z_audit2 (base 86ae5988)** @ 86ae5988 (rc=1, 289 s)
```
FAIL ZC2 a second reading the same night is refused  [': The moon is just past full. You make out the Tide-Drifter among the stars, and will know it again.']
```
