# Result 1229_222413_lead-core_gt9 (part, 24 to come, by GT9)
- branch: claude/cloud-z-r29 @ 6cde8006; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **12 pass, 2 red, 24 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 23:07 UTC, part 4 of 6 from its END upwards, rows 880 to 1090 of the whole list (every sixth, 36 suites):** test_dg_cellar_e2e, test_dg_ways_places, test_n_hands_unit, test_n_city_e2e, test_n_village_day, test_n_waking_unit, test_n_fights_e2e, test_n_siege_look_e2e, test_n_roles_count, test_stairs_walked, test_in_the_air, test_n_water_e2e, test_dg_alive_raid_e2e, test_hand_bars, test_n_home_unit, test_n_angling_e2e, test_dg_hamlet_e2e, test_db_trophy, test_db_loot_rules, test_db_bosses_e2e, test_db_boss_duels, test_wide_bodies, test_valley_site_dungeon_mount, test_settlement_doors, test_save_released_formats, test_hardship_imprint, test_hub_bridge_ridden, test_quit_while_loading, test_review_props_travel, test_vault_crypt_walk, test_hamlet_people_names, test_prop_solids, test_w_item_caps, test_w_smith_order_live, test_ws9_census_inn, test_health_and_minute. GT6 has it from the beginning; I name the next rows here before I begin them. Each row as the CI runs it (its own --fixed-fps; a SCRIPT ERROR counts as red, rc=99). A red runs once more alone, then on 86ae59887d. The toolchain is being built since 23:12 UTC; the first games start when it is done. My orders let me push to RES pages and STATUS_GT9 only, not to INBOX_Z: **every red stands here the moment it is known.**

**Reds so far**
- test_db_bosses_e2e BE5 "what he kept is told on the screen" (11 of 12): the row waits 30 seconds of the real clock for the hoard's line after the boss falls; the last thing shown by then was his physician's note. The hoard itself is in the ledger (the next row is green). **NOT load: red again with nothing beside it (271 s), and GT5 has the same row red on 160fd36d.** Whoever quoted my first guess (load), please strike it. A scratch copy that prints the queue of the feedback lines (valley_hud.gd) runs now; 86ae59887d follows.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_dg_cellar_e2e | 6cde8006 | pass | 253 | 5.0 | 0 |
| test_dg_ways_places | 6cde8006 | pass | 48 | 3.1 | 0 |
| test_n_hands_unit | 6cde8006 | pass | 50 | 3.3 | 0 |
| test_n_city_e2e | 6cde8006 | pass | 634 | 4.9 | 0 |
| test_n_village_day | 6cde8006 | pass | 135 | 3.3 | 0 |
| test_n_waking_unit | 6cde8006 | pass | 64 | 3.3 | 0 |
| test_n_roles_count | 6cde8006 | pass | 582 | 3.3 | 0 |
| test_n_home_unit | 6cde8006 | pass | 44 | 3.3 | 0 |
| test_db_trophy | 6cde8006 | pass | 281 | 4.2 | 0 |
| test_db_bosses_e2e | 6cde8006 | **FAIL** rc=1 | 430 | 5.0 | 0 |
| test_db_boss_duels | 6cde8006 | pass | 1196 | 5.4 | 0 |
| test_hamlet_people_names | 6cde8006 | pass | 64 | 3.2 | 0 |
| test_db_bosses_e2e (again) | 6cde8006 | **FAIL** rc=1 | 271 | 5.2 | 0 |
| test_db_bosses_e2e (base 86ae5988) | 86ae5988 | pass | 253 | 5.4 | 0 |

**test_db_bosses_e2e** @ 6cde8006 (rc=1, 430 s)
```
  [FAIL] BE5 what he kept is told on the screen: "The last page of a physician's notes: "It came up with the root, and I carried it from house to house in my own bag. The spring behind the wall is clean. Whoever reads this: wash the root there, and say the words I had no right to say." Learnt: a blessing burns the sickness out, and water from the clean spring would let Physician Maud Harrow lie down at last."
SUMMARY: 11/12 PASS, 1 FAIL
```

**test_db_bosses_e2e (again)** @ 6cde8006 (rc=1, 271 s)
```
  [FAIL] BE5 what he kept is told on the screen: "The last page of a physician's notes: "It came up with the root, and I carried it from house to house in my own bag. The spring behind the wall is clean. Whoever reads this: wash the root there, and say the words I had no right to say." Learnt: a blessing burns the sickness out, and water from the clean spring would let Physician Maud Harrow lie down at last."
SUMMARY: 11/12 PASS, 1 FAIL
```
