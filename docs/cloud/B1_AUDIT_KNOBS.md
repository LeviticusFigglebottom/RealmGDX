# B1 appendix: every knob in data/config/schema.json (generated 2026-12-16 by static grep; read with B1_AUDIT.md section 3)

Status: LIVE-valley = read on the valley path from the New Journey overrides. Chronicle-sim = resolved into Chronicle Params/RNG scales (chronicle/src/worldgen.cpp:11-111 or rules.cpp); the abstract sim runs live, the rendered valley does not change. LIVE-inn(store) = read by the inn Bubble store, which gets the validated overrides (inn_evening.gd:1177); the valley PersonStore gets defaults (valley_deeds.gd:74). headless-M9 = M9WorldState.apply_knobs (valley_session.gd:485-486) feeds modules the live scene does not use. client-pref = Settings prefs, not world overrides. defaults-only = reader exists but is fed schema defaults on the live path. bound-not-drawn = only in worldgen.cpp kBind (113-146: "None of them is drawn by Chronicle yet"). UNREAD = no reader outside menu/tests/tools.

Every knob has a row in New Journey > Advanced (schema_config.gd:1108-1110; filter "all" shows hidden too); all World-scope overrides travel main_menu.gd:913-914 -> launcher.gd:1411-1414 -> living_valley.gd:470-482 -> valley_session.gd:452,479.

