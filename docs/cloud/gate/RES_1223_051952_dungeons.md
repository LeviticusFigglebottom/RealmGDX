# Result 1223_051952_dungeons (final, 17:48 UTC, by GT3)
- branch: claude/prod-bow-probe @ 49da8971d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

4 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| bots_steady_1 | PASS | 1062 | 3.0 | 2 |
| bots_steady_2 | PASS | 871 | 3.0 | 2 |
| bots_steady_3 | PASS | 782 | 2.8 | 2 |
| bots_steady_4 | PASS | 1599 | 3.1 | 2 |

bots_steady_1.log:
```
BOT_FAULT {"class":"unfair","kind":"barrow","site_id":"bot_barrow_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"barrow","site_id":"bot_barrow_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"barrow","site_id":"bot_barrow_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"barrow","site_id":"bot_barrow_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"barrow","site_id":"bot_barrow_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"barrow","site_id":"bot_barrow_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"beast_nest","site_id":"bot_beast_nest_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"beast_nest","site_id":"bot_beast_nest_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"beast_nest","site_id":"bot_beast_nest_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"beast_nest","site_id":"bot_beast_nest_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"beast_nest","site_id":"bot_beast_nest_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"catacomb","site_id":"bot_catacomb_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"catacomb","site_id":"bot_catacomb_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"catacomb","site_id":"bot_catacomb_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"catacomb","site_id":"bot_catacomb_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"catacomb","site_id":"bot_catacomb_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cave","site_id":"bot_cave_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cave","site_id":"bot_cave_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cave","site_id":"bot_cave_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cave","site_id":"bot_cave_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cave","site_id":"bot_cave_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"crypt","site_id":"bot_crypt_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"crypt","site_id":"bot_crypt_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"crypt","site_id":"bot_crypt_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"crypt","site_id":"bot_crypt_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"crypt","site_id":"bot_crypt_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"crypt","site_id":"bot_crypt_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cult_shrine","site_id":"bot_cult_shrine_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cult_shrine","site_id":"bot_cult_shrine_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cult_shrine","site_id":"bot_cult_shrine_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cult_shrine","site_id":"bot_cult_shrine_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cult_shrine","site_id":"bot_cult_shrine_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"cult_shrine","site_id":"bot_cult_shrine_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_SUMMARY {"steady":{"boss_slain":3,"bosses":36,"cleared":3,"deaths":151,"minutes":44.8,"runs":36,"skipped":0,"supplies":225,"untold_deaths":0}}
```

bots_steady_2.log:
```
BOT_FAULT {"class":"unfair","kind":"delve_hold","site_id":"bot_delve_hold_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"delve_hold","site_id":"bot_delve_hold_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"delve_hold","site_id":"bot_delve_hold_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"dragon_roost","site_id":"bot_dragon_roost_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"dragon_roost","site_id":"bot_dragon_roost_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 2 deaths)"}
BOT_FAULT {"class":"unfair","kind":"dragon_roost","site_id":"bot_dragon_roost_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"dragon_roost","site_id":"bot_dragon_roost_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"dragon_roost","site_id":"bot_dragon_roost_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"fey_hollow","site_id":"bot_fey_hollow_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"fey_hollow","site_id":"bot_fey_hollow_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"fey_hollow","site_id":"bot_fey_hollow_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"fey_hollow","site_id":"bot_fey_hollow_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"flooded_depth","site_id":"bot_flooded_depth_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"flooded_depth","site_id":"bot_flooded_depth_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"flooded_depth","site_id":"bot_flooded_depth_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"flooded_depth","site_id":"bot_flooded_depth_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"flooded_depth","site_id":"bot_flooded_depth_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"haunted_manor","site_id":"bot_haunted_manor_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"haunted_manor","site_id":"bot_haunted_manor_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"haunted_manor","site_id":"bot_haunted_manor_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"haunted_manor","site_id":"bot_haunted_manor_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"haunted_manor","site_id":"bot_haunted_manor_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"ice_cavern","site_id":"bot_ice_cavern_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"ice_cavern","site_id":"bot_ice_cavern_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"ice_cavern","site_id":"bot_ice_cavern_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"ice_cavern","site_id":"bot_ice_cavern_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_SUMMARY {"steady":{"boss_slain":10,"bosses":36,"cleared":10,"deaths":132,"minutes":35.4,"runs":36,"skipped":1,"supplies":228,"untold_deaths":0}}
```

