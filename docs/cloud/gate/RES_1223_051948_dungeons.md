# Result 1223_051948_dungeons (part, 15:54 UTC, by GT5; 9 parts ended, 9 to come)
- taken by GT5, 10:10 UTC
- branch: claude/prod-bow-probe @ 49da8971; run_db_bots, setting=old_blood; Linux headless, no GPU, up to 2 other jobs beside; SCRIPT ERROR 0; BOT_ROW lines 150
- Not a pass or fail run. All BOT_ROW lines stand whole in `RES_1223_051948_dungeons_rows.md` (GT5 may write only RES_ files, so not in gate/rows/). A part is cut at 100 minutes. The kinds go in groups of two or three instead of six: a process of six was killed for memory in 1223_051932.

| part | exit | seconds | what |
|---|---|---|---|
| steady_1 | 0 | 872 | steady hold,den,delve, seeds 21,22 barrow,beast_nest,catacomb; 18 rows |
| steady_3 | 0 | 1288 | steady hold,den,delve, seeds 21,22 delve_hold,dragon_roost,fey_hollow; 18 rows |
| steady_2 | 0 | 2060 | steady hold,den,delve, seeds 21,22 cave,crypt,cult_shrine; 18 rows |
| steady_4 | 0 | 1024 | steady hold,den,delve, seeds 21,22 flooded_depth,haunted_manor,ice_cavern; 18 rows |
| steady_5 | 0 | 1530 | steady hold,den,delve, seeds 21,22 insect_hive,lair,lava_depth; 18 rows |
| steady_7 | 0 | 983 | steady hold,den,delve, seeds 21,22 sewer,siege_tunnel; 12 rows |
| steady_6 | 0 | 1191 | steady hold,den,delve, seeds 21,22 mine,oubliette,ruin_hideout; 18 rows |
| steady_8 | 0 | 2573 | steady hold,den,delve, seeds 21,22 smugglers_cove,spire; 12 rows |
| steady_9 | 0 | 1292 | steady hold,den,delve, seeds 21,22 sunken_temple,vault_library,warren; 18 rows |

