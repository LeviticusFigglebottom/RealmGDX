# Result 1223_051932_dungeons (final, 10:55 UTC, by GT5; 10 parts ended)
- branch: claude/prod-bow-probe @ 49da8971; run_db_bots, setting=lantern_lit; Linux headless, no GPU, up to 3 other jobs beside; SCRIPT ERROR 0; BOT_ROW lines 200
- Not a pass or fail run. All BOT_ROW lines stand whole in `RES_1223_051932_dungeons_rows.md` (GT5 may write only RES_ files, so not in gate/rows/). A part is cut at 100 minutes (exit 124).

| part | exit | seconds | what |
|---|---|---|---|
| steady_3 | 137 (killed for memory after 3 kinds; the rest runs again as 3b) | 1062 | steady hold,den,delve insect_hive,lair,lava_depth,mine,oubliette,ruin_hideout |
| steady_4 | 0 | 2038 | steady hold,den,delve sewer,siege_tunnel,smugglers_cove,spire,sunken_temple,vault_library,warren |
| steady_2 | 0 | 1640 | steady hold,den,delve delve_hold,dragon_roost,fey_hollow,flooded_depth,haunted_manor,ice_cavern |
| steady_1a | 0 | 695 | steady hold,den,delve seeds 21,22 barrow,beast_nest,catacomb |
| steady_1b | 0 | 812 | steady hold,den,delve seeds 21,22 cave,crypt,cult_shrine |
| steady_3b | 0 | 969 | steady hold,den,delve seeds 21,22 mine,oubliette,ruin_hideout |
| expert_1 | 0 | 334 | expert hold, seeds 21,22 barrow,beast_nest,catacomb,cave,crypt,cult_shrine; 12 rows |
| expert_2 | 0 | 417 | expert hold, seeds 21,22 delve_hold,dragon_roost,fey_hollow,flooded_depth,haunted_manor,ice_cavern; 12 rows |
| expert_3 | 0 | 317 | expert hold, seeds 21,22 insect_hive,lair,lava_depth,mine,oubliette,ruin_hideout; 12 rows |
| expert_4 | 0 | 524 | expert hold, seeds 21,22 sewer,siege_tunnel,smugglers_cove,spire,sunken_temple,vault_library,warren; 14 rows |

```
steady_1a: BOT_SUMMARY {"steady":{"boss_slain":18,"bosses":18,"cleared":18,"deaths":2,"minutes":76.7,"runs":18,"skipped":6,"supplies":118,"untold_deaths":0}}
steady_1b: BOT_FAULT {"class":"dull","kind":"crypt","site_id":"bot_crypt_hold_t1_s22_steady","size":"hold","skill":"steady","what":"13 rooms entered again for 8 seen"}
steady_1b: BOT_SUMMARY {"steady":{"boss_slain":18,"bosses":18,"cleared":18,"deaths":1,"minutes":73.4,"runs":18,"skipped":4,"supplies":105,"untold_deaths":0}}
steady_2: BOT_SUMMARY {"steady":{"boss_slain":36,"bosses":36,"cleared":36,"deaths":1,"minutes":159.7,"runs":36,"skipped":6,"supplies":224,"untold_deaths":0}}
steady_3b: BOT_FAULT {"class":"unfair","kind":"mine","site_id":"bot_mine_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
steady_3b: BOT_SUMMARY {"steady":{"boss_slain":17,"bosses":18,"cleared":17,"deaths":9,"minutes":96.7,"runs":18,"skipped":3,"supplies":115,"untold_deaths":0}}
steady_4: BOT_FAULT {"class":"unfair","kind":"vault_library","site_id":"bot_vault_library_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
steady_4: BOT_SUMMARY {"steady":{"boss_slain":41,"bosses":42,"cleared":41,"deaths":6,"minutes":197.0,"runs":42,"skipped":6,"supplies":224,"untold_deaths":0}}
expert_1: BOT_SUMMARY {"expert":{"boss_slain":12,"bosses":12,"cleared":12,"deaths":0,"minutes":32.2,"runs":12,"skipped":0,"supplies":22,"untold_deaths":0}}
expert_2: BOT_SUMMARY {"expert":{"boss_slain":12,"bosses":12,"cleared":12,"deaths":0,"minutes":36.1,"runs":12,"skipped":0,"supplies":19,"untold_deaths":0}}
expert_3: BOT_SUMMARY {"expert":{"boss_slain":12,"bosses":12,"cleared":12,"deaths":0,"minutes":27.9,"runs":12,"skipped":0,"supplies":18,"untold_deaths":0}}
expert_4: BOT_SUMMARY {"expert":{"boss_slain":14,"bosses":14,"cleared":14,"deaths":0,"minutes":35.8,"runs":14,"skipped":0,"supplies":18,"untold_deaths":0}}
```
