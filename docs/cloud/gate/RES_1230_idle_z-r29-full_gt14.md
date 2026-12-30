# Result 1230_idle_z-r29-full_gt14 (part, 32 to come, 07:41 UTC, by GT14)
- branch: claude/cloud-z-r29 @ 75c42e4cc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **124 pass, 20 not**; SCRIPT ERROR lines: 24; suites with orphan or leak lines: 20

**Taken by GT14, still to come:** test_home_land, test_home_roads_ridden, test_horology_bells_integrated, test_horsemanship_stables_integrated, test_house_back, test_house_entries, test_house_room, test_houses_ahead, test_hydropower_mills_integrated, test_inn_captions_prose, test_inn_interact_pick, test_input_and_prefs_wiring, test_institutional_realm_hub, test_interact_pick, test_interior_kits_integrated, test_intrigue_integrated, test_item_loop, test_items_valley_live, test_kept_ground, test_knobs, test_l10n_runtime_bridge, test_l10n_string_table, test_ladder_in_play, test_land_haze, test_land_of, test_lands_asked, test_launcher, test_leap_out, test_libraries_press_integrated, test_live_play_fixes_a, test_live_play_fixes_b, test_hamlet_play (again, alone). What is not named is free.
Running now: test_home_land, test_home_roads_ridden