| knob | tier | scope | status | reading site(s) |
|---|---|---|---|---|
| world.seed | basic | world | LIVE (as the session seed, not as a knob) | main_menu.gd:912 active_seed -> living_valley.gd:179-180, Chronicle create_with seed |
| world.size | basic | world | Chronicle-sim | worldgen.cpp:14 worldgen.cpp:15 |
| world.size_km | advanced | world | Chronicle-sim | worldgen.cpp:15 |
| world.aspect | advanced | world | UNREAD |  |
| world.landmass | basic | world | Chronicle-sim | worldgen.cpp:25 |
| world.sea_level | advanced | world | Chronicle-sim | worldgen.cpp:42 |
| world.mountainousness | basic | world | Chronicle-sim | worldgen.cpp:43 |
| world.river_density | advanced | world | UNREAD |  |
| world.lake_density | advanced | world | UNREAD |  |
| world.climate | basic | world | UNREAD |  |
| world.climate_spread | basic | world | UNREAD |  |
| world.climate_axis | advanced | world | UNREAD |  |
| world.rainfall | advanced | world | Chronicle-sim | worldgen.cpp:44 |
| world.resource_richness | advanced | world | Chronicle-sim | worldgen.cpp:45 |
| world.wilderness_share | advanced | world | Chronicle-sim | worldgen.cpp:46 |
| world.dungeon_density | basic | world | UNREAD |  |
| world.poi_density | advanced | world | bound-not-drawn | worldgen.cpp:132 |
| world.province_scale | advanced | world | UNREAD |  |
| biomes.enabled | advanced | world | UNREAD |  |
| biomes.weights | advanced | world | UNREAD |  |
| biomes.target_count | basic | world | UNREAD |  |
| biomes.patch_scale_km | advanced | world | UNREAD |  |
| biomes.climate_fidelity | advanced | world | UNREAD |  |
| biomes.edge_blend_m | advanced | world | UNREAD |  |
| biomes.overlay_rate | advanced | world | UNREAD |  |
| biomes.quirk_intensity | advanced | world | bound-not-drawn | worldgen.cpp:132 |
| biomes.dynamic_overlays | advanced | world | UNREAD |  |
| settlement.density | basic | world | Chronicle-sim | worldgen.cpp:19 rules.cpp:283 |
| settlement.size_distribution | advanced | world | Chronicle-sim | worldgen.cpp:23 |
| settlement.max_tier | advanced | world | Chronicle-sim | worldgen.cpp:26 |
| settlement.growth_rate | advanced | world | Chronicle-sim | worldgen.cpp:28 |
| settlement.walls_threshold | advanced | world | UNREAD |  |
| settlement.firebreak_density | advanced | world | UNREAD |  |
| people.notable_density | advanced | world | Chronicle-sim | worldgen.cpp:29 |
| people.trait_spread | advanced | world | Chronicle-sim | worldgen.cpp:30 |
| people.talent_spread | advanced | world | UNREAD |  |
| people.faith_diversity | advanced | world | UNREAD |  |
| people.quirk_count | advanced | world | UNREAD |  |
| people.rumor_speed | advanced | world | Chronicle-sim/LIVE-inn(store) | worldgen.cpp:96 people/people_sim.gd:321 |
| people.memory_cap | hidden | world | UNREAD |  |
| people.name_style | advanced | world | UNREAD |  |
| people.demography_rate | advanced | world | Chronicle-sim | worldgen.cpp:31 |
| people.migration_rate | advanced | world | Chronicle-sim | worldgen.cpp:89 |
| people.opinion_volatility | advanced | world | Chronicle-sim/LIVE-inn(store) | worldgen.cpp:95 people/deed_judge.gd:118 |
| people.deceit_rate | advanced | world | LIVE-inn(store) | people/people_sim.gd:353 |
| people.schedule_jitter | advanced | world | Chronicle-sim/LIVE-inn(store) | worldgen.cpp:97 worldgen.cpp:98 people/people_sim.gd:181 |
| people.uniqueness_strictness | advanced | world | UNREAD |  |
| culture.count | advanced | world | Chronicle-sim | worldgen.cpp:63 |
| culture.style_spread | advanced | world | UNREAD |  |
| culture.biome_adaptation | advanced | world | UNREAD |  |
| economy.goods_set | advanced | world | UNREAD |  |
| economy.volatility | advanced | world | Chronicle-sim | worldgen.cpp:32 |
| economy.caravan_density | advanced | world | Chronicle-sim | worldgen.cpp:35 |
| economy.road_decay | advanced | world | UNREAD |  |
| economy.price_band | hidden | world | Chronicle-sim | worldgen.cpp:34 |
| economy.starting_wealth | advanced | world | Chronicle-sim | worldgen.cpp:33 |
| politics.realm_structure | basic | world | macro -> writes politics.* (Chronicle-sim) | schema_config.gd:320-321 |
| politics.realm_count | advanced | world | Chronicle-sim | worldgen.cpp:56 |
| politics.minor_realms | advanced | world | Chronicle-sim | worldgen.cpp:57 |
| politics.max_realm_share | advanced | world | Chronicle-sim | worldgen.cpp:36 |
| politics.admin_capacity_mult | advanced | world | Chronicle-sim | worldgen.cpp:37 |
| politics.plot_rate | advanced | world | Chronicle-sim/LIVE-inn(store) | worldgen.cpp:38 people/notables/notables_v2_sim.gd:488 |
| politics.war_frequency | advanced | world | Chronicle-sim | worldgen.cpp:39 |
| politics.war_curve | advanced | world | Chronicle-sim | worldgen.cpp:24 |
| politics.diplomacy_rate | advanced | world | Chronicle-sim | worldgen.cpp:102 |
| politics.revolt_response | advanced | world | Chronicle-sim | worldgen.cpp:101 |
| politics.policy_churn | advanced | world | UNREAD |  |
| politics.succession_crisis_rate | advanced | world | Chronicle-sim/LIVE-inn(store) | worldgen.cpp:104 people/notables/notables_v2_sim.gd:495 |
| politics.law_harshness | advanced | world | Chronicle-sim/LIVE-inn(store) | worldgen.cpp:105 dialogue/dialogue_context.gd:153 people/notables/notables_v2_sim.gd:474 |
| politics.succession_laws | advanced | world | Chronicle-sim | worldgen.cpp:58 worldgen.cpp:59 |
| politics.government_mix | advanced | world | UNREAD |  |
| politics.independents | advanced | world | UNREAD |  |
| politics.colony_founding | advanced | world | Chronicle-sim | worldgen.cpp:106 |
| factions.guilds | advanced | world | UNREAD |  |
| factions.cults | advanced | world | UNREAD |  |
| factions.bandits | advanced | world | UNREAD |  |
| factions.orders | advanced | world | UNREAD |  |
| factions.monster_tribes | advanced | world | UNREAD |  |
| history.epoch_years | basic | world | UNREAD |  |
| history.start_mode | basic | world | UNREAD |  |
| history.snapshot_interval_years | hidden | world | UNREAD |  |
| sim.dynamism | basic | world | Chronicle-sim | worldgen.cpp:40 |
| sim.injector_rate | advanced | world | Chronicle-sim | worldgen.cpp:41 |
| sim.injector_set | advanced | world | Chronicle-sim | worldgen.cpp:60 worldgen.cpp:61 |
| sim.stagnation_guard | advanced | world | UNREAD |  |
| chronicle.importance_threshold | advanced | world | UNREAD |  |
| magic.fire_spread_in_towns | basic | world | Chronicle-sim | worldgen.cpp:51 |
| magic.fire_spread_rate | advanced | world | Chronicle-sim/LIVE-inn(store) | worldgen.cpp:48 scenes/inn/inn_evening.gd:662 |
| sim.fire_response | basic | world | Chronicle-sim/LIVE-inn(store)/defaults-only | worldgen.cpp:53 scenes/inn/inn_bubble.gd:192 scenes/valley/valley_spell_caster.gd:62 |
| sim.fire_response_delay_s | advanced | world | LIVE-inn(store)/defaults-only | scenes/inn/inn_bubble.gd:191 scenes/valley/valley_spell_caster.gd:62 |
| sim.fire_brigade_share | advanced | world | Chronicle-sim | worldgen.cpp:47 |
| sim.firebreak_demolition | advanced | world | Chronicle-sim | worldgen.cpp:52 |
| sim.town_fire_rate | advanced | world | Chronicle-sim | worldgen.cpp:108 |
| sim.rebuild_rate | advanced | world | Chronicle-sim | worldgen.cpp:50 |
| sim.fire_lethality | advanced | world | Chronicle-sim | worldgen.cpp:49 |
| time.day_length_min | basic | world | LIVE-valley/LIVE-inn(store) | world/clock/valley_clock_hooks.gd:43 scenes/inn/inn_bubble.gd:193 |
| time.travel_compression | advanced | world | UNREAD |  |
| time.rest_compression | advanced | world | LIVE-inn(store) | scenes/inn/inn_bubble.gd:194 |
| time.days_per_season | advanced | world | Chronicle-sim | worldgen.cpp:70 |
| time.start_season | basic | world | UNREAD |  |
| weather.variability | advanced | world | bound-not-drawn | worldgen.cpp:136 |
| weather.severity | advanced | world | UNREAD |  |
| weather.biome_specials | advanced | world | UNREAD |  |
| weather.seasons | advanced | world | UNREAD |  |
| monsters.pressure | basic | world | bound-not-drawn | worldgen.cpp:121 |
| monsters.species_set | advanced | world | UNREAD |  |
| monsters.lair_growth | advanced | world | UNREAD |  |
| monsters.raid_rate | advanced | world | bound-not-drawn | worldgen.cpp:121 |
| monsters.undead | advanced | world | UNREAD |  |
| monsters.night_bonus | advanced | world | UNREAD |  |
| magic.prevalence | basic | world | bound-not-drawn | worldgen.cpp:139 |
| magic.npc_casters | advanced | world | headless-M9 | magic/m9_caster_law_morph.gd:255 |
| magic.backlash | advanced | world | LIVE-inn(store)/headless-M9/defaults-only | magic/magic_system.gd:39 magic/m9_spell_composer.gd:500 scenes/valley/valley_spell_caster.gd:61 |
| magic.schools | advanced | world | LIVE-inn(store)/headless-M9/defaults-only | magic/magic_system.gd:38 magic/m9_spell_composer.gd:505 scenes/valley/valley_spell_caster.gd:513 |
| magic.legality | advanced | world | UNREAD |  |
| magic.wild_surges | advanced | world | bound-not-drawn | worldgen.cpp:139 |
| magic.cell_cap | hidden | machine | LIVE-inn(store)/headless-M9/defaults-only | magic/magic_system.gd:39 magic/m9_spell_composer.gd:495 scenes/valley/valley_spell_caster.gd:60 |
| combat.style | basic | player | LIVE-inn(store)/headless-M9/client-pref/defaults-only | scenes/inn/inn_evening.gd:1266 scenes/inn/player_prefs.gd:14 magic/m9_world_state.gd:104 |
| combat.directional_assist | advanced | player | defaults-only | actors/player/rig_actor.gd:1238 combat/combat_data.gd:200 |
| combat.difficulty | basic | world | defaults-only | actors/player/rig_actor.gd:1166 combat/combat_data.gd:200 |
| combat.friendly_fire | advanced | world | UNREAD |  |
| combat.permadeath | basic | world | LIVE-valley/LIVE-inn(store) | core/autosave_manager.gd:166 scenes/valley/valley_session.gd:414 scenes/inn/inn_evening.gd:1282 |
| combat.defeat_outcomes | advanced | world | defaults-only | actors/player/rig_actor.gd:1341 combat/combat_data.gd:201 |
| combat.destruction | advanced | world | UNREAD |  |
| combat.hit_stop | advanced | player | defaults-only | actors/player/rig_actor.gd:1211 combat/combat_data.gd:200 |
| combat.autoresolve_variance | advanced | world | Chronicle-sim | worldgen.cpp:103 |
| content.gore | basic | player | LIVE-inn(store)/headless-M9/client-pref/defaults-only | dialogue/dialogue_context.gd:147 dialogue/text_grammar.gd:243 scenes/inn/inn_bubble.gd:302 |
| content.gore_decay_days | advanced | world | UNREAD |  |
| content.dark_places | basic | world | LIVE-inn(store) | people/opening.gd:177 people/opening_director.gd:77 scenes/inn/inn_evening.gd:368 |
| content.dark_events | advanced | world | defaults-only | quests/density_director.gd:118 quests/m5_beat_engine.gd:144 |
| content.whimsy | advanced | world | LIVE-inn(store)/defaults-only | dialogue/dialogue_context.gd:147 combat/combat_data.gd:198 |
| content.variety | advanced | world | bound-not-drawn | worldgen.cpp:129 |
| content.flora_density | advanced | world | bound-not-drawn | worldgen.cpp:133 |
| content.clutter | advanced | world | bound-not-drawn | worldgen.cpp:130 |
| content.age_bias | advanced | world | UNREAD |  |
| content.storeys_max | advanced | world | UNREAD |  |
| content.ruin_frequency | advanced | world | bound-not-drawn | worldgen.cpp:131 |
| dungeon.depth | advanced | world | UNREAD |  |
| dungeon.loop_ratio | advanced | world | UNREAD |  |
| dungeon.set_pieces | advanced | world | UNREAD |  |
| dungeon.era_layers | advanced | world | UNREAD |  |
| dungeon.trap_rate | advanced | world | UNREAD |  |
| dungeon.loot_richness | advanced | world | bound-not-drawn | worldgen.cpp:131 |
| quests.density | basic | world | Chronicle-sim/defaults-only | worldgen.cpp:66 quests/density_director.gd:115 |
| quests.moot_enabled | advanced | world | Chronicle-sim/defaults-only | worldgen.cpp:68 quests/density_director.gd:120 |
| quests.clock_speed | advanced | world | Chronicle-sim/defaults-only | worldgen.cpp:67 quests/m5_beat_engine.gd:142 |
| quests.twist_rate | advanced | world | defaults-only | quests/m5_beat_engine.gd:143 |
| quests.director_strength | advanced | world | defaults-only | quests/density_director.gd:116 |
| quests.journal_hints | advanced | player | UNREAD |  |
| camera.default | basic | player | LIVE-inn(store)/client-pref | scenes/inn/player_prefs.gd:16 core/client_prefs_store.gd:512 scenes/inn/player_prefs.gd:16 |
| player.skill_rate | advanced | world | headless-M9 | progression/weapon_skills.gd:188 |
| player.perk_pace | advanced | world | headless-M9 | progression/weapon_skills.gd:190 |
| player.morphology | advanced | world | headless-M9 | magic/m9_caster_law_morph.gd:250 |
| player.companion_cap | advanced | world | headless-M9 | progression/companion_party.gd:129 |
| player.companion_death | advanced | world | defaults-only | combat/combat_data.gd:198 |
| player.needs | advanced | world | LIVE-valley | scenes/valley/valley_session.gd:453 |
| player.crime_witnesses | advanced | world | LIVE-inn(store) | people/crime_witness.gd:22 |
| player.property_upkeep | advanced | world | headless-M9 | progression/property_deeds.gd:118 |
| player.background_mode | advanced | world | LIVE-inn(store) | people/opening.gd:32 |
| travel.encounter_rate | advanced | world | bound-not-drawn | worldgen.cpp:136 |
| travel.fast_travel | advanced | world | UNREAD |  |
| travel.mounts | advanced | world | UNREAD |  |
| systems.magic | advanced | world | UNREAD |  |
| systems.religion | advanced | world | UNREAD |  |
| systems.plague | advanced | world | UNREAD |  |
| systems.monsters | advanced | world | UNREAD |  |
| systems.migration | advanced | world | UNREAD |  |
| systems.plots | advanced | world | LIVE-inn(store) | people/notables/notables_v2_sim.gd:506 |
| systems.succession_crises | advanced | world | LIVE-inn(store) | people/notables/notables_v2_sim.gd:510 |
| systems.dynamic_roads | advanced | world | UNREAD |  |
| systems.rumor_delay | advanced | world | UNREAD |  |
| systems.weather | advanced | world | UNREAD |  |
| systems.fire_spread | advanced | world | UNREAD |  |
| systems.naval | advanced | world | UNREAD |  |
| perf.bubble_radius_m | hidden | machine | UNREAD |  |
| perf.notable_budget | hidden | world | Chronicle-sim | worldgen.cpp:65 |
| perf.max_settlements | hidden | world | Chronicle-sim | worldgen.cpp:20 |
| perf.matter_radius_m | hidden | machine | defaults-only | scenes/valley/valley_spell_caster.gd:62 |
| rng.salt.sys | advanced | world | Chronicle-sim | worldgen.cpp:77 |
| rng.salt.wg | advanced | world | Chronicle-sim | worldgen.cpp:77 |
| rng.salt.gen | advanced | world | Chronicle-sim | worldgen.cpp:77 |
| rng.salt.dem | advanced | world | Chronicle-sim | worldgen.cpp:77 |
| rng.salt.eco | advanced | world | Chronicle-sim | worldgen.cpp:78 |
| rng.salt.ppl | advanced | world | Chronicle-sim | worldgen.cpp:78 |
| rng.salt.pol | advanced | world | Chronicle-sim | worldgen.cpp:78 |
| rng.salt.inj | advanced | world | Chronicle-sim | worldgen.cpp:78 |
| rng.salt.fire | advanced | world | Chronicle-sim | worldgen.cpp:79 |
| rng.salt.mon | advanced | world | Chronicle-sim | worldgen.cpp:79 |
| rng.salt.qst | advanced | world | Chronicle-sim | worldgen.cpp:79 |
| rng.salt.cnt | advanced | world | Chronicle-sim | worldgen.cpp:79 |
| rng.salt.trv | advanced | world | Chronicle-sim | worldgen.cpp:80 |
| rng.salt.mag | advanced | world | Chronicle-sim | worldgen.cpp:80 |
| quests.reward_scale | advanced | world | bound-not-drawn | worldgen.cpp:127 |
| quests.complication_rate | advanced | world | defaults-only | quests/m5_beat_engine.gd:146 |
| quests.callback_rate | advanced | world | bound-not-drawn | worldgen.cpp:128 |
| quests.lure_rate | advanced | world | UNREAD |  |
| quests.opening_hook | basic | world | LIVE-inn(store)/defaults-only | people/opening_director.gd:74 quests/density_director.gd:121 |
| quests.arrival_director_days | advanced | world | LIVE-inn(store)/defaults-only | people/opening_director.gd:75 quests/density_director.gd:122 |
| dialogue.verbosity | basic | player | LIVE-inn(store) | dialogue/dialogue_context.gd:147 dialogue/text_grammar.gd:246 |
| dialogue.variety | advanced | world | LIVE-inn(store) | dialogue/dialogue_context.gd:147 |
| dialogue.quirk_tics | advanced | world | LIVE-inn(store) | dialogue/dialogue_context.gd:147 |
| dialogue.deed_talk | advanced | world | LIVE-inn(store) | dialogue/dialogue_context.gd:148 dialogue/dialogue_service.gd:191 |
| dialogue.bark_rate | advanced | world | LIVE-inn(store) | dialogue/bark_director.gd:63 dialogue/dialogue_context.gd:148 |
| dialogue.persuasion_difficulty | advanced | world | LIVE-inn(store) | dialogue/dialogue_context.gd:148 dialogue/dialogue_service.gd:692 |
| history.chronicler_bias | advanced | world | bound-not-drawn | worldgen.cpp:133 |
| history.era_min_years | advanced | world | UNREAD |  |
| culture.enabled | advanced | world | UNREAD |  |
| culture.weights | advanced | world | UNREAD |  |
| culture.lore_variety | advanced | world | bound-not-drawn | worldgen.cpp:116 |
| culture.holiday_density | advanced | world | UNREAD |  |
| culture.border_blend | advanced | world | UNREAD |  |
| culture.minor_observances | advanced | world | UNREAD |  |
| settlement.identity_strength | advanced | world | bound-not-drawn | worldgen.cpp:135 |
| start.near_holiday_days | basic | world | LIVE-valley | scenes/valley/journey_start.gd:32 |
| magic.cost_scale | advanced | world | LIVE-inn(store)/headless-M9/defaults-only | magic/magic_system.gd:39 magic/m9_spell_composer.gd:490 scenes/valley/valley_spell_caster.gd:61 |
| magic.will_regen | advanced | world | LIVE-inn(store)/defaults-only | magic/magic_system.gd:41 scenes/valley/valley_spell_caster.gd:61 |
| magic.learning_speed | advanced | world | UNREAD |  |
| magic.spellmaking | advanced | world | UNREAD |  |
| magic.mind_spells | advanced | world | UNREAD |  |
| magic.profane | advanced | world | UNREAD |  |
| magic.lore_density | advanced | world | bound-not-drawn | worldgen.cpp:140 |
| magic.guild_politics | advanced | world | bound-not-drawn | worldgen.cpp:140 |
| magic.witch_hunts | advanced | world | bound-not-drawn | worldgen.cpp:141 |
| magic.ley_density | advanced | world | bound-not-drawn | worldgen.cpp:117 |
| magic.cast_variance | advanced | world | LIVE-inn(store)/defaults-only | magic/magic_system.gd:40 scenes/valley/valley_spell_caster.gd:61 |
| magic.cells_per_second | hidden | machine | LIVE-inn(store)/defaults-only | magic/magic_system.gd:40 scenes/valley/valley_spell_caster.gd:60 |
| magic.npc_cast_budget | hidden | machine | UNREAD |  |
| magic.burning_cells_cap | hidden | machine | LIVE-inn(store)/defaults-only | magic/magic_system.gd:40 scenes/valley/valley_spell_caster.gd:60 |
| combat.arms_level | advanced | world | bound-not-drawn | worldgen.cpp:134 |
| combat.wounds | advanced | world | defaults-only | combat/combat_data.gd:201 |
| combat.npc_mercy | advanced | world | defaults-only | combat/combat_data.gd:201 |
| combat.max_attackers | advanced | world | UNREAD |  |
| combat.durability | advanced | world | UNREAD |  |
| combat.helmet_vision | advanced | player | UNREAD |  |
| monsters.migration_rate | advanced | world | bound-not-drawn | worldgen.cpp:122 |
| monsters.sim_coupling | advanced | world | bound-not-drawn | worldgen.cpp:124 |
| monsters.recolonize_years | advanced | world | UNREAD |  |
| monsters.named_rate | advanced | world | UNREAD |  |
| monsters.brood_pulse | advanced | world | UNREAD |  |
| monsters.harvest_display | advanced | player | UNREAD |  |
| monsters.growth_cadence | advanced | world | UNREAD |  |
| settlement.district_contrast | advanced | world | UNREAD |  |
| settlement.seat_grandeur | advanced | world | UNREAD |  |
| settlement.rural_spread | advanced | world | UNREAD |  |
| content.history_marks | advanced | world | UNREAD |  |
| crafting.complexity | advanced | player | headless-M9 | magic/m9_alchemy_forge.gd:148 |
| crafting.variance | advanced | world | bound-not-drawn | worldgen.cpp:142 |
| crafting.discovery | advanced | world | UNREAD |  |
| crafting.spoilage | advanced | world | UNREAD |  |
| crafting.buff_strength | advanced | world | UNREAD |  |
| crafting.power_cap | advanced | world | UNREAD |  |
| crafting.max_quirks | advanced | world | UNREAD |  |
| crafting.regional_spread | advanced | world | bound-not-drawn | worldgen.cpp:142 |
| crafting.resource_personality | advanced | world | UNREAD |  |
| crafting.lore_density | advanced | world | bound-not-drawn | worldgen.cpp:143 |
| crafting.feast_impact | advanced | world | bound-not-drawn | worldgen.cpp:143 |
| crafting.station_required | advanced | world | UNREAD |  |
| crafting.promoted_cap | advanced | world | UNREAD |  |
| crafting.settlement_item_cap | advanced | world | UNREAD |  |
| crafting.cold_short | advanced | world | UNREAD |  |
| player.gather_yield | advanced | world | bound-not-drawn | worldgen.cpp:144 |
| monsters.fauna_density | advanced | world | Chronicle-sim | worldgen.cpp:69 |
| player.farm_variance | advanced | world | bound-not-drawn | worldgen.cpp:144 |
| content.lock_rate | advanced | world | UNREAD |  |
| people.hardship_imprint | advanced | world | UNREAD |  |
| politics.election_volatility | advanced | world | LIVE-inn(store) | people/notables/notables_v2_sim.gd:481 |
| people.disease_virulence | advanced | world | bound-not-drawn | worldgen.cpp:145 |
| tone.audio_variety | advanced | player | UNREAD |  |
| player.gamble_luck | advanced | world | bound-not-drawn | worldgen.cpp:145 |
| perf.quality | advanced | machine | UNREAD |  |
| perf.lod_ring_m | hidden | machine | UNREAD |  |
| perf.light_pool | hidden | machine | UNREAD |  |
| perf.flora_draw_scale | hidden | machine | UNREAD |  |
| rng.salt.crf | advanced | world | Chronicle-sim | worldgen.cpp:80 |
| rng.salt.plr | advanced | world | Chronicle-sim | worldgen.cpp:80 |
