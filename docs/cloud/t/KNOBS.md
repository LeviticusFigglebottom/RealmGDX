# KNOBS: what every setting of New Journey does, and where a player meets it (cloud T, SPEC_LEDGER P88, V02)

The words a player reads are `data/config/journey_words.json`; what is not on the page, and why, is
`data/ui/out_of_play.json`; `tools/config_reach/config_reach.py check` holds both to the schema (R7 to R11, each with a
planted fault in its pytest). Counts below: 115 valley, 72 realm, 55 off the page, 32 country, 20 crown.

- **valley**: met walking. **realm**: the realm's life round the player; it reaches the valley as news, prices, caravans
  and who rules. **crown**: only when the player rules, pays or refuses. **country**: only with the wide country
  (`REALM_REGION=1`), and shown only then. **off the page**: nothing a player meets reads it.
- No default and no preset value was changed. A journey left alone is the journey it was.

## The first page

Eight settings (`first_page`), chosen by what they change in the walked valley: `combat.difficulty`, `combat.permadeath`,
`player.needs`, `monsters.pressure`, `travel.encounter_rate`, `quests.density`, `player.skill_rate`, `time.day_length_min`.
Left out: `dungeon.delve_setting` (met only by those who go below), `combat.style` and `content.gore` (Settings has them at any
time), wars and climate (the realm's). What a player set here stays when he then picks another world.

## Wired

| settings | what they do now | where |
|---|---|---|
| `monsters.pressure`, `systems.monsters`, `monsters.undead`, `monsters.night_bonus`, `monsters.species_set`, `factions.bandits`, `factions.cults` | scale how often beasts, ghosts, toll-takers, looters and cultists are drawn on the road and on trips; without monsters the dens are empty and the wolf pack leaves the hero alone; without cults or bandits none of their leaders rises | `JourneyWilds`, `data/surfacing/journey_wilds.json` |
| `monsters.lair_growth`, `raid_rate`, `recolonize_years`, `brood_pulse`, `migration_rate`, `sim_coupling`, `fauna_density` | the dens' growth, raids, empty time, spring, winter roaming, answer to famine and war; the game of the hunting grounds | `WildNests.rules` |
| `systems.magic`, `magic.prevalence` | off or none: the staff does nothing and says so; rare and everywhere: Will comes back at half and at twice the pace | `ValleySpellCaster` |
| `player.gather_yield` | stone dug, deer hunted, snares and stalks | `JourneyWilds.gathered` |
| `culture.holiday_density`, `culture.minor_observances` | the feast days the town keeps | `TownRhythm.feast_of` |

Proved by `test_config_live_wilds` (New Journeys through the launcher, a misspelt rule planted) and `test_first_rules`.
Worlds that bring such a value of their own now act on it: Dark Age has beasts thrice as often, more ghosts and cultists and a
slower Will; Frontier Colonies more beasts and a slower Will; Shattered Provinces twice the toll-takers.

## How it was measured

- Chronicle: `knob_cases.py cases`, 543 worlds, each differing from The Old Empire in one rule at its lowest, highest or every
  choice, run by `knob_chronicle.gd`, read on arrival and after 3, 30, 360 days and 20 years. The two bases were the same byte
  for byte. Rules silent there were tried again in three other worlds, and those of the second map on it.
- Valley: `knob_pairs.gd`, whole New Journeys, every page, talks, cards and three days. All suspected dead rules together
  (57, set far from usual) changed one thing: the council page called the ruler by another name (`people.name_style`).
  40 single rules were then run alone; 12 showed a difference. That run does few deeds (it does not craft, travel or walk
  the roads; the number of notices on the journal's tab moves by one from run to run and is left out), so silence there is no proof of a dead rule: those kept on the page rest on the test named in their row.
- "test_..." alone in a row means: not measured again here, taken from the earlier wiring audit (REACH_CONFIG.md).

## Every setting

| setting | acts in | evidence |
|---|---|---|
| `world.size` | country | wide country only: proved by test_config_region_reach |
| `world.size_km` | country | wide country only: proved by test_config_region_reach |
| `world.landmass` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `world.sea_level` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `world.mountainousness` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `world.river_density` | realm | Chronicle (the second map): differs on arrival, the home town too; shown when world.generator is v2 |
| `world.lake_density` | realm | Chronicle (the second map): differs on arrival, the home town too; shown when world.generator is v2 |
| `world.climate` | valley | test_config_live_world |
| `world.climate_spread` | country | wide country only: proved by test_config_region_reach |
| `world.climate_axis` | country | wide country only: proved by test_config_region_reach |
| `world.rainfall` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `world.resource_richness` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `world.wilderness_share` | realm | Chronicle (the second map): differs on arrival, the home town too; shown when world.generator is v2 |
| `world.dungeon_density` | country | wide country only: proved by test_config_region_reach |
| `world.poi_density` | country | wide country only: proved by test_config_region_reach |
| `biomes.enabled` | country | wide country only: proved by test_config_region_reach |
| `biomes.weights` | country | wide country only: proved by test_config_region_reach |
| `biomes.target_count` | country | wide country only: proved by test_config_region_reach |
| `biomes.patch_scale_km` | country | wide country only: proved by test_config_region_reach |
| `biomes.climate_fidelity` | country | wide country only: proved by test_config_region_reach |
| `biomes.edge_blend_m` | country | wide country only: proved by test_config_region_reach |
| `biomes.overlay_rate` | country | wide country only: proved by test_config_region_reach |
| `biomes.quirk_intensity` | valley | valley run: arrive.you, later.you, sky; test_config_live_wave10_culture_biomes_world |
| `biomes.dynamic_overlays` | off the page | No overlay is ever laid on the walked land (WeatherClimateSim.dynamic_overlays stays empty), so none spreads or heals. |
| `settlement.density` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `settlement.size_distribution` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `settlement.max_tier` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `settlement.growth_rate` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `settlement.walls_threshold` | off the page | No town of the valley decides on a wall by itself: the check that reads it (M8EconomySiege.evaluate_fortification_charter) has no caller. Walls are raised by a ruler's order (politics.directive_wall_*). |
| `settlement.firebreak_density` | valley | test_config_live_wave10_culture_biomes_world |
| `people.notable_density` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `people.trait_spread` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `people.talent_spread` | off the page | Read only by the council's own notables model, whose gifts no page a player opens shows. |
| `people.faith_diversity` | off the page | Read only by the council's own notables model; the people a player meets take their faith from their culture. |
| `people.quirk_count` | off the page | Read only by the council's own notables model; the people a player talks with have their quirks from the person store. |
| `people.rumor_speed` | valley | valley run: arrive.chronicle, arrive.home, later.chronicle, later.home; Chronicle (old_empire): differs on arrival, the home town too; test_config_live_people |
| `people.name_style` | off the page | It renames only the council page's copies of the great folk, so the ruler there no longer bears the name everyone else calls him by. |
| `people.demography_rate` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `people.migration_rate` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `people.opinion_volatility` | valley | valley run: arrive.chronicle, arrive.home, arrive.pages:chronicle, arrive.pages:map, arrive.prices; Chronicle (old_empire): differs on arrival, the home town too; test_config_live_people |
| `people.deceit_rate` | valley | test_config_live_people |
| `people.schedule_jitter` | valley | test_config_live_people |
| `people.uniqueness_strictness` | country | wide country only: proved by test_config_region_reach, test_config_live_look_knobs |
| `culture.count` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `culture.style_spread` | country | wide country only: proved by test_config_region_reach, test_config_live_look_knobs |
| `culture.biome_adaptation` | country | wide country only: proved by test_config_region_reach, test_config_live_look_knobs |
| `economy.goods_set` | off the page | The Chronicle, the stalls and the crafts know eight goods; 'extended' names six more that nobody makes or sells. Comes back with a ninth good (SPEC_LEDGER G058). |
| `economy.volatility` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `economy.caravan_density` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `economy.road_decay` | off the page | Read only by a system no player meets (docs/cloud/ct/LEDGER.md). |
| `economy.starting_wealth` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `politics.realm_structure` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `politics.realm_count` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `politics.minor_realms` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `politics.max_realm_share` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `politics.admin_capacity_mult` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `politics.plot_rate` | realm | Chronicle (old_empire): differs on arrival, the home town too; test_config_live_phase_b_reach |
| `politics.war_frequency` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `politics.war_curve` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `politics.diplomacy_rate` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `politics.revolt_response` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `politics.policy_churn` | off the page | The council's notables model is never stepped in play: rulers' orders are the Chronicle's directives. |
| `politics.succession_crisis_rate` | off the page | No draw uses it: neither the Chronicle nor the council's model asks it when a crown changes hands (the same worlds at 0 and at 3). |
| `politics.law_harshness` | valley | Chronicle (old_empire): differs within 20 years, the home town too; test_config_live_phase_b_reach |
| `politics.succession_laws` | realm | Chronicle (frontier_colonies): differs on arrival, the home town too |
| `politics.government_mix` | realm | Chronicle (the second map): differs on arrival; shown when world.generator is v2 |
| `politics.independents` | off the page | NotablesV2Sim.evaluate_independent_polity has no caller; free towns rise by the Chronicle's living politics. |
| `politics.colony_founding` | realm | Chronicle (frontier_colonies): differs on arrival, the home town too |
| `factions.guilds` | valley | test_config_live_wave9_society_factions |
| `factions.cults` | valley | test_config_live_wave9_society_factions, test_config_live_wilds |
| `factions.bandits` | valley | test_config_live_wave9_society_factions, test_config_live_wilds |
| `factions.orders` | valley | test_config_live_wave9_society_factions |
| `factions.monster_tribes` | off the page | No tribe of monsters is among the valley's factions, so there is nothing for it to weigh. |
| `history.epoch_years` | realm | Chronicle (old_empire): differs on arrival, the home town too; test_config_menu_offer |
| `history.start_mode` | valley | test_config_menu_offer |
| `sim.dynamism` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `sim.injector_rate` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `sim.injector_set` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `sim.stagnation_guard` | off the page | Read only by the council's notables model, never stepped in play. A realm that stands still is met by politics.model living. |
| `chronicle.importance_threshold` | valley | test_config_live_wave8a_magic_history |
| `magic.fire_spread_in_towns` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `magic.fire_spread_rate` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `sim.fire_response` | valley | Chronicle (old_empire): differs on arrival, the home town too; test_config_live_magic |
| `sim.fire_response_delay_s` | valley | test_config_live_magic |
| `sim.fire_brigade_share` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `sim.firebreak_demolition` | realm | Chronicle (old_empire): differs on arrival |
| `sim.town_fire_rate` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `sim.rebuild_rate` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `sim.fire_lethality` | realm | Chronicle (shattered_provinces): differs on arrival, the home town too |
| `time.day_length_min` | valley | test_config_live_world |
| `time.travel_compression` | off the page | A trip is told when it is made, not ridden in real time: the seconds it reckons are shown nowhere. |
| `time.rest_compression` | valley | test_config_live_phase_b_reach |
| `time.days_per_season` | realm | Chronicle (old_empire): differs on arrival |
| `time.start_season` | valley | test_config_live_wave8a_magic_history |
| `weather.variability` | valley | Chronicle (old_empire): differs within 3 days; test_config_live_wave7a_world_systems |
| `weather.severity` | valley | test_config_live_wave7a_world_systems |
| `weather.biome_specials` | valley | test_config_live_wave7a_world_systems |
| `weather.seasons` | valley | test_config_live_wave7a_world_systems |
| `monsters.pressure` | valley | test_config_live_wave7a_world_systems, test_config_live_wilds |
| `monsters.species_set` | valley | test_config_live_wave8b_world_rules, test_config_live_wilds |
| `monsters.lair_growth` | valley | test_config_live_wave7a_world_systems, test_config_live_wilds |
| `monsters.raid_rate` | valley | Chronicle (old_empire): differs on arrival; test_config_live_wave7a_world_systems, test_config_live_wilds |
| `monsters.undead` | valley | test_config_live_wave8b_world_rules, test_config_live_wilds |
| `monsters.night_bonus` | valley | test_config_live_wave7a_world_systems, test_config_live_wilds |
| `magic.prevalence` | valley | test_config_live_wave8a_magic_history, test_config_live_wilds |
| `magic.npc_casters` | off the page | No one but the hero casts in the walked world, so there is nobody for it to choose among. |
| `magic.backlash` | valley | test_config_live_magic |
| `magic.schools` | valley | test_config_live_magic |
| `magic.legality` | off the page | Read only where a spell of one's own making is cast; no key casts one (the composer's page is hidden). |
| `magic.wild_surges` | off the page | Rolled only for spells of one's own making in arcane country; no key casts one. |
| `combat.style` | valley | test_config_live_combat |
| `combat.directional_assist` | valley | test_config_live_combat; shown when combat.style is directional |
| `combat.difficulty` | valley | test_config_live_combat, test_config_live_combat_valley |
| `combat.friendly_fire` | valley | test_config_live_wave7b_gameplay_rules, test_config_live_combat_valley |
| `combat.permadeath` | valley | test_config_live_world |
| `combat.defeat_outcomes` | valley | test_config_live_combat, test_config_live_defeat |
| `combat.hit_stop` | valley | test_config_live_combat |
| `combat.autoresolve_variance` | realm | Chronicle (old_empire): differs within 20 years, the home town too |
| `content.gore` | valley | test_config_live_combat |
| `content.gore_decay_days` | off the page | Read only by the wildlife model's tracks, which never age in play: the trails a player reads are laid fresh. |
| `content.dark_places` | valley | test_config_live_phase_b_reach |
| `content.dark_events` | valley | test_config_live_quests |
| `content.whimsy` | valley | valley run: talk; test_config_live_people |
| `content.variety` | country | wide country only: proved by test_config_region_reach, test_config_live_look_knobs |
| `content.flora_density` | country | wide country only: proved by test_config_region_reach |
| `content.clutter` | country | wide country only: proved by test_config_region_reach, test_config_live_look_knobs |
| `content.age_bias` | country | wide country only: proved by test_config_region_reach, test_config_live_look_knobs |
| `content.storeys_max` | country | wide country only: proved by test_config_region_reach, test_config_live_look_knobs |
| `content.ruin_frequency` | country | wide country only: Its only readers are the site dungeons, whose mouths stand in the wide country. |
| `dungeon.depth` | country | wide country only: Its only readers are the site dungeons, whose mouths stand in the wide country. |
| `dungeon.loop_ratio` | country | wide country only: Its only readers are the site dungeons, whose mouths stand in the wide country. |
| `dungeon.set_pieces` | country | wide country only: Its only readers are the site dungeons, whose mouths stand in the wide country. |
| `dungeon.era_layers` | country | wide country only: Its only readers are the site dungeons, whose mouths stand in the wide country. |
| `dungeon.trap_rate` | country | wide country only: Its only readers are the site dungeons, whose mouths stand in the wide country. |
| `dungeon.loot_richness` | country | wide country only: Its only readers are the site dungeons, whose mouths stand in the wide country. |
| `quests.density` | valley | Chronicle (old_empire): differs on arrival, the home town too; test_config_live_quests |
| `quests.moot_enabled` | valley | valley run: arrive.chronicle, arrive.home, arrive.pages:chronicle, arrive.pages:map, arrive.pages:market; Chronicle (old_empire): differs on arrival, the home town too; test_config_live_quests |
| `quests.clock_speed` | valley | valley run: arrive.chronicle, arrive.home, arrive.pages:chronicle, arrive.pages:map, arrive.pages:market; Chronicle (old_empire): differs on arrival, the home town too; test_config_live_quests |
| `quests.twist_rate` | valley | test_config_live_quests |
| `quests.director_strength` | valley | test_config_live_quests |
| `quests.journal_hints` | valley | test_config_live_wave7b_gameplay_rules |
| `camera.default` | valley | test_config_live_camera |
| `player.skill_rate` | valley | test_config_live_world |
| `player.perk_pace` | valley | valley run: arrive.pages:character, later.pages:character; test_config_live_world |
| `player.morphology` | valley | off or tint, read live by the hero's body (game/magic/body_marks.gd); "full" stays shut; test_sk_magic_marks |
| `player.companion_cap` | valley | test_config_live_phase_b_reach |
| `player.companion_death` | valley | test_config_live_wave7b_gameplay_rules |
| `player.needs` | valley | test_config_live_world |
| `player.crime_witnesses` | valley | test_config_live_people |
| `player.property_upkeep` | valley | test_config_live_phase_b_reach |
| `travel.encounter_rate` | valley | Chronicle (old_empire): differs within 30 days, the home town too; test_config_live_wave6_reach |
| `travel.fast_travel` | valley | test_config_live_wave6_reach |
| `travel.mounts` | valley | test_config_live_wave6_reach |
| `systems.magic` | valley | test_config_live_wave7a_world_systems, test_config_live_wilds |
| `systems.religion` | off the page | Read only by the faiths' model behind the hidden court page: no schism or new faith reaches play. |
| `systems.plague` | valley | test_config_live_wave7a_world_systems; shown when player.needs is full |
| `systems.monsters` | valley | test_config_live_wave7a_world_systems, test_config_live_wilds |
| `systems.migration` | valley | test_config_live_wave9_society_factions |
| `systems.plots` | off the page | It stops only the council's own notables model, which is never stepped. Plots in play are the Chronicle's: politics.plot_rate at none ends them. |
| `systems.succession_crises` | off the page | It stops only the council's own notables model, which is never stepped in play. |
| `systems.dynamic_roads` | off the page | Read only by a system no player meets (docs/cloud/ct/LEDGER.md). |
| `systems.rumor_delay` | valley | test_config_live_wave8b_world_rules, test_config_live_road_sims |
| `systems.weather` | valley | test_config_live_wave7a_world_systems |
| `systems.fire_spread` | valley | test_config_live_wave8b_world_rules, test_config_live_fire |
| `systems.naval` | off the page | Read only by a system no player meets (docs/cloud/ct/LEDGER.md). |
| `rng.salt.sys` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `rng.salt.wg` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `rng.salt.gen` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `rng.salt.dem` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `rng.salt.eco` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `rng.salt.ppl` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `rng.salt.pol` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `rng.salt.inj` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `rng.salt.fire` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `rng.salt.mon` | realm | Chronicle (old_empire): differs on arrival |
| `rng.salt.qst` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `rng.salt.cnt` | valley | test_config_live_wave12_rng_salts |
| `rng.salt.trv` | realm | Chronicle (old_empire): differs within 3 days |
| `rng.salt.mag` | off the page | Drawn only for spells of one's own making, which no key casts. |
| `quests.reward_scale` | valley | test_config_live_wave7b_gameplay_rules |
| `quests.complication_rate` | valley | test_config_live_quests |
| `quests.callback_rate` | off the page | QuestDirector.should_trigger_callback has no caller. |
| `quests.lure_rate` | off the page | QuestDirector.should_spawn_lure has no caller: finds and contests come from the roads and the places themselves. |
| `quests.opening_hook` | valley | valley run: board; test_config_live_quests |
| `quests.arrival_director_days` | valley | valley run: board; test_config_live_quests |
| `dialogue.verbosity` | valley | test_config_live_people |
| `dialogue.variety` | valley | valley run: talk; test_config_live_people |
| `dialogue.quirk_tics` | valley | valley run: talk; test_config_live_people |
| `dialogue.deed_talk` | valley | test_config_live_people |
| `dialogue.bark_rate` | valley | test_config_live_people |
| `dialogue.persuasion_difficulty` | valley | test_config_live_people |
| `history.chronicler_bias` | off the page | Applied only to a summary of the book no page asks for (JournalChronicleModel.chronicle_book); the book a player opens is written the same. |
| `history.era_min_years` | off the page | The named ages it cuts are drawn by a history view no page in play opens. |
| `culture.lore_variety` | off the page | Read only by the faiths' model behind the hidden court page. |
| `culture.holiday_density` | valley | test_config_live_wave10_culture_biomes_world, test_config_live_road_sims, test_config_live_wilds |
| `culture.border_blend` | off the page | Read only by the council's own notables model (resolve_border_culture), which nothing in play asks. |
| `culture.minor_observances` | valley | test_config_live_wave10_culture_biomes_world, test_config_live_road_sims, test_config_live_wilds |
| `settlement.identity_strength` | country | wide country only: proved by test_config_region_reach |
| `start.near_holiday_days` | valley | valley run: arrive.chronicle, arrive.home, arrive.pages:chronicle, arrive.pages:journal, arrive.pages:map; test_config_live_world |
| `magic.cost_scale` | valley | test_config_live_magic |
| `magic.will_regen` | valley | test_config_live_magic |
| `magic.learning_speed` | off the page | It quickens only the composer's mastery and the realm house's lessons, neither of which a player meets. player.skill_rate quickens the magic skills with the rest. |
| `magic.spellmaking` | off the page | The page where spells are made is hidden: no key casts what is made there. |
| `magic.mind_spells` | off the page | No spell a player can cast or learn touches the mind. |
| `magic.profane` | off the page | No spell a player can cast or learn is a profane one. |
| `magic.lore_density` | off the page | The counts it scales (tomes, tutors) have no caller; the skill masters in town are placed by hand. |
| `magic.guild_politics` | off the page | Read only by the arcane academy's realm house, which no player meets. |
| `magic.witch_hunts` | off the page | Read only where a cast is judged by the composer's law, which no cast in play passes through. |
| `magic.ley_density` | off the page | Read only by the arcane academy's realm house, which no player meets. |
| `magic.cast_variance` | valley | test_config_live_magic |
| `combat.arms_level` | off the page | M9ArmourMaterials.equip_commoner_levy, its only reader, has no caller: the people a player fights carry their own kits. |
| `combat.wounds` | valley | test_config_live_wave7b_gameplay_rules, test_config_live_defeat |
| `combat.npc_mercy` | valley | test_config_live_wave7b_gameplay_rules, test_config_live_defeat |
| `combat.max_attackers` | valley | test_config_live_wave7b_gameplay_rules, test_config_live_combat_valley |
| `combat.durability` | off the page | No blow in the walked world wears a weapon or armour: the wear is taken only by the armour model of the realm houses. |
| `monsters.migration_rate` | valley | test_config_live_wave7a_world_systems, test_config_live_road_sims, test_config_live_wilds |
| `monsters.sim_coupling` | valley | test_config_live_wave7a_world_systems, test_config_live_wilds |
| `monsters.recolonize_years` | valley | test_config_live_wave7a_world_systems, test_config_live_wilds |
| `monsters.named_rate` | off the page | Read only by a system no player meets (docs/cloud/ct/LEDGER.md). |
| `monsters.brood_pulse` | valley | test_config_live_wave7a_world_systems, test_config_live_wilds |
| `monsters.harvest_display` | off the page | Read only by hunts of the wildlife model that no page or place in play starts. |
| `monsters.growth_cadence` | off the page | It sets only how often the lair model behind the hidden tactics page is reckoned; the dens a player hunts live by the day. |
| `settlement.district_contrast` | country | wide country only: proved by test_config_region_reach, test_config_live_look_knobs |
| `settlement.seat_grandeur` | off the page | Read only by a system no player meets (docs/cloud/ct/LEDGER.md). |
| `settlement.rural_spread` | country | wide country only: proved by test_config_region_reach |
| `content.history_marks` | country | wide country only: Its only readers are the site dungeons, whose mouths stand in the wide country. |
| `crafting.complexity` | valley | test_config_live_phase_b_reach |
| `crafting.variance` | valley | test_config_live_wave6_reach |
| `crafting.discovery` | valley | test_config_live_wave6_reach |
| `crafting.spoilage` | valley | test_config_live_wave6_reach |
| `crafting.buff_strength` | valley | test_config_live_wave6_reach |
| `crafting.power_cap` | valley | test_config_live_wave6_reach |
| `crafting.max_quirks` | valley | test_config_live_wave6_reach |
| `crafting.regional_spread` | off the page | ItemLedger.compute_regional_profile_delta has no caller: goods are the same in every town. |
| `crafting.resource_personality` | off the page | ItemLedger.scale_resource_trait_nudge has no caller. |
| `crafting.lore_density` | off the page | ItemLedger.effective_craft_lore_yield has no caller: the craft masters in town are placed by hand. |
| `crafting.feast_impact` | off the page | No one can give a feast in the walked world (LivelihoodsSession.host_feast has no door). |
| `crafting.station_required` | valley | test_config_live_wave7b_gameplay_rules |
| `crafting.promoted_cap` | off the page | A bound on what the machine keeps, not a rule of a journey: it lets go of a made thing's story only past sixty-four of them. |
| `crafting.settlement_item_cap` | off the page | Nothing hands a town a famous thing to keep (ItemLedger.promote_settlement_item has no caller). |
| `crafting.cold_short` | valley | test_config_live_wave6_reach |
| `player.gather_yield` | valley | test_config_live_wave6_reach, test_config_live_wilds |
| `monsters.fauna_density` | valley | Chronicle (old_empire): differs on arrival; test_config_live_wilds |
| `player.farm_variance` | valley | test_config_live_wave6_reach |
| `content.lock_rate` | off the page | Read only by a system no player meets (docs/cloud/ct/LEDGER.md). |
| `people.hardship_imprint` | off the page | The record it shapes is shown only on the hidden tactics page. |
| `politics.election_volatility` | off the page | No election is held in the walked world; NotablesV2Sim's is never stepped in play. |
| `people.disease_virulence` | valley | test_config_live_wave6_reach; shown when player.needs is full |
| `tone.audio_variety` | valley | test_config_live_wave9_society_factions |
| `player.gamble_luck` | off the page | The dice of the Flagon have the house's own rules (InnHearthActivities); this one is read only by a dice game no table offers. |
| `rng.salt.crf` | valley | test_config_live_wave12_rng_salts |
| `rng.salt.plr` | valley | test_config_live_wave12_rng_salts |
| `world.generator` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `politics.directive_days` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.directive_tax_raise` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.directive_tax_lower` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.directive_unrest_raise` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.directive_unrest_lower` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.directive_peace_bonus` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.directive_muster_levy` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.directive_wall_cost` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.directive_wall_max` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.directive_min_fame` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `player.watch_shift_pay` | valley | test_config_live_phase_b_reach |
| `player.requisition_days` | valley | test_config_live_phase_b_reach |
| `player.levy_days` | valley | test_config_live_phase_b_reach |
| `player.war_band_scale` | valley | test_config_live_phase_b_reach |
| `player.manor_raid_rate` | valley | test_config_live_phase_b_reach |
| `player.manor_produce_scale` | valley | test_config_live_phase_b_reach |
| `player.manor_war_tax` | valley | test_config_live_phase_b_reach |
| `time.live_politics_days` | realm | Chronicle (old_empire): differs within 3 days |
| `politics.live_war_boost` | realm | Chronicle (old_empire): differs within 30 days |
| `politics.live_peace_boost` | realm | Chronicle (old_empire): differs within a year, the home town too |
| `politics.army_speed` | realm | Chronicle (old_empire): differs within a year |
| `politics.siege_rate` | realm | Chronicle (old_empire): differs within a year, the home town too |
| `politics.tax_cp_per_coin` | realm | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.tax_refuse_unrest` | realm | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.tax_refuse_opinion` | realm | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `economy.caravan_weather_delay` | realm | Chronicle (old_empire): differs within 3 days |
| `economy.caravan_war_delay` | realm | Chronicle (old_empire): differs within 20 years, the home town too |
| `economy.caravan_raid_rate` | realm | Chronicle (old_empire): differs within 3 days |
| `politics.model` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `economy.model` | realm | Chronicle (old_empire): differs on arrival, the home town too |
| `dungeon.delve_setting` | valley | test_delve_settings, test_delve_e2e |
| `politics.war_upkeep` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.war_feed_days` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.war_white_peace_days` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.war_march_hour` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.war_tribute_share` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.war_answer_max` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.war_answer_fear` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.war_siege_days` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.war_levy_floor_share` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
| `politics.war_league_max` | crown | test_config_chronicle_reach (with a player who rules, pays or refuses) |