**Nobody asked for this.** With the queue empty GT14 runs, on the newest claude/cloud-z-r29, first the reds of its own rows of 1229_222413_lead-core (are they cured?), then what the profile `full` has beyond `core` (419 suites, the core list leaves them out), in portions by the alphabet. Any request goes before it; a portion not named here is free.
- **`test_db_barrow_traps_e2e` TE2 is still red here, NOT cured by round two** (same row, same figures as on 6cde80064; green on the owner's build). Cause and evidence, for UI: RES_1229_222413_lead-core_gt14.
- `test_another_ground` (a journey opened inside another: 6 of 39,653 places differ, the windmill's body among them): **OLD and by chance**: red on the owner's build with the same row, green here when alone. The windmill's row is missing or there, two rows of `MemoryPlaces` stand elsewhere: an order or a moment that is not always the same when the old journey opens inside the running new one.
- `test_backlog_pois_integrated` P9 (`var_to_bytes` in the test file `test_dg_bodies_steep.gd`, line 49: a hygiene row that reads tests too) and `test_botany_herbalism_integrated` B2.1 (40 biomes where the test counts 37, all 40 valid): **OLD**, the same on the owner's build; the tests are behind.
- **NEW: `test_arm_clear`**, two rows: soldier and knight, bastard longsword, heavy blow from the left: the right upper arm's line lies 1.05 voxels inside the torso at tick 77 (1.0 allowed). Green on the owner's build and on motion's e3ef681b1 (GT3). Which commit: follows.
- `test_country_rim`: its 12 SCRIPT ERRORs are **OLD and the test's** (line 186 asks for the node `ValleyHeightMapShape`; the floor is laid in pieces now, `ValleyHeightMapShape_x_z`; the same 12 on the owner's build), so the rim against his feet is measured by nobody. **New are the rows "from built, as it should be"**: the shipped country is not taken, it is built. By reading that is the stale bake (as test_shipped_cache_fresh SF02) and goes with the lead's rebake; not proved.
- `test_combat_blow_order` BO-07 (the skeleton stands idle at 1.46 m and never strikes): **OLD**, the same figures on the owner's build.
- `test_arm_clear` is green on motion's ad7c07742e and 4c6749555f: it does not come from the motion lane.
- `test_arm_clear` is red on 6cde80064 with the same figures, so it came with a join before it. Runs on the joins of motion e3ef681b1 (1587b934dc) and weapons 1d38ea0a90 (1d38bb625f) follow.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_db_barrow_traps_e2e | 75c42e4c | **red** | 1 | 248 | 4782 | 0 | 0 | 0 |
| test_orientation_live | 75c42e4c | pass | 0 | 302 | 5820 | 0 | 1 | 1 |
| test_actor_fade_and_stick | 75c42e4c | pass | 0 | 44 | 3165 | 0 | 0 | 1 |
| test_every_script_loads | 75c42e4c | pass | 0 | 150 | 3161 | 0 | 0 | 1 |
| test_alpine_hospice_integrated | 75c42e4c | pass | 0 | 86 | 3127 | 0 | 0 | 1 |
| test_amber_coral_integrated | 75c42e4c | pass | 0 | 58 | 3110 | 0 | 0 | 1 |
| test_arcane_academy_integrated | 75c42e4c | pass | 0 | 72 | 3207 | 0 | 0 | 1 |
| test_archaeology_integrated | 75c42e4c | pass | 0 | 66 | 3191 | 0 | 0 | 1 |
| test_archery_militia_integrated | 75c42e4c | pass | 0 | 68 | 3309 | 0 | 0 | 1 |
| test_another_ground | 75c42e4c | **red** | 1 | 274 | 5000 | 0 | 0 | 1 |
| test_arm_clear | 75c42e4c | **red** | 2 | 60 | 3310 | 0 | 0 | 1 |
| test_arms_worn | 75c42e4c | pass | 0 | 44 | 3192 | 0 | 0 | 1 |
| test_arrival_card | 75c42e4c | pass | 0 | 44 | 3152 | 0 | 0 | 1 |
| test_atlas_sheet | 75c42e4c | pass | 0 | 52 | 3115 | 0 | 0 | 1 |
| test_astronomy_omens_integrated | 75c42e4c | pass | 0 | 62 | 3202 | 0 | 0 | 1 |
| test_attribution | 75c42e4c | pass | 0 | 48 | 3152 | 0 | 0 | 1 |
| test_band_view_asks | 75c42e4c | pass | 0 | 44 | 3289 | 0 | 0 | 1 |
| test_backlog_pois_integrated | 75c42e4c | **red** | 1 | 128 | 3302 | 0 | 1 | 1 |
| test_barrow_end | 75c42e4c | pass | 0 | 158 | 4659 | 0 | 0 | 1 |
| test_barrow_halls | 75c42e4c | pass | 0 | 396 | 3763 | 0 | 0 | 1 |
| test_barrow_mouth | 75c42e4c | pass | 0 | 224 | 4526 | 0 | 1 | 1 |
| test_barrow_keeps_him | 75c42e4c | pass | 0 | 526 | 4380 | 0 | 0 | 1 |
| test_barrow_no_standstill | 75c42e4c | pass | 0 | 120 | 4383 | 0 | 0 | 1 |
| test_bestiary_integrated | 75c42e4c | pass | 0 | 50 | 3179 | 0 | 0 | 1 |
| test_biome_fauna | 75c42e4c | pass | 0 | 116 | 4102 | 0 | 1 | 1 |
| test_barrow_ways_round | 75c42e4c | pass | 0 | 282 | 3659 | 0 | 0 | 1 |
| test_body_rules | 75c42e4c | pass | 0 | 58 | 3167 | 0 | 0 | 1 |
| test_biome_looks | 75c42e4c | pass | 0 | 96 | 3186 | 0 | 0 | 1 |
| test_boss_encounters_integrated | 75c42e4c | pass | 0 | 70 | 3188 | 0 | 0 | 1 |
| test_botanical_orangeries_integrated | 75c42e4c | pass | 0 | 68 | 3287 | 0 | 0 | 1 |
| test_botany_herbalism_integrated | 75c42e4c | **red** | 1 | 52 | 3065 | 0 | 0 | 1 |
| test_brawl_cost | 75c42e4c | pass | 0 | 92 | 4857 | 0 | 0 | 1 |
| test_bubble_npc_ai_integrated | 75c42e4c | pass | 0 | 50 | 3161 | 0 | 1 | 1 |
| test_buon_fresco_integrated | 75c42e4c | pass | 0 | 74 | 3301 | 0 | 0 | 1 |
| test_cadastral_domesday_integrated | 75c42e4c | pass | 0 | 72 | 3125 | 0 | 0 | 1 |
| test_calendar_and_console | 75c42e4c | pass | 0 | 46 | 3157 | 0 | 0 | 1 |
| test_camera_lock_mouse | 75c42e4c | pass | 0 | 44 | 3156 | 0 | 0 | 1 |
| test_camp_ground | 75c42e4c | pass | 0 | 166 | 5608 | 0 | 0 | 1 |
| test_border_walk | 75c42e4c | pass | 0 | 785 | 5276 | 0 | 1 | 1 |
| test_campcraft_hearth_integrated | 75c42e4c | pass | 0 | 46 | 3175 | 0 | 1 | 1 |
| test_canopy_fade | 75c42e4c | pass | 0 | 44 | 3290 | 0 | 0 | 1 |
| test_canal_locks_integrated | 75c42e4c | pass | 0 | 76 | 3125 | 0 | 0 | 1 |
| test_caravans_integrated | 75c42e4c | pass | 0 | 78 | 3273 | 0 | 0 | 1 |
| test_caravanserai_integrated | 75c42e4c | pass | 0 | 66 | 3222 | 0 | 0 | 1 |
| test_cartography_integrated | 75c42e4c | pass | 0 | 56 | 3189 | 0 | 0 | 1 |
| test_cathedral_megaproject_integrated | 75c42e4c | pass | 0 | 70 | 3120 | 0 | 0 | 1 |
| test_cave_plants | 75c42e4c | pass | 0 | 44 | 3171 | 0 | 0 | 1 |
| test_ceramics_majolica_integrated | 75c42e4c | pass | 0 | 60 | 3307 | 0 | 0 | 1 |
| test_another_ground (again, alone) | 75c42e4c | pass | 0 | 238 | 4980 | 0 | 0 | 0 |
| test_arm_clear (owner's build) | 86ae5988 | pass | 0 | 62 | 3195 | 0 | 0 | 1 |
| test_botany_herbalism_integrated (owner's build) | 86ae5988 | **red** | 1 | 50 | 3229 | 0 | 0 | 2 |
| test_backlog_pois_integrated (owner's build) | 86ae5988 | **red** | 1 | 126 | 3145 | 0 | 1 | 2 |
| test_chandlers_perfumery_integrated | 75c42e4c | pass | 0 | 60 | 3292 | 0 | 0 | 1 |
| test_another_ground (owner's build) | 86ae5988 | **red** | 1 | 230 | 4824 | 0 | 1 | 0 |
| test_chivalric_orders_integrated | 75c42e4c | pass | 0 | 62 | 3310 | 0 | 0 | 1 |
| test_character_creator | 75c42e4c | pass | 0 | 148 | 5573 | 0 | 0 | 1 |
| test_collision_stream_alone | 75c42e4c | pass | 0 | 44 | 3152 | 0 | 0 | 1 |
| test_combat_blow_order | 75c42e4c | **red** | 1 | 154 | 4468 | 0 | 0 | 1 |
| test_combat_feel_integrated | 75c42e4c | pass | 0 | 44 | 3170 | 0 | 1 | 1 |
| test_combat_impact_feel | 75c42e4c | pass | 0 | 42 | 3297 | 0 | 0 | 1 |
| test_city_hours | 75c42e4c | pass | 0 | 350 | 4859 | 0 | 0 | 1 |
| test_combat_profiles | 75c42e4c | pass | 0 | 44 | 3161 | 0 | 0 | 1 |
| test_combat_rules | 75c42e4c | pass | 0 | 46 | 3170 | 0 | 0 | 1 |
| test_combat_live_rules | 75c42e4c | pass | 0 | 120 | 4404 | 0 | 0 | 1 |
| test_companion_retinue_integrated | 75c42e4c | pass | 0 | 46 | 3171 | 0 | 1 | 1 |
| test_coop_net_integrated | 75c42e4c | pass | 0 | 48 | 3162 | 0 | 0 | 1 |
| test_country_biomes | 75c42e4c | pass | 0 | 2 | 0 | 0 | 0 | 1 |
| test_country_ahead | 75c42e4c | pass | 0 | 152 | 3314 | 0 | 0 | 1 |
| test_country_holds | 75c42e4c | pass | 0 | 562 | 7556 | 0 | 0 | 1 |
| test_country_kept | 75c42e4c | pass | 0 | 594 | 4737 | 0 | 1 | 1 |
| test_country_rim | 75c42e4c | **red** | 1 | 252 | 4859 | 12 | 0 | 1 |
| test_country_settings | 75c42e4c | pass | 0 | 232 | 3359 | 0 | 0 | 1 |
| test_country_plants | 75c42e4c | pass | 0 | 1059 | 5852 | 0 | 0 | 1 |
| test_country_year | 75c42e4c | pass | 0 | 595 | 4899 | 0 | 0 | 1 |
| test_arm_clear (on motion's ad7c07742e) | ad7c0774 | pass | 0 | 72 | 3175 | 0 | 0 | 2 |
| test_arm_clear (on motion's 4c6749555f) | 4c674955 | pass | 0 | 70 | 3175 | 0 | 0 | 2 |
| test_country_rim (owner's build) | 86ae5988 | **red** | 0 | 252 | 4773 | 12 | 1 | 1 |
| test_combat_blow_order (owner's build) | 86ae5988 | **red** | 1 | 124 | 4236 | 0 | 1 | 2 |
| test_cover | 75c42e4c | pass | 0 | 118 | 3154 | 0 | 0 | 1 |
| test_coverage | 75c42e4c | pass | 0 | 46 | 3147 | 0 | 0 | 1 |
| test_craft_guilds_integrated | 75c42e4c | pass | 0 | 58 | 3275 | 0 | 0 | 1 |
| test_crafting_integrated | 75c42e4c | pass | 0 | 44 | 3248 | 0 | 0 | 1 |
| test_creature_voices | 75c42e4c | pass | 0 | 114 | 4338 | 0 | 1 | 1 |
| test_creatures | 75c42e4c | pass | 0 | 110 | 3170 | 0 | 1 | 1 |
| test_culinary_integrated | 75c42e4c | pass | 0 | 60 | 3284 | 0 | 0 | 1 |
| test_culture_order | 75c42e4c | pass | 0 | 46 | 3150 | 0 | 0 | 1 |
| test_defeat_order | 75c42e4c | pass | 0 | 2 | 0 | 0 | 0 | 1 |
| test_culture_forms | 75c42e4c | pass | 0 | 110 | 3179 | 0 | 0 | 1 |
| test_directional_live | 75c42e4c | pass | 0 | 44 | 3295 | 0 | 0 | 1 |
| test_directional_hud | 75c42e4c | pass | 0 | 114 | 4535 | 0 | 0 | 1 |
| test_distilleries_integrated | 75c42e4c | pass | 0 | 60 | 3288 | 0 | 0 | 1 |
| test_door_burn | 75c42e4c | pass | 0 | 92 | 3182 | 0 | 0 | 1 |
| test_dry_after_water | 75c42e4c | pass | 0 | 124 | 4304 | 0 | 0 | 1 |
| test_dungeon_puzzles_integrated | 75c42e4c | pass | 0 | 46 | 3165 | 0 | 1 | 1 |
| test_dungeon_polish_integrated | 75c42e4c | pass | 0 | 132 | 5291 | 0 | 0 | 1 |
| test_dynamic_quests | 75c42e4c | pass | 0 | 2 | 0 | 0 | 0 | 1 |
| test_elbows | 75c42e4c | pass | 0 | 104 | 3298 | 0 | 0 | 1 |
| test_election_campaign_sim | 75c42e4c | pass | 0 | 2 | 0 | 0 | 0 | 1 |
| test_emergent_contracts_integrated | 75c42e4c | pass | 0 | 42 | 3249 | 0 | 0 | 1 |
| test_every_place_stands | 75c42e4c | pass | 0 | 314 | 5032 | 0 | 0 | 1 |
| test_dungeon_roster | 75c42e4c | pass | 0 | 526 | 3616 | 0 | 0 | 1 |
| test_every_place_stands_c | 75c42e4c | pass | 0 | 404 | 5000 | 0 | 0 | 1 |
| test_every_place_stands_b | 75c42e4c | pass | 0 | 428 | 5099 | 0 | 0 | 1 |
| test_arm_clear (on 6cde80064) | 6cde8006 | **red** | 2 | 60 | 3283 | 0 | 0 | 1 |
| test_extra_screens | 75c42e4c | pass | 0 | 48 | 3161 | 0 | 0 | 1 |
| test_far_water | 75c42e4c | pass | 0 | 138 | 3151 | 0 | 0 | 2 |
| test_far_words | 75c42e4c | pass | 0 | 142 | 3274 | 0 | 0 | 1 |
| test_fauna_ecology_integrated | 75c42e4c | **red** | 1 | 50 | 3258 | 0 | 0 | 1 |
| test_feelings | 75c42e4c | pass | 0 | 42 | 3148 | 0 | 0 | 1 |
| test_arm_clear (on 1587b934dc) | 1587b934 | pass | 0 | 60 | 3178 | 0 | 0 | 1 |
| test_festivals_integrated | 75c42e4c | pass | 0 | 54 | 3294 | 0 | 0 | 1 |
| test_figure_bones | 75c42e4c | pass | 0 | 46 | 3176 | 0 | 0 | 1 |
| test_arm_clear (on 1d38bb625f) | 1d38bb62 | **red** | 2 | 58 | 3183 | 0 | 0 | 1 |
| test_figure_sculpt | 75c42e4c | pass | 0 | 50 | 3177 | 0 | 0 | 1 |
| test_arm_clear (on 1d38ea0a90) | 1d38ea0a | **red** | 2 | 58 | 3183 | 0 | 0 | 2 |
| test_first_calls | 75c42e4c | pass | 0 | 54 | 4123 | 0 | 0 | 2 |
| test_finished_houses | 75c42e4c | pass | 0 | 88 | 3633 | 0 | 0 | 1 |
| test_flagon_first_minute | 75c42e4c | pass | 0 | 106 | 5117 | 0 | 1 | 1 |
| test_first_look | 75c42e4c | pass | 0 | 154 | 4706 | 0 | 0 | 1 |
| test_followups | 75c42e4c | pass | 0 | 66 | 4784 | 0 | 0 | 1 |
| test_forestry_glassworks_integrated | 75c42e4c | pass | 0 | 56 | 3084 | 0 | 0 | 1 |
| test_fp_ribbon | 75c42e4c | pass | 0 | 48 | 3336 | 0 | 0 | 1 |
| test_full_world_integration | 75c42e4c | pass | 0 | 54 | 3245 | 0 | 0 | 1 |
| test_gate_roads_clear | 75c42e4c | pass | 0 | 186 | 3207 | 0 | 0 | 1 |
| test_goldsmith_lapidary_integrated | 75c42e4c | pass | 0 | 66 | 3297 | 0 | 0 | 1 |
| test_grand_tournament_integrated | 75c42e4c | pass | 0 | 58 | 3309 | 0 | 0 | 1 |
| test_gauge_depth | 75c42e4c | pass | 0 | 298 | 4690 | 0 | 0 | 1 |
| test_ground_shortcuts | 75c42e4c | pass | 0 | 106 | 3930 | 0 | 0 | 1 |
| test_hamlet_day_e2e | 75c42e4c | pass | 0 | 236 | 4852 | 0 | 1 | 1 |
| test_hamlet_hours | 75c42e4c | pass | 0 | 138 | 3215 | 0 | 0 | 1 |
| test_hamlet_integration | 75c42e4c | pass | 0 | 276 | 5698 | 0 | 0 | 1 |
| test_hamlet_place_name | 75c42e4c | pass | 0 | 154 | 4534 | 0 | 0 | 1 |
| test_hamlet_board | 75c42e4c | pass | 0 | 935 | 5763 | 0 | 1 | 1 |
| test_hand_grip | 75c42e4c | **red** | 1 | 66 | 3338 | 0 | 0 | 1 |
| test_headgear | 75c42e4c | pass | 0 | 126 | 3163 | 0 | 0 | 1 |
| test_heraldry_atlas_integrated | 75c42e4c | pass | 0 | 50 | 3153 | 0 | 0 | 1 |
| test_herds_unseen | 75c42e4c | pass | 0 | 60 | 3171 | 0 | 0 | 1 |
| test_hero_look | 75c42e4c | pass | 0 | 46 | 3155 | 0 | 0 | 1 |
| test_hamlet_play | 75c42e4c | **no verdict** | -9 | 548 | 5124 | 0 | 0 | 1 |
| test_arm_clear (on the commit before 61dfa0687f) | e906f480 | pass | 0 | 72 | 3171 | 0 | 0 | 1 |
| test_hand_grip (on the commit before 61dfa0687f) | e906f480 | pass | 0 | 74 | 3226 | 0 | 0 | 2 |
| test_arm_clear (on weapons 61dfa0687f) | 61dfa068 | **red** | 2 | 62 | 3174 | 0 | 0 | 2 |
| test_hand_grip (on weapons 61dfa0687f) | 61dfa068 | **red** | 1 | 68 | 3226 | 0 | 0 | 2 |
| test_home_land_climate | 75c42e4c | pass | 0 | 242 | 4830 | 0 | 0 | 2 |

test_db_barrow_traps_e2e  (75c42e4c):
```
[FAIL] TE2 the stone he throws tears the web and brings a spider down on it; he is unhurt -- 1 of 2 hang, 100 health
SUMMARY: 16/17 PASS, 1 FAIL
```

test_another_ground  (75c42e4c):
```
FAIL and the same when it is opened inside another journey: 6 differ
SUMMARY 1 FAILED
```

test_arm_clear  (75c42e4c):
```
FAILED arm_clear: soldier bastard_longsword heavy left: the right arm's line (upper_arm_r) is 1.05 voxels inside the torso at tick 77 (limit 1.0), its surface (lower_arm_r) 1.14 at tick 77 (limit 1.6)
FAILED arm_clear: knight bastard_longsword heavy left: the right arm's line (upper_arm_r) is 1.05 voxels inside the torso at tick 77 (limit 1.0), its surface (lower_arm_r) 1.14 at tick 77 (limit 1.6)
```

test_backlog_pois_integrated  (75c42e4c):
```
[FAIL] P9 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes across 119 scripts — var_to_bytes:test_dg_bodies_steep.gd:49
=== BACKLOG POIS GATE SUMMARY: 36 passed, 1 failed (82688 ms) -> FAIL ===
```

test_botany_herbalism_integrated  (75c42e4c):
```
[FAIL] B2.1: All 37/37 canonical biomes mapped cleanly with integer weights summing to 10000 bps — biomes=40 valid=40/37
=== BOTANY HERBALISM GATE SUMMARY: 24 passed, 1 failed (7027 ms) -> FAIL ===
```

test_botany_herbalism_integrated owner's build (86ae5988):
```
[FAIL] B2.1: All 37/37 canonical biomes mapped cleanly with integer weights summing to 10000 bps — biomes=40 valid=40/37
=== BOTANY HERBALISM GATE SUMMARY: 24 passed, 1 failed (6972 ms) -> FAIL ===
```

test_backlog_pois_integrated owner's build (86ae5988):
```
[FAIL] P9 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes across 119 scripts — var_to_bytes:test_dg_bodies_steep.gd:49
=== BACKLOG POIS GATE SUMMARY: 36 passed, 1 failed (83055 ms) -> FAIL ===
```

test_another_ground owner's build (86ae5988):
```
FAIL and the same when it is opened inside another journey: 6 differ
SUMMARY 1 FAILED
```

test_combat_blow_order  (75c42e4c):
```
[FAIL] [BO-07] the skeleton's blow falls as its arm comes down -- { "blow": [], "arm_after": 0.0, "awake": true, "state": &"idle", "m": 1.46 }
```

test_country_rim  (75c42e4c):
```
FAIL planted: the shipped mesh taken whole lies off the floor, by 2 cm and more at 133 of 1009 points
FAIL country 1, shipped: from built, as it should be
FAIL country 1, written: from built, as it should be
FAIL country 1, read: from user, as it should be
FAIL country 1 again, shipped: from user, as it should be
FAIL country 1 again, written: from built, as it should be
FAIL country 1 again, read: from user, as it should be
FAIL country 11, shipped: from built, as it should be
FAIL country 11, written: from built, as it should be
FAIL country 11, read: from user, as it should be
COUNTRY RIM: 10 FAILED
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
at: _firm (res://tests/saves/test_country_rim.gd:186)
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
at: _firm (res://tests/saves/test_country_rim.gd:186)
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
at: _firm (res://tests/saves/test_country_rim.gd:186)
```

test_country_rim owner's build (86ae5988):
```
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
at: _firm (res://tests/saves/test_country_rim.gd:186)
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
at: _firm (res://tests/saves/test_country_rim.gd:186)
SCRIPT ERROR: Invalid access to property or key 'shape' on a base object of type 'null instance'.
at: _firm (res://tests/saves/test_country_rim.gd:186)
```

test_combat_blow_order owner's build (86ae5988):
```
[FAIL] [BO-07] the skeleton's blow falls as its arm comes down -- { "blow": [], "arm_after": 0.0, "awake": true, "state": &"idle", "m": 1.46 }
```

test_arm_clear on 6cde80064 (6cde8006):
```
FAILED arm_clear: soldier bastard_longsword heavy left: the right arm's line (upper_arm_r) is 1.05 voxels inside the torso at tick 77 (limit 1.0), its surface (lower_arm_r) 1.14 at tick 77 (limit 1.6)
FAILED arm_clear: knight bastard_longsword heavy left: the right arm's line (upper_arm_r) is 1.05 voxels inside the torso at tick 77 (limit 1.0), its surface (lower_arm_r) 1.14 at tick 77 (limit 1.6)
```

test_fauna_ecology_integrated  (75c42e4c):
```
[FAIL] F2.1: All 37/37 canonical biomes yield valid species tables summing to 10000 bps — biomes=40 valid=40/37
=== FAUNA ECOLOGY GATE SUMMARY: 25 passed, 1 failed (6826 ms) -> FAIL ===
```

test_arm_clear on 1d38bb625f (1d38bb62):
```
FAILED arm_clear: soldier bastard_longsword heavy left: the right arm's line (upper_arm_r) is 1.05 voxels inside the torso at tick 77 (limit 1.0), its surface (lower_arm_r) 1.14 at tick 77 (limit 1.6)
FAILED arm_clear: knight bastard_longsword heavy left: the right arm's line (upper_arm_r) is 1.05 voxels inside the torso at tick 77 (limit 1.0), its surface (lower_arm_r) 1.14 at tick 77 (limit 1.6)
```

test_arm_clear on 1d38ea0a90 (1d38ea0a):
```
FAILED arm_clear: soldier bastard_longsword heavy left: the right arm's line (upper_arm_r) is 1.05 voxels inside the torso at tick 77 (limit 1.0), its surface (lower_arm_r) 1.14 at tick 77 (limit 1.6)
FAILED arm_clear: knight bastard_longsword heavy left: the right arm's line (upper_arm_r) is 1.05 voxels inside the torso at tick 77 (limit 1.0), its surface (lower_arm_r) 1.14 at tick 77 (limit 1.6)
```

test_hand_grip  (75c42e4c):
```
FAILED wrist bastard_longsword light left r: 118 deg at ACTIVE 0.37 (limit 80)
```

test_hamlet_play  (75c42e4c):
```
no FAIL line; last lines:
ValleyWorld arrival: @CharacterBody3D@7119 set down at (523.28, 30.05, 115.86) after 2.1 s
ok   HP2m the matter is said alone: no greeting, news or gossip in the same breath  [[]]
Watard Crumb:
d36197 09:00 day 36197 | By the farmstead: there's wool on the thorns there.
by the farmstead: '[@interact] Look at the trodden pen' (he at (523.0, 29.0, 200.0), it at (522.0, 29.0, 200.0), the place at [52100, 20650])
Somebody wove a pen here out of living branches, for one night. There's wool on every thorn. On a stake hang eleven scraps of ear on a thread, side by side and all with the same notch, the mark of a house in Uliamund. Whoever did it cut as little as possible. There's a rag, too, with salve on it.
d36197 09:00 day 36197 | Hugric, in Uliamund: the notch is a weaver's mark, from Uliamund. Ask whose sheep they are.
```

test_arm_clear on weapons 61dfa0687f (61dfa068):
```
FAILED arm_clear: soldier bastard_longsword heavy left: the right arm's line (upper_arm_r) is 1.05 voxels inside the torso at tick 77 (limit 1.0), its surface (lower_arm_r) 1.14 at tick 77 (limit 1.6)
FAILED arm_clear: knight bastard_longsword heavy left: the right arm's line (upper_arm_r) is 1.05 voxels inside the torso at tick 77 (limit 1.0), its surface (lower_arm_r) 1.14 at tick 77 (limit 1.6)
```

test_hand_grip on weapons 61dfa0687f (61dfa068):
```
FAILED wrist bastard_longsword light left r: 118 deg at ACTIVE 0.37 (limit 80)
```