bots_steady_3.log:
```
BOT_FAULT {"class":"unfair","kind":"insect_hive","site_id":"bot_insect_hive_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"insect_hive","site_id":"bot_insect_hive_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"insect_hive","site_id":"bot_insect_hive_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"insect_hive","site_id":"bot_insect_hive_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
BOT_FAULT {"class":"unfair","kind":"insect_hive","site_id":"bot_insect_hive_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
BOT_FAULT {"class":"unfair","kind":"lair","site_id":"bot_lair_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"lair","site_id":"bot_lair_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"lair","site_id":"bot_lair_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"lair","site_id":"bot_lair_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"lair","site_id":"bot_lair_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
BOT_FAULT {"class":"unfair","kind":"lair","site_id":"bot_lair_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"lava_depth","site_id":"bot_lava_depth_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 2 deaths)"}
BOT_FAULT {"class":"unfair","kind":"lava_depth","site_id":"bot_lava_depth_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"lava_depth","site_id":"bot_lava_depth_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"lava_depth","site_id":"bot_lava_depth_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"lava_depth","site_id":"bot_lava_depth_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"lava_depth","site_id":"bot_lava_depth_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"mine","site_id":"bot_mine_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"mine","site_id":"bot_mine_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"mine","site_id":"bot_mine_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"mine","site_id":"bot_mine_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"oubliette","site_id":"bot_oubliette_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"oubliette","site_id":"bot_oubliette_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"oubliette","site_id":"bot_oubliette_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"oubliette","site_id":"bot_oubliette_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"oubliette","site_id":"bot_oubliette_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"ruin_hideout","site_id":"bot_ruin_hideout_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"ruin_hideout","site_id":"bot_ruin_hideout_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"ruin_hideout","site_id":"bot_ruin_hideout_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"ruin_hideout","site_id":"bot_ruin_hideout_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"ruin_hideout","site_id":"bot_ruin_hideout_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"ruin_hideout","site_id":"bot_ruin_hideout_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_SUMMARY {"steady":{"boss_slain":4,"bosses":36,"cleared":4,"deaths":151,"minutes":37.1,"runs":36,"skipped":1,"supplies":244,"untold_deaths":0}}
```

bots_steady_4.log:
```
BOT_FAULT {"class":"unfair","kind":"sewer","site_id":"bot_sewer_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"sewer","site_id":"bot_sewer_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"sewer","site_id":"bot_sewer_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"sewer","site_id":"bot_sewer_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"sewer","site_id":"bot_sewer_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"siege_tunnel","site_id":"bot_siege_tunnel_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"siege_tunnel","site_id":"bot_siege_tunnel_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"siege_tunnel","site_id":"bot_siege_tunnel_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"siege_tunnel","site_id":"bot_siege_tunnel_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"siege_tunnel","site_id":"bot_siege_tunnel_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"siege_tunnel","site_id":"bot_siege_tunnel_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"smugglers_cove","site_id":"bot_smugglers_cove_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"smugglers_cove","site_id":"bot_smugglers_cove_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"smugglers_cove","site_id":"bot_smugglers_cove_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"smugglers_cove","site_id":"bot_smugglers_cove_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"smugglers_cove","site_id":"bot_smugglers_cove_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"smugglers_cove","site_id":"bot_smugglers_cove_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"spire","site_id":"bot_spire_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"spire","site_id":"bot_spire_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 5 deaths)"}
BOT_FAULT {"class":"unfair","kind":"spire","site_id":"bot_spire_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"spire","site_id":"bot_spire_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 17 deaths)"}
BOT_FAULT {"class":"unfair","kind":"spire","site_id":"bot_spire_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 15 deaths)"}
BOT_FAULT {"class":"unfair","kind":"sunken_temple","site_id":"bot_sunken_temple_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 2 deaths)"}
BOT_FAULT {"class":"unfair","kind":"sunken_temple","site_id":"bot_sunken_temple_den_t1_s22_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"sunken_temple","site_id":"bot_sunken_temple_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"sunken_temple","site_id":"bot_sunken_temple_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"sunken_temple","site_id":"bot_sunken_temple_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"sunken_temple","site_id":"bot_sunken_temple_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"vault_library","site_id":"bot_vault_library_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"vault_library","site_id":"bot_vault_library_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"vault_library","site_id":"bot_vault_library_hold_t1_s22_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"vault_library","site_id":"bot_vault_library_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 7 deaths)"}
BOT_FAULT {"class":"unfair","kind":"vault_library","site_id":"bot_vault_library_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"warren","site_id":"bot_warren_den_t1_s21_steady","size":"den","skill":"steady","what":"steady could not clear it (gave_up, 4 deaths)"}
BOT_FAULT {"class":"unfair","kind":"warren","site_id":"bot_warren_hold_t1_s21_steady","size":"hold","skill":"steady","what":"steady could not clear it (gave_up, 3 deaths)"}
BOT_FAULT {"class":"unfair","kind":"warren","site_id":"bot_warren_delve_t3_s21_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_FAULT {"class":"unfair","kind":"warren","site_id":"bot_warren_delve_t3_s22_steady","size":"delve","skill":"steady","what":"steady could not clear it (gave_up, 6 deaths)"}
BOT_SUMMARY {"steady":{"boss_slain":5,"bosses":42,"cleared":5,"deaths":189,"minutes":145.5,"runs":42,"skipped":0,"supplies":356,"untold_deaths":0}}
```

150 rows in rows/1223_051952_dungeons.jsonl