```
steady_1: BOT_FAULT {"class":"unfair","kind":"barrow","site_id":"bot_barrow_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_1: BOT_FAULT {"class":"unfair","kind":"barrow","site_id":"bot_barrow_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_1: BOT_FAULT {"class":"unfair","kind":"beast_nest","site_id":"bot_beast_nest_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_1: BOT_FAULT {"class":"unfair","kind":"beast_nest","site_id":"bot_beast_nest_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_1: BOT_FAULT {"class":"unfair","kind":"catacomb","site_id":"bot_catacomb_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_1: BOT_FAULT {"class":"unfair","kind":"catacomb","site_id":"bot_catacomb_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
steady_1: BOT_SUMMARY {"steady":{"boss_slain":12,"bosses":18,"cleared":12,"deaths":35,"minutes":49.9,"runs":18,"skipped":2,"supplies":151,"untold_deaths":0}}
steady_3: BOT_FAULT {"class":"unfair","kind":"delve_hold","site_id":"bot_delve_hold_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
steady_3: BOT_FAULT {"class":"unfair","kind":"delve_hold","site_id":"bot_delve_hold_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_3: BOT_FAULT {"class":"unfair","kind":"dragon_roost","site_id":"bot_dragon_roost_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_3: BOT_FAULT {"class":"unfair","kind":"dragon_roost","site_id":"bot_dragon_roost_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_3: BOT_FAULT {"class":"unfair","kind":"fey_hollow","site_id":"bot_fey_hollow_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 1 deaths)"}
steady_3: BOT_SUMMARY {"steady":{"boss_slain":13,"bosses":18,"cleared":13,"deaths":20,"minutes":74.2,"runs":18,"skipped":4,"supplies":177,"untold_deaths":0}}
steady_2: BOT_FAULT {"class":"unfair","kind":"cave","site_id":"bot_cave_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_2: BOT_FAULT {"class":"unfair","kind":"cave","site_id":"bot_cave_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_2: BOT_FAULT {"class":"unfair","kind":"crypt","site_id":"bot_crypt_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_2: BOT_FAULT {"class":"unfair","kind":"crypt","site_id":"bot_crypt_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_2: BOT_FAULT {"class":"unfair","kind":"crypt","site_id":"bot_crypt_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_2: BOT_FAULT {"class":"unfair","kind":"cult_shrine","site_id":"bot_cult_shrine_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_2: BOT_FAULT {"class":"unfair","kind":"cult_shrine","site_id":"bot_cult_shrine_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_2: BOT_FAULT {"class":"unfair","kind":"cult_shrine","site_id":"bot_cult_shrine_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_2: BOT_SUMMARY {"steady":{"boss_slain":10,"bosses":18,"cleared":10,"deaths":34,"minutes":118.9,"runs":18,"skipped":3,"supplies":196,"untold_deaths":0}}
steady_4: BOT_FAULT {"class":"unfair","kind":"flooded_depth","site_id":"bot_flooded_depth_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_4: BOT_FAULT {"class":"unfair","kind":"flooded_depth","site_id":"bot_flooded_depth_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_4: BOT_FAULT {"class":"unfair","kind":"haunted_manor","site_id":"bot_haunted_manor_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_4: BOT_FAULT {"class":"unfair","kind":"haunted_manor","site_id":"bot_haunted_manor_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_4: BOT_FAULT {"class":"unfair","kind":"ice_cavern","site_id":"bot_ice_cavern_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
steady_4: BOT_FAULT {"class":"unfair","kind":"ice_cavern","site_id":"bot_ice_cavern_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_4: BOT_SUMMARY {"steady":{"boss_slain":12,"bosses":18,"cleared":12,"deaths":29,"minutes":59.2,"runs":18,"skipped":2,"supplies":152,"untold_deaths":0}}
steady_5: BOT_FAULT {"class":"unfair","kind":"insect_hive","site_id":"bot_insect_hive_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_5: BOT_FAULT {"class":"unfair","kind":"lair","site_id":"bot_lair_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 2 deaths)"}
steady_5: BOT_FAULT {"class":"unfair","kind":"lair","site_id":"bot_lair_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_5: BOT_FAULT {"class":"unfair","kind":"lair","site_id":"bot_lair_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_5: BOT_FAULT {"class":"unfair","kind":"lava_depth","site_id":"bot_lava_depth_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_5: BOT_FAULT {"class":"unfair","kind":"lava_depth","site_id":"bot_lava_depth_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_5: BOT_FAULT {"class":"unfair","kind":"lava_depth","site_id":"bot_lava_depth_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
steady_5: BOT_SUMMARY {"steady":{"boss_slain":11,"bosses":18,"cleared":11,"deaths":34,"minutes":89.4,"runs":18,"skipped":2,"supplies":181,"untold_deaths":0}}
steady_7: BOT_FAULT {"class":"unfair","kind":"sewer","site_id":"bot_sewer_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_7: BOT_FAULT {"class":"unfair","kind":"siege_tunnel","site_id":"bot_siege_tunnel_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_7: BOT_FAULT {"class":"unfair","kind":"siege_tunnel","site_id":"bot_siege_tunnel_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_7: BOT_FAULT {"class":"unfair","kind":"siege_tunnel","site_id":"bot_siege_tunnel_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_7: BOT_SUMMARY {"steady":{"boss_slain":8,"bosses":12,"cleared":8,"deaths":20,"minutes":69.3,"runs":12,"skipped":0,"supplies":106,"untold_deaths":0}}
steady_6: BOT_FAULT {"class":"unfair","kind":"mine","site_id":"bot_mine_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_6: BOT_FAULT {"class":"unfair","kind":"mine","site_id":"bot_mine_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_6: BOT_FAULT {"class":"unfair","kind":"oubliette","site_id":"bot_oubliette_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_6: BOT_FAULT {"class":"unfair","kind":"oubliette","site_id":"bot_oubliette_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_6: BOT_FAULT {"class":"unfair","kind":"ruin_hideout","site_id":"bot_ruin_hideout_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_6: BOT_FAULT {"class":"unfair","kind":"ruin_hideout","site_id":"bot_ruin_hideout_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 2 deaths)"}
steady_6: BOT_SUMMARY {"steady":{"boss_slain":12,"bosses":18,"cleared":12,"deaths":27,"minutes":84.6,"runs":18,"skipped":2,"supplies":196,"untold_deaths":0}}
steady_8: BOT_FAULT {"class":"unfair","kind":"smugglers_cove","site_id":"bot_smugglers_cove_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_8: BOT_FAULT {"class":"unfair","kind":"smugglers_cove","site_id":"bot_smugglers_cove_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_8: BOT_FAULT {"class":"unfair","kind":"smugglers_cove","site_id":"bot_smugglers_cove_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_8: BOT_FAULT {"class":"unfair","kind":"spire","site_id":"bot_spire_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (stuck, 9 deaths)"}
steady_8: BOT_FAULT {"class":"unfair","kind":"spire","site_id":"bot_spire_delve_t3_s21_steady","size":"delve","skill":"steady","what":"nothing left to do and not cleared (a pack or the boss out of reach)"}
steady_8: BOT_FAULT {"class":"unfair","kind":"spire","site_id":"bot_spire_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (stuck, 0 deaths)"}
steady_8: BOT_FAULT {"class":"unfair","kind":"spire","site_id":"bot_spire_delve_t3_s22_steady","size":"delve","skill":"steady","what":"nothing left to do and not cleared (a pack or the boss out of reach)"}
steady_8: BOT_SUMMARY {"steady":{"boss_slain":7,"bosses":12,"cleared":7,"deaths":23,"minutes":99.5,"runs":12,"skipped":1,"supplies":123,"untold_deaths":0}}
steady_9: BOT_FAULT {"class":"unfair","kind":"sunken_temple","site_id":"bot_sunken_temple_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 1 deaths)"}
steady_9: BOT_FAULT {"class":"unfair","kind":"sunken_temple","site_id":"bot_sunken_temple_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_9: BOT_FAULT {"class":"unfair","kind":"sunken_temple","site_id":"bot_sunken_temple_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_9: BOT_FAULT {"class":"unfair","kind":"vault_library","site_id":"bot_vault_library_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_9: BOT_FAULT {"class":"unfair","kind":"vault_library","site_id":"bot_vault_library_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_9: BOT_FAULT {"class":"unfair","kind":"vault_library","site_id":"bot_vault_library_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
steady_9: BOT_FAULT {"class":"unfair","kind":"vault_library","site_id":"bot_vault_library_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
steady_9: BOT_FAULT {"class":"unfair","kind":"warren","site_id":"bot_warren_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_9: BOT_FAULT {"class":"unfair","kind":"warren","site_id":"bot_warren_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_9: BOT_FAULT {"class":"unfair","kind":"warren","site_id":"bot_warren_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
steady_9: BOT_SUMMARY {"steady":{"boss_slain":8,"bosses":18,"cleared":8,"deaths":42,"minutes":68.3,"runs":18,"skipped":1,"supplies":171,"untold_deaths":0}}
```
