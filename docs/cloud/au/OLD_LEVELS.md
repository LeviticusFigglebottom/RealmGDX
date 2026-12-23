# Loudness, peak and joints of every sound that shipped before lane AU

Made by `tools/audio_synth/level_audit.py` (branch claude/cloud-au-mix) on 533491564. BS.1770 loudness, true peak, the joint of loops as decoded. 252 files, 52 outside the plan of `data/audio/mix.json`. None was changed. Worst joints: snore 23.6 dB, goblin_prayer 15.2, fire_torch 13.7, talk_murmur 11.3, amb_tunnel 5.5 dB with a step. The four studio pieces stand 5 to 10 LU above the plan for music.

| Cue | Kind | Whose | s | LUFS | Peak dB | Joint step | Joint dB | Against the plan |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| actor_avian_death | sfx | old | 1.4 | -13.9 | -2.0 |  |  |  |
| actor_avian_hurt | sfx | old | 0.7 | -15.1 | -2.2 |  |  |  |
| actor_beast_death | sfx | old | 1.4 | -16.0 | -1.9 |  |  |  |
| actor_beast_hurt | sfx | old | 0.7 | -14.2 | -2.0 |  |  |  |
| actor_construct_death | sfx | old | 1.5 | -15.2 | -1.7 |  |  |  |
| actor_construct_hurt | sfx | old | 0.7 | -15.9 | -1.9 |  |  |  |
| actor_humanoid_death | sfx | old | 1.3 | -15.8 | -2.1 |  |  |  |
| actor_humanoid_hurt | sfx | old | 0.6 | -17.0 | -2.3 |  |  |  |
| actor_insect_death | sfx | old | 1.1 | -19.6 | -2.0 |  |  |  |
| actor_insect_hurt | sfx | old | 0.6 | -10.0 | -2.1 |  |  |  |
| actor_ooze_death | sfx | old | 1.4 | -14.7 | -1.8 |  |  |  |
| actor_ooze_hurt | sfx | old | 0.7 | -12.6 | -2.1 |  |  |  |
| actor_reptile_death | sfx | old | 1.5 | -12.7 | -2.2 |  |  |  |
| actor_reptile_hurt | sfx | old | 0.8 | -12.0 | -1.9 |  |  |  |
| actor_spirit_death | sfx | old | 1.6 | -12.9 | -2.4 |  |  |  |
| actor_spirit_hurt | sfx | old | 0.8 | -10.5 | -2.2 |  |  |  |
| amb_arcane | amb | old | 22.0 | -24.8 | -12.9 | 0.07 | 0.15 |  |
| amb_arid | amb | old | 22.0 | -24.7 | -12.7 | 0.26 | 0.43 |  |
| amb_cellar | amb | old | 22.0 | -40.5 | -11.7 | 1.06 | 1.83 | loudness -40.5 outside -36.0 to -22.0 |
| amb_chapel | amb | old | 22.0 | -46.3 | -21.7 | 1.03 | 5.91 | loudness -46.3 outside -36.0 to -22.0; joint: step 1.03, jump 5.91 dB |
| amb_coastal | amb | old | 22.0 | -25.0 | -12.1 | 0.15 | 0.52 |  |
| amb_cold | amb | old | 22.0 | -26.3 | -12.5 | 0.37 | 0.46 |  |
| amb_crypt | amb | old | 24.0 | -34.8 | -15.4 | 1.12 | 0.13 |  |
| amb_dark | amb | old | 24.0 | -27.0 | -12.9 | 0.2 | 0.48 |  |
| amb_drains | amb | old | 22.0 | -24.8 | 0.2 | 0.08 | 6.24 | true peak 0.2 above -3.0; joint: step 0.08, jump 6.24 dB |
| amb_gaol | amb | old | 24.0 | -24.8 | 0.2 | 0.3 | 1.85 | true peak 0.2 above -3.0 |
| amb_hall | amb | old | 22.0 | -17.7 | -3.8 | 5.73 | 2.52 | loudness -17.7 outside -36.0 to -22.0 |
| amb_highland | amb | old | 22.0 | -24.1 | -12.2 | 0.22 | 0.38 |  |
| amb_hot | amb | old | 22.0 | -25.2 | -12.6 | 0.16 | 0.47 |  |
| amb_inn | amb | old | 24.0 | -18.0 | -5.3 | 0.56 | 0.03 | loudness -18.0 outside -36.0 to -22.0 |
| amb_shop | amb | old | 20.0 | -36.3 | -7.8 | 0.24 | 0.79 | loudness -36.3 outside -36.0 to -22.0 |
| amb_temperate | amb | old | 22.0 | -25.3 | -12.9 | 0.11 | 0.31 |  |
| amb_tropical | amb | old | 22.0 | -23.5 | -12.3 | 0.11 | 0.3 |  |
| amb_tunnel | amb | old | 20.0 | -32.6 | -10.0 | 9.87 | 5.49 | joint: step 9.87, jump 5.49 dB |
| amb_volcanic | amb | old | 22.0 | -26.3 | -11.8 | 0.29 | 0.28 |  |
| amb_wetland | amb | old | 22.0 | -23.4 | -12.7 | 0.18 | 0.54 |  |
| bars_rattle | sfx | old | 1.2 | -21.7 | -9.8 |  |  |  |
| bat_chitter_1 | sfx | old | 0.7 | -12.0 | -2.8 |  |  |  |
| bat_chitter_2 | sfx | old | 0.7 | -13.2 | -2.4 |  |  |  |
| bat_flap | sfx | old | 1.2 | -35.5 | -19.4 |  |  |  |
| bats_takeoff | sfx | old | 3.48 | -20.3 | -8.8 |  |  |  |
| bird_alarm_1 | sfx | old | 0.7 | -7.9 | -2.5 |  |  | loudness -7.9 outside -42.0 to -9.0 |
| bird_song_1 | sfx | old | 2.4 | -8.7 | -3.3 |  |  | loudness -8.7 outside -42.0 to -9.0 |
| bird_song_2 | sfx | old | 2.4 | -9.6 | -3.2 |  |  |  |
| bird_song_3 | sfx | old | 2.4 | -9.2 | -3.3 |  |  |  |
| boar_grunt_1 | sfx | old | 1.4 | -14.8 | -2.8 |  |  |  |
| boar_grunt_2 | sfx | old | 1.4 | -14.6 | -2.9 |  |  |  |
| boar_snort_1 | sfx | old | 0.5 | -16.5 | -2.3 |  |  |  |
| boar_squeal_1 | sfx | old | 0.9 | -9.0 | -2.1 |  |  |  |
| bone_rattle | sfx | old | 0.88 | -15.5 | -0.1 |  |  | true peak -0.1 above -0.5 |
| bone_snap | sfx | old | 0.6 | -28.5 | -0.7 |  |  |  |
| bug_crawl | sfx | old | 1.48 | -44.0 | -25.0 |  |  | loudness -44.0 outside -42.0 to -9.0 |
| bugs_scatter | sfx | old | 1.2 | -43.4 | -17.2 |  |  | loudness -43.4 outside -42.0 to -9.0 |
| cat_hiss_1 | sfx | old | 0.75 | -11.6 | -1.5 |  |  |  |
| cat_meow_1 | sfx | old | 0.9 | -9.8 | -2.9 |  |  |  |
| cat_meow_2 | sfx | old | 0.9 | -9.6 | -2.9 |  |  |  |
| cat_purr_1 | sfx | old | 2.4 | -22.3 | -3.4 |  |  |  |
| cat_yowl_1 | sfx | old | 0.8 | -10.2 | -2.2 |  |  |  |
| chapel_theme | music | old | 160.08 | -13.4 | -1.4 |  |  | loudness -13.4 outside -23.0 to -19.0; true peak -1.4 above -1.5 |
| cheer | sfx | old | 1.48 | -4.6 | 0.2 |  |  | loudness -4.6 outside -42.0 to -9.0; true peak 0.2 above -0.5; click: begins at 0.416, ends at 0.003 |
| clang_metal | sfx | old | 0.7 | -17.1 | -1.9 |  |  |  |
| cock_crow_1 | sfx | old | 2.0 | -10.0 | -2.2 |  |  |  |
| cock_crow_2 | sfx | old | 2.0 | -11.1 | -2.2 |  |  |  |
| combat_parry | sfx | old | 0.8 | -13.6 | -1.5 |  |  |  |
| cough | sfx | old | 1.0 | -10.0 | 0.8 |  |  | true peak 0.8 above -0.5 |
| cow_bawl_1 | sfx | old | 1.3 | -9.9 | -2.0 |  |  |  |
| cow_low_1 | sfx | old | 1.0 | -11.5 | -3.2 |  |  |  |
| cow_moo_1 | sfx | old | 2.1 | -10.8 | -2.4 |  |  |  |
| cow_moo_2 | sfx | old | 2.1 | -11.2 | -2.5 |  |  |  |
| cow_moo_3 | sfx | old | 2.1 | -11.3 | -2.4 |  |  |  |
| crow_alarm_1 | sfx | old | 1.4 | -11.9 | -2.4 |  |  |  |
| crow_caw_1 | sfx | old | 1.8 | -11.3 | -2.3 |  |  |  |
| crow_caw_2 | sfx | old | 1.8 | -11.4 | -2.4 |  |  |  |
| crow_caw_3 | sfx | old | 1.8 | -12.1 | -2.2 |  |  |  |
| deer_alarm_1 | sfx | old | 0.5 | -16.4 | -2.4 |  |  |  |
| deer_bleat_1 | sfx | old | 0.6 | -13.4 | -3.3 |  |  |  |
| deer_bleat_2 | sfx | old | 0.6 | -13.8 | -3.3 |  |  |  |
| deer_cry_1 | sfx | old | 0.8 | -11.9 | -2.4 |  |  |  |
| dice_rattle | sfx | old | 1.2 | -21.1 | -3.7 |  |  |  |
| dice_throw | sfx | old | 1.0 | -25.5 | -3.6 |  |  |  |
| dog_bark_1 | sfx | old | 1.1 | -15.3 | -2.0 |  |  |  |
| dog_bark_2 | sfx | old | 1.1 | -17.5 | -2.3 |  |  |  |
| dog_bark_3 | sfx | old | 1.1 | -15.0 | -2.2 |  |  |  |
| dog_whine_1 | sfx | old | 1.0 | -10.4 | -3.3 |  |  |  |
| dog_yelp_1 | sfx | old | 0.7 | -15.3 | -2.4 |  |  |  |
| door_close | sfx | old | 1.36 | -26.2 | -4.3 |  |  |  |
| door_locked | sfx | old | 1.0 | -27.2 | -6.5 |  |  |  |
| door_open | sfx | old | 1.6 | -8.2 | 1.4 |  |  | loudness -8.2 outside -42.0 to -9.0; true peak 1.4 above -0.5; click: begins at 0.513, ends at 0.005 |
| drip_1 | sfx | old | 0.6 | -51.8 | -27.5 |  |  | loudness -51.8 outside -42.0 to -9.0 |
| drip_2 | sfx | old | 0.6 | -38.1 | -16.9 |  |  |  |
| drip_3 | sfx | old | 0.6 | -35.2 | -11.8 |  |  |  |
| dungeon_theme | music | old | 180.04 | -13.8 | -1.3 |  |  | loudness -13.8 outside -23.0 to -19.0; true peak -1.3 above -1.5 |
| fire_brazier | loop | old | 10.0 | -24.0 | 0.1 | 0.14 | 0.48 | true peak 0.1 above -2.0 |
| fire_hearth | loop | old | 10.0 | -30.1 | -0.4 | 0.18 | 4.74 | true peak -0.4 above -2.0; joint: step 0.18, jump 4.74 dB |
| fire_torch | loop | old | 8.0 | -38.0 | -2.1 | 0.06 | 13.72 | loudness -38.0 outside -34.0 to -18.0; joint: step 0.06, jump 13.72 dB |
| flies_buzz | loop | old | 6.0 | -22.3 | -4.7 | 0.38 | 1.53 |  |
| fox_bark_1 | sfx | old | 1.2 | -15.1 | -2.6 |  |  |  |
| fox_bark_2 | sfx | old | 1.2 | -16.4 | -2.6 |  |  |  |
| fox_scream_1 | sfx | old | 1.2 | -11.4 | -2.1 |  |  |  |
| goat_alarm_1 | sfx | old | 0.8 | -13.5 | -2.7 |  |  |  |
| goat_bleat_1 | sfx | old | 1.0 | -11.6 | -2.7 |  |  |  |
| goat_bleat_2 | sfx | old | 1.0 | -12.0 | -2.6 |  |  |  |
| goat_bleat_3 | sfx | old | 1.0 | -11.7 | -2.5 |  |  |  |
| goblin_grumble | sfx | old | 1.2 | -15.0 | -4.3 |  |  | click: begins at 0.265, ends at 0.008 |
| goblin_prayer | loop | old | 14.0 | -17.6 | -0.3 | 0.0 | 15.18 | loudness -17.6 outside -34.0 to -18.0; true peak -0.3 above -2.0; joint: step 0.0, jump 15.18 dB |
| groan | sfx | old | 1.28 | -9.7 | -0.4 |  |  | true peak -0.4 above -0.5; click: begins at 0.374, ends at 0.006 |
| hen_alarm_1 | sfx | old | 1.2 | -12.4 | -2.2 |  |  |  |
| hen_cluck_1 | sfx | old | 1.6 | -17.6 | -3.0 |  |  |  |
| hen_cluck_2 | sfx | old | 1.6 | -17.7 | -2.8 |  |  |  |
| hen_cluck_3 | sfx | old | 1.6 | -18.4 | -2.9 |  |  |  |
| hen_croon_1 | sfx | old | 1.0 | -10.3 | -3.3 |  |  |  |
| hit_bone_chitin | sfx | old | 0.6 | -20.0 | -2.1 |  |  |  |
| hit_flesh | sfx | old | 0.5 | -19.5 | -1.9 |  |  |  |
| hit_leather | sfx | old | 0.5 | -18.1 | -1.7 |  |  |  |
| hit_plate | sfx | old | 0.7 | -15.9 | -1.8 |  |  |  |
| hoof_dirt_1 | sfx | old | 0.35 | -16.5 | -2.3 |  |  |  |
| hoof_dirt_2 | sfx | old | 0.35 | -16.3 | -2.4 |  |  |  |
| hoof_dirt_3 | sfx | old | 0.35 | -16.9 | -2.7 |  |  |  |
| hoof_stone_1 | sfx | old | 0.35 | -21.5 | -2.2 |  |  |  |
| hoof_stone_2 | sfx | old | 0.35 | -20.3 | -1.9 |  |  |  |
| hoof_stone_3 | sfx | old | 0.35 | -19.3 | -1.9 |  |  |  |
| hoof_turf_1 | sfx | old | 0.35 | -16.2 | -2.8 |  |  |  |
| hoof_turf_2 | sfx | old | 0.35 | -16.2 | -3.1 |  |  |  |
| hoof_turf_3 | sfx | old | 0.35 | -15.8 | -3.0 |  |  |  |
| hoof_water_1 | sfx | old | 0.45 | -14.7 | -3.4 |  |  |  |
| hoof_water_2 | sfx | old | 0.45 | -14.3 | -2.6 |  |  |  |
| hoof_water_3 | sfx | old | 0.45 | -15.1 | -2.2 |  |  |  |
| hoof_wood_1 | sfx | old | 0.45 | -15.3 | -2.2 |  |  |  |
| hoof_wood_2 | sfx | old | 0.45 | -16.9 | -2.4 |  |  |  |
| hoof_wood_3 | sfx | old | 0.45 | -17.6 | -2.3 |  |  |  |
| horse_alarm_1 | sfx | old | 0.8 | -15.2 | -2.2 |  |  |  |
| horse_breath_1 | sfx | old | 0.45 | -15.9 | -2.9 |  |  |  |
| horse_breath_2 | sfx | old | 0.45 | -15.0 | -2.8 |  |  |  |
| horse_neigh_1 | sfx | old | 2.0 | -11.2 | -1.8 |  |  |  |
| horse_neigh_2 | sfx | old | 1.5 | -11.7 | -2.0 |  |  |  |
| horse_nicker_1 | sfx | old | 1.3 | -14.6 | -2.9 |  |  |  |
| horse_nicker_2 | sfx | old | 1.3 | -15.0 | -2.8 |  |  |  |
| horse_snort_1 | sfx | old | 1.0 | -18.7 | -3.1 |  |  |  |
| horse_squeal_1 | sfx | old | 1.0 | -8.6 | -2.0 |  |  | loudness -8.6 outside -42.0 to -9.0 |
| impact_wood | sfx | old | 0.6 | -18.9 | -2.2 |  |  |  |
| inn_theme | music | old | 150.05 | -16.8 | -5.1 |  |  | loudness -16.8 outside -23.0 to -19.0 |
| innkeeper_polish | loop | old | 6.0 | -18.3 | -0.4 | 0.04 | 2.64 | true peak -0.4 above -2.0 |
| land_stone | sfx | old | 0.68 | -48.1 | -25.0 |  |  | loudness -48.1 outside -42.0 to -9.0 |
| land_wood | sfx | old | 0.68 | -39.8 | -23.1 |  |  |  |
| laugh | sfx | old | 1.6 | -11.5 | -0.1 |  |  | true peak -0.1 above -0.5 |
| matter_corrode | sfx | old | 1.5 | -9.2 | 0.2 |  |  | true peak 0.2 above -0.5 |
| matter_electric_arc | sfx | old | 1.0 | -11.7 | 0.8 |  |  | true peak 0.8 above -0.5 |
| matter_fire_spread | loop | old | 10.0 | -25.0 | -12.1 | 0.17 | 0.48 |  |
| matter_freeze | sfx | old | 1.2 | -9.7 | -2.4 |  |  |  |
| matter_ignite | sfx | old | 1.2 | -14.4 | -2.1 |  |  |  |
| matter_quench_steam | sfx | old | 1.8 | -9.7 | -1.5 |  |  |  |
| matter_sanctity_ward | loop | old | 8.0 | -21.3 | -12.6 | 0.67 | 1.36 |  |
| moth_flutter | sfx | old | 1.0 | -37.8 | -14.7 |  |  |  |
| moth_tap | sfx | old | 0.48 | -23.2 | -0.1 |  |  | true peak -0.1 above -0.5 |
| mug_set | sfx | old | 0.6 | -18.3 | -2.1 |  |  |  |
| mule_bray_1 | sfx | old | 2.5 | -13.3 | -2.3 |  |  |  |
| mule_bray_2 | sfx | old | 2.5 | -13.1 | -2.2 |  |  |  |
| page_turn | sfx | old | 0.8 | -40.3 | -24.1 |  |  |  |
| pig_grunt_1 | sfx | old | 1.6 | -14.5 | -2.9 |  |  |  |
| pig_grunt_2 | sfx | old | 1.6 | -14.5 | -2.8 |  |  |  |
| pig_grunt_3 | sfx | old | 1.6 | -13.2 | -2.8 |  |  |  |
| pig_squeal_1 | sfx | old | 0.9 | -8.1 | -2.1 |  |  | loudness -8.1 outside -42.0 to -9.0 |
| pipe_puff | sfx | old | 1.36 | -13.1 | -2.0 |  |  |  |
| prisoner_mutter | loop | old | 12.0 | -38.5 | -15.0 | 0.13 | 5.8 | loudness -38.5 outside -34.0 to -18.0; joint: step 0.13, jump 5.8 dB |
| rabbit_squeal_1 | sfx | old | 0.6 | -9.5 | -2.7 |  |  |  |
| rabbit_thump_1 | sfx | old | 0.5 | -15.1 | -2.8 |  |  |  |
| rat_nest | loop | old | 8.0 | -16.4 | -5.4 | 0.03 | 1.52 | loudness -16.4 outside -34.0 to -18.0 |
| rat_screech_1 | sfx | old | 0.5 | -8.4 | -2.7 |  |  | loudness -8.4 outside -42.0 to -9.0 |
| rat_skitter | sfx | old | 1.2 | -11.5 | -3.1 |  |  | click: begins at 0.138, ends at 0.010 |
| rat_sniff | sfx | old | 1.0 | -36.9 | -22.4 |  |  |  |
| rat_squeak_1 | sfx | old | 0.6 | -8.8 | 0.3 |  |  | loudness -8.8 outside -42.0 to -9.0; true peak 0.3 above -0.5; click: begins at 0.278, ends at 0.056 |
| rat_squeak_2 | sfx | old | 0.68 | -9.7 | -1.0 |  |  | click: begins at 0.286, ends at 0.007 |
| sheep_alarm_1 | sfx | old | 0.8 | -12.3 | -2.7 |  |  |  |
| sheep_alarm_2 | sfx | old | 0.8 | -13.6 | -2.6 |  |  |  |
| sheep_baa_1 | sfx | old | 1.1 | -11.6 | -2.5 |  |  |  |
| sheep_baa_2 | sfx | old | 1.1 | -12.5 | -2.6 |  |  |  |
| sheep_baa_3 | sfx | old | 1.1 | -12.1 | -2.8 |  |  |  |
| shop_theme | music | old | 130.01 | -12.4 | 0.6 |  |  | loudness -12.4 outside -23.0 to -19.0; true peak 0.6 above -1.5 |
| sip | sfx | old | 1.0 | -12.9 | -0.1 |  |  | true peak -0.1 above -0.5 |
| snore | loop | old | 8.0 | -13.8 | -0.0 | 0.08 | 23.62 | loudness -13.8 outside -34.0 to -18.0; true peak -0.0 above -2.0; joint: step 0.08, jump 23.62 dB |
| spell_air_cast | sfx | old | 0.8 | -12.3 | -2.7 |  |  |  |
| spell_air_impact | sfx | old | 0.9 | -11.6 | -0.9 |  |  |  |
| spell_charge_cast | sfx | old | 0.8 | -12.4 | -1.3 |  |  |  |
| spell_charge_impact | sfx | old | 1.2 | -15.2 | -1.6 |  |  |  |
| spell_cold_cast | sfx | old | 0.9 | -10.2 | -1.0 |  |  |  |
| spell_cold_impact | sfx | old | 1.0 | -11.0 | -2.3 |  |  |  |
| spell_earth_cast | sfx | old | 1.0 | -14.6 | -1.9 |  |  |  |
| spell_earth_impact | sfx | old | 1.1 | -17.6 | -1.6 |  |  |  |
| spell_heat_cast | sfx | old | 0.9 | -13.2 | -2.8 |  |  |  |
| spell_heat_impact | sfx | old | 1.1 | -14.1 | -1.4 |  |  |  |
| spell_mind_cast | sfx | old | 1.0 | -11.0 | -1.9 |  |  |  |
| spell_mind_impact | sfx | old | 1.0 | -13.5 | -2.5 |  |  |  |
| spell_rot_cast | sfx | old | 1.0 | -10.6 | -1.3 |  |  |  |
| spell_rot_impact | sfx | old | 1.1 | -10.1 | -1.1 |  |  |  |
| spell_sanctity_cast | sfx | old | 1.1 | -11.4 | -1.9 |  |  |  |
| spell_sanctity_impact | sfx | old | 1.1 | -12.4 | -1.0 |  |  |  |
| spell_water_cast | sfx | old | 0.9 | -10.0 | -1.7 |  |  |  |
| spell_water_impact | sfx | old | 1.1 | -14.3 | -1.4 |  |  |  |
| spider_hiss_1 | sfx | old | 1.0 | -11.4 | -3.2 |  |  |  |
| spider_scuttle | sfx | old | 0.8 | -29.8 | -8.2 |  |  |  |
| spider_shriek_1 | sfx | old | 0.7 | -12.4 | -1.9 |  |  |  |
| splash | sfx | old | 0.8 | -19.8 | -3.2 |  |  |  |
| stag_roar_1 | sfx | old | 2.4 | -11.5 | -2.3 |  |  |  |
| step_cloven_1 | sfx | old | 0.2 | -15.0 | -3.2 |  |  |  |
| step_cloven_2 | sfx | old | 0.2 | -15.1 | -3.4 |  |  |  |
| step_cloven_3 | sfx | old | 0.2 | -14.7 | -3.2 |  |  |  |
| step_dirt_1 | sfx | old | 0.48 | -38.3 | -17.3 |  |  |  |
| step_dirt_2 | sfx | old | 0.48 | -33.4 | -9.1 |  |  |  |
| step_grass | sfx | old | 0.5 | -12.0 | -1.8 |  |  |  |
| step_heavy_1 | sfx | old | 0.35 | -15.1 | -3.1 |  |  |  |
| step_heavy_2 | sfx | old | 0.35 | -15.6 | -3.1 |  |  |  |
| step_paw_1 | sfx | old | 0.16 | -15.7 | -3.4 |  |  |  |
| step_paw_2 | sfx | old | 0.16 | -15.5 | -3.5 |  |  |  |
| step_paw_3 | sfx | old | 0.16 | -15.6 | -3.4 |  |  |  |
| step_stone_1 | sfx | old | 0.48 | -29.0 | -5.9 |  |  | click: begins at 0.132, ends at 0.002 |
| step_stone_2 | sfx | old | 0.48 | -44.1 | -23.8 |  |  | loudness -44.1 outside -42.0 to -9.0 |
| step_stone_3 | sfx | old | 0.48 | -37.6 | -17.7 |  |  |  |
| step_water_1 | sfx | old | 0.6 | -41.1 | -22.7 |  |  |  |
| step_water_2 | sfx | old | 0.6 | -21.9 | -3.0 |  |  | click: begins at 0.147, ends at 0.003 |
| step_wood_1 | sfx | old | 0.48 | -26.6 | -5.3 |  |  |  |
| step_wood_2 | sfx | old | 0.48 | -26.2 | -7.0 |  |  | click: begins at 0.420, ends at 0.009 |
| step_wood_3 | sfx | old | 0.48 | -70.0 | -52.7 |  |  | loudness -70.0 outside -42.0 to -9.0 |
| talk_murmur | loop | old | 12.0 | -25.3 | -7.2 | 0.03 | 11.32 | joint: step 0.03, jump 11.32 dB |
| thud_cloth | sfx | old | 0.5 | -15.9 | -2.5 |  |  |  |
| trader_hum | sfx | old | 2.0 | -8.7 | -0.4 |  |  | loudness -8.7 outside -42.0 to -9.0; true peak -0.4 above -0.5 |
| ui_click | sfx | old | 0.3 | -22.5 | -3.6 |  |  |  |
| ui_coin_clink | sfx | old | 0.6 | -12.8 | -2.7 |  |  |  |
| ui_level_unlock | sfx | old | 1.2 | -12.7 | -2.3 |  |  |  |
| ui_notice_chime | sfx | old | 0.9 | -14.8 | -2.8 |  |  |  |
| ui_panel_close | sfx | old | 0.4 | -19.1 | -3.2 |  |  |  |
| ui_panel_open | sfx | old | 0.5 | -13.3 | -3.2 |  |  |  |
| water_lap | loop | old | 10.0 | -34.7 | -13.8 | 0.32 | 6.44 | loudness -34.7 outside -34.0 to -18.0; joint: step 0.32, jump 6.44 dB |
| water_seep | loop | old | 8.0 | -40.0 | -15.8 | 0.08 | 7.08 | loudness -40.0 outside -34.0 to -18.0; joint: step 0.08, jump 7.08 dB |
| water_stream | loop | old | 10.0 | -25.7 | -7.1 | 0.18 | 0.8 |  |
| wing_flap_1 | sfx | old | 0.75 | -16.9 | -3.3 |  |  |  |
| wing_flutter_1 | sfx | old | 0.9 | -17.7 | -3.2 |  |  |  |
| wolf_growl_1 | sfx | old | 1.2 | -11.7 | -2.4 |  |  |  |
| wolf_growl_2 | sfx | old | 1.2 | -11.8 | -2.5 |  |  |  |
| wolf_howl_1 | sfx | old | 3.6 | -11.5 | -2.4 |  |  |  |
| wolf_howl_2 | sfx | old | 3.6 | -12.8 | -2.5 |  |  |  |
| wolf_snarl_1 | sfx | old | 0.6 | -12.4 | -2.2 |  |  |  |
| wolf_snarl_2 | sfx | old | 0.6 | -13.7 | -2.2 |  |  |  |
| wolf_whimper_1 | sfx | old | 1.7 | -14.9 | -2.8 |  |  |  |
| wolf_yelp_1 | sfx | old | 0.7 | -14.9 | -2.3 |  |  |  |
| wpn_ranged_release | sfx | old | 0.6 | -14.6 | -1.8 |  |  |  |
| wpn_swing_blade | sfx | old | 0.5 | -12.8 | -2.7 |  |  |  |
| wpn_swing_blunt | sfx | old | 0.6 | -14.8 | -2.2 |  |  |  |
| wpn_swing_heavy | sfx | old | 0.7 | -13.7 | -1.8 |  |  |  |
| wpn_swing_polearm | sfx | old | 0.7 | -13.5 | -2.1 |  |  |  |
| wpn_swing_short | sfx | old | 0.4 | -13.3 | -2.6 |  |  |  |
| wpn_swing_unarmed | sfx | old | 0.4 | -13.2 | -2.4 |  |  |  |
| wpn_thrown_release | sfx | old | 0.5 | -14.4 | -2.7 |  |  |  |
