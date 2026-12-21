# REACH_CONFIG: does every New Journey rule change what the player meets? (cloud T, part `config`)

Branch `claude/cloud-t-config` (from `origin/claude/trial-stage3` at c416fbbc). Brief item 2: every knob of
`data/config/schema.json` that New Journey offers must change the walked world or the simulation as its text promises.
Tool: `tools/config_reach/config_reach.py` (`check` / `report`). Headless Linux only.

## Counts

| | before | after this branch |
|---|---|---|
| `config_reach check` | 202 live, 84 chronicle, 38 pending; 259 offered (272 region on, 19 region-live); 0 errors, 3 warnings | 203 live, 84 chronicle, 37 pending; 260 offered (273 region on, 19 region-live); 0 errors, 2 warnings |
| W1 warnings | `camera.default`, `player.background_mode`, `start.place` | `player.background_mode`, `start.place` (both explained below) |

Offered = tier not hidden and reach live/chronicle (`M6SchemaConfig.is_offered`). By construction no pending knob is
offered, so "offered but pending" is empty; the real question this audit asks is whether the offered **live** knobs
really reach the walked world, and the answer is "not all of them" (section "Findings").

## What changed on this branch

| knob(s) | before | now | proof (core list, planted fault) |
|---|---|---|---|
| `camera.default` ("View you begin with") | pending (W1): the row was hidden because Settings > Camera View owns the view and the row's default (first person) contradicted it | live. A row the player changes becomes the slot's `camera.perspective` pref (JourneyKnobs.PLAYER_PREFS, the same path as `combat.style` / `content.gore`); `LivingValley._starting_view` reads it. An untouched row hands nothing, so the Settings view stands. The row starts at over the shoulder (`M6SchemaConfig.CAMERA_MENU_DEFAULT`), the view an untouched journey really opens in; the schema default is left alone | `test_config_live_camera` (7 gates): two real New Journeys through the launcher and MainMenu wizard; untouched opens "3rd Person", row set to first person opens "1st Person" and Settings shows first person; Settings' own first person survives an untouched row. CAM07 plants a misspelt key and shows it changes nothing |
| `combat.max_attackers` | live on paper: `CombatRules.max_attackers_for` was read only by `test_config_live_wave7b`; every valley token pool was built at "normal" (3 melee holders) whatever the journey said | `ValleyCombatEncounters._pool_for` sets the per-target melee cap from the journey (`max_attackers_for`, which falls back to `combat.difficulty` at 0) | `test_config_live_combat_valley` (5 checks): 8 foes asking in turn hold 3 / 1 / 6 tokens at once for untouched / 1 / 6; story 1, brutal 5. With the wiring removed 3 of 5 checks fail (run on this branch) |
| `combat.difficulty` | proof re-ran the damage formula by hand | additionally sets the valley's melee token cap (data: `combat_enemies.json` melee_by_difficulty); untouched journeys unchanged | `test_config_live_combat_valley` CV04 (added to its proof list) |
| `systems.rumor_delay`, `culture.holiday_density`, `culture.minor_observances`, `monsters.migration_rate`, `content.gore_decay_days` | the road's own RumourContractEngine, FestivalTourneySim and WildlifeEcologySim (ValleyRoadEncounters: road rumours, the festival square, the hunt) ran on schema defaults; the proofs fed fresh simulators by hand | `ValleyRoadEncounters.bind_context` hands the session's overrides to the three (once per instance; nothing called for an untouched journey) | `test_config_live_road_sims` (6 checks): rumour 45 km off arrives in 0 days not 6; 4 / 8 / 12 holidays; 0 / 3 observances; wildlife knobs reach the road's sim. With the wiring removed 4 of 6 checks fail (run on this branch) |

## Round 2 (lead's follow-up): the false-live combat and fire knobs

The first pass found six offered "live" knobs that never reached the walked world. Five are now wired, each with a
headless test and a planted fault; one cannot be honoured on any live path and is proposed for demotion.

| knob | before | now | proof |
|---|---|---|---|
| `combat.defeat_outcomes` | the valley stood a downed hero up after 2.5 s at 40% whatever it said (only the inn printed the drawn outcome) | `game/scenes/valley/valley_defeat.gd` (new): when the hero goes down LivingValley draws an outcome from `DefeatRules.weights` with the journey's rules and the victor's kind and traits (RigActor's `downed` signal); after the 2.5 s on the ground it is carried out: robbed (half the purse, 2 h), captured (a quarter of the purse as ransom, 10 h), debt (30 copper to whoever patched you up, 4 h), rescued (4 h, half health), none (brawls), left (see npc_mercy). Hours pass on the living clock; each defeat is a row in `journey.defeats` (saved with the journey) | `test_config_live_defeat` DF01-DF02: real New Journeys through the launcher and wizard; [robbed] takes 75 of 150 copper and logs the row; [rescued] takes nothing, 240 Chronicle minutes pass, half health |
| `combat.wounds` | only in `DefeatRules.preview`'s result, which nothing applied | ValleyDefeat rolls the wound at `DefeatRules.wound_chance` (off 0, rare 0.1, normal 0.25, harsh 0.45) with defeat.json's severity weights (maimed only at harsh); a wound lowers the hero's greatest health (minor 0.9 ... maimed 0.6), and is applied again when a saved journey loads (`reapply_wounds`) | DW01: over 400 downs: off 0, rare 42, normal 100, harsh 165 wounded, only harsh maims |
| `combat.npc_mercy` | scaled every outcome weight alike (no effect on what a downed player gets; 0 even fell back to "rescued") | below 1, `(1 - mercy)` of the weight goes to `left`: no one spares or tends you, you wake where you fell 6 hours later at 10% health (defeat.json fallback, second clause); above 1 the wound chance is divided by it. DefeatRules itself unchanged (its unit test stays) | DF03 (npc_mercy 0 in a real journey: left, 10%); DW02 (0.5 leaves 178 of 400 unspared, 1.0 none; 2.0 halves the wounds) |
| `combat.friendly_fire` | `CombatRules.damage` scaled `is_ally` hits, but nothing set `is_ally` and the valley's player blows skipped own-side soldiers entirely | `ValleyCombatEncounters.apply_player_melee_hit`: a blow that meets no foe but a soldier of the hero's own side (ValleyBattle's side "a", `friendly`) lands at the journey's share (`CombatRules.friendly_fire_mult`: off never, as before; reduced 0.35, the schema default; full 1.0). A foe in the arc is always taken first; the ally does not turn hostile | `test_config_live_combat_valley` FF01-FF03 (off: no hit; reduced 7 of 20; full 20; with a foe in the arc the foe is struck) |
| `systems.fire_spread` | only VoxelBreachSim read it (never built) | ValleySpellCaster takes it (JourneyKnobs.CASTER_KEYS). Off: the fire system is off, so MagicSystem's burning cap is held shut: heat fizzles with the hard-cap tell, and (new, `MagicSystem._paints_fire`) painting igniting material born at 200 C or hotter (ember motes) is refused at the hard cap too. Nothing at a matter site catches fire, so nothing spreads. Town fires in the Chronicle are separate knobs (`magic.fire_spread_in_towns`, `sim.town_fire_rate`) | `test_config_live_fire` FS01-FS03 (a Flame bolt at the cottage door: 2 fires untouched, 0 fires and 2 fizzles with the system off) |
| `combat.destruction` | only VoxelBreachSim reads it; nothing in game/ builds it | **not made live; demotion to `pending` proposed.** No weapon blow in the walked valley breaks a voxel (destruction.json's applier exists only in VoxelBreachSim, used by a capture tool and tests). The valley's matter sites change only through magic (burning doors), which `magic.*` and `systems.fire_spread` govern. Honouring "breakable doors/crates/walls" needs weapon-on-voxel damage at the matter sites (a feature: hit sweep against MatterSim cells with destruction.json's formula), not wiring. Proposed row: `"reach": "pending", "reach_waits_on": "weapon blows on matter-site voxels (destruction.json applier in the valley)"` | none |

Also done: the HUD notice board's own `RumourContractEngine` (`WorldHudOrchestrator.ensure_rumour_engine`, PC lane,
one line) now takes the journey's rules (`test_config_live_road_sims` RS07). RigActor's downed preview (the inn's
path) now gets the actor's merged combat knobs too, and `combat.wounds`, `combat.npc_mercy` and `combat.friendly_fire` joined
`JourneyKnobs.COMBAT_KEYS`.

Behaviour changes in an untouched journey (the schema defaults now act): a downed hero is robbed, captured,
indebted or rescued per defeat.json's bandit table instead of standing up; a 25% wound chance applies; a swing that
meets only an own-side soldier in a battle hurts him at 35%. Nothing else changes for an untouched journey.

## Weak proofs (pass, but prove less than the text promises)

- **Unit-level proofs (41 live knobs, marked "unit-level" below)**: the test builds the reading simulator and calls its
  `apply_knobs` by hand, so it shows the simulator obeys the value, not that a New Journey's value gets there. For each
  of them I traced, by reading the code, the line where the valley feeds that simulator the journey's overrides (named in
  the table). That trace found the road-sim gap fixed above and the VoxelBreachSim gap listed above; the rest are fed.
  A future gate could boot one ValleySession with every offered knob set and walk its simulators (not done here: time).
- `combat.difficulty` and `combat.defeat_outcomes` in `test_config_live_combat` re-run the formula with values read off
  the actor (`CombatRules.damage(... v ...)`, `DefeatRules.preview(... pl.config ...)`) instead of landing a blow or
  downing the player; both now also have walked-world proofs (token pools; `test_config_live_defeat`).
- `combat.max_attackers` (wave7b) only checked `CombatRules.max_attackers_for` arithmetic; strengthened above.
- `combat.friendly_fire`, `combat.wounds`, `combat.npc_mercy` (wave7b) checked only the arithmetic of functions the
  world never called with the journey's values; now each also has a walked-world proof (round 2).
  `combat.destruction` (wave8b) still checks only a simulator the game never builds (demotion proposed);
  `systems.fire_spread` now has `test_config_live_fire`.
- Table-driven proofs (people, quests, phase_b, menu_offer, combat CASES loops) assert each knob through a key loop; the
  heuristic "knob in a check message" misses them, but I read them: they boot the valley session with the knob and
  compare against the untouched journey, which is the strong form.

## Not offered (out of scope, listed as asked)

- **The 12 look knobs (PC's, docs/PC_HANDOFF.md section 4)**, all pending and not offered: `content.storeys_max`,
  `content.clutter`, `content.flora_density`, `content.age_bias`, `content.variety`, `culture.style_spread`,
  `culture.biome_adaptation`, `settlement.district_contrast`, `world.poi_density`, `biomes.overlay_rate`,
  `people.uniqueness_strictness`, `combat.helmet_vision`.
- **Region-only knobs** (pending with the region off, `reach_region: live`; offered only when the region is on, a PC
  decision): `world.size`, `world.size_km`, `world.climate_spread`, `world.climate_axis`, `world.dungeon_density`,
  `biomes.enabled`, `biomes.weights`, `biomes.target_count`, `biomes.patch_scale_km`, `biomes.climate_fidelity`,
  `biomes.edge_blend_m`, `settlement.identity_strength`, `settlement.rural_spread`. Also region-live while offered
  anyway: `world.climate`, `world.mountainousness`, `world.rainfall`, `settlement.density`,
  `settlement.size_distribution`, `settlement.max_tier` (19 region-live in all).
- **`start.place`** (W1): hidden tier, read by `living_valley.gd`, `valley_world.gd`, `world_setup_model.gd`; it only
  does anything when the region is on and `data/world/journey_starts.json` opens the country (proved there by
  `test_settlement_start`). Region-owned and hidden: left pending.
- **`player.background_mode`** (W1, kept pending): its only reader is `Opening.apply`, which uses it when no preset is
  passed; on the New Journey path the valley always passes the background's OPENING preset
  (`JourneyStart.resolve_opening_tie` -> `opening_preset_for_background`), so the knob can never act there. Making it
  live means giving the origin page (menu scenes, PC lane) a picker mode, or redefining it as "draw a seeded tie
  instead of the background's own"; both are design calls, not wiring.
- Other pending, no game reader: `world.seed` (duplicate of the Realm page seed field), `world.aspect`,
  `world.province_scale`, `culture.enabled`, `culture.weights` (all worldgen, C++ only: not pure GDScript work),
  `perf.quality` and the hidden `perf.*` (machine scope; Settings' graphics preset owns quality).

## Gates run on this branch

See the final report of the part (STATUS_T): the new tests, `test_config_menu_offer`, `test_config_live_combat`,
`config_reach check`, the standalone lints, `data_tools_ci.sh` and `overhaul_checks_ci.sh`.

## Every offered knob (260: 179 live, 81 chronicle)

Generated from `config_reach.py check --json` plus a static wiring audit; "journey path" means the proof file drives the valley session, the Living Valley, the launcher/menu or JourneyKnobs (file level); "unit-level" means the proof feeds the reading subsystem by hand, and the column names where the valley feeds that subsystem the journey's overrides (checked by reading the code, not by a test).

### Live (179)

| knob | tier | proof | strength / finding |
|---|---|---|---|
| `world.climate` | basic | test_config_live_world | journey path (valley/menu/JourneyKnobs) |
| `biomes.quirk_intensity` | advanced | test_config_live_wave10_culture_biomes_world | unit-level proof; valley feeds it via ValleySession weather_sim.apply_knobs |
| `biomes.dynamic_overlays` | advanced | test_config_live_wave10_culture_biomes_world | unit-level proof; valley feeds it via ValleySession weather_sim.apply_knobs |
| `settlement.walls_threshold` | advanced | test_config_live_wave10_culture_biomes_world | unit-level proof; valley feeds it via ValleySession hub_m8.civic.apply_knobs |
| `settlement.firebreak_density` | advanced | test_config_live_wave10_culture_biomes_world | unit-level proof; valley feeds it via ValleyMatterSite fire.apply_knobs |
| `people.talent_spread` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `people.faith_diversity` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `people.quirk_count` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `people.rumor_speed` | advanced | test_config_live_people | journey path (valley/menu/JourneyKnobs) |
| `people.name_style` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `people.opinion_volatility` | advanced | test_config_live_people | journey path (valley/menu/JourneyKnobs) |
| `people.deceit_rate` | advanced | test_config_live_people | journey path (valley/menu/JourneyKnobs) |
| `people.schedule_jitter` | advanced | test_config_live_people | journey path (valley/menu/JourneyKnobs) |
| `economy.goods_set` | advanced | test_config_live_wave10_culture_biomes_world | unit-level proof; valley feeds it via ValleySession hub_m8.civic.apply_knobs |
| `economy.road_decay` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `politics.plot_rate` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `politics.policy_churn` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `politics.succession_crisis_rate` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `politics.law_harshness` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `politics.independents` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `factions.guilds` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `factions.cults` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `factions.bandits` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `factions.orders` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `factions.monster_tribes` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `history.epoch_years` | basic | test_config_menu_offer | journey path (valley/menu/JourneyKnobs) |
| `history.start_mode` | basic | test_config_menu_offer | journey path (valley/menu/JourneyKnobs) |
| `sim.stagnation_guard` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `chronicle.importance_threshold` | advanced | test_config_live_wave8a_magic_history | journey path (valley/menu/JourneyKnobs) |
| `sim.fire_response` | basic | test_config_live_magic | journey path (valley/menu/JourneyKnobs) |
| `sim.fire_response_delay_s` | advanced | test_config_live_magic | journey path (valley/menu/JourneyKnobs) |
| `time.day_length_min` | basic | test_config_live_world | journey path (valley/menu/JourneyKnobs) |
| `time.travel_compression` | advanced | test_config_live_wave7b_gameplay_rules | journey path (valley/menu/JourneyKnobs) |
| `time.rest_compression` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `time.start_season` | basic | test_config_live_wave8a_magic_history | journey path (valley/menu/JourneyKnobs) |
| `weather.variability` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession weather_sim.apply_knobs |
| `weather.severity` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession weather_sim.apply_knobs |
| `weather.biome_specials` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession weather_sim.apply_knobs |
| `weather.seasons` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession weather_sim.apply_knobs |
| `monsters.pressure` | basic | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession.ensure_lair_sim apply_knobs |
| `monsters.species_set` | advanced | test_config_live_wave8b_world_rules | unit-level proof; valley feeds it via ValleySession.ensure_lair_sim apply_knobs |
| `monsters.lair_growth` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession.ensure_lair_sim apply_knobs |
| `monsters.raid_rate` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession.ensure_lair_sim apply_knobs |
| `monsters.undead` | advanced | test_config_live_wave8b_world_rules | unit-level proof; valley feeds it via ValleySession.ensure_lair_sim apply_knobs |
| `monsters.night_bonus` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession boss_sim.apply_knobs |
| `magic.prevalence` | basic | test_config_live_wave8a_magic_history | journey path (valley/menu/JourneyKnobs) |
| `magic.npc_casters` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `magic.backlash` | advanced | test_config_live_magic | journey path (valley/menu/JourneyKnobs) |
| `magic.schools` | advanced | test_config_live_magic | journey path (valley/menu/JourneyKnobs) |
| `magic.legality` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `magic.wild_surges` | advanced | test_config_live_wave8a_magic_history | journey path (valley/menu/JourneyKnobs) |
| `combat.style` | basic | test_config_live_combat | journey path (valley/menu/JourneyKnobs) |
| `combat.directional_assist` | advanced | test_config_live_combat | journey path (valley/menu/JourneyKnobs) |
| `combat.difficulty` | basic | test_config_live_combat, test_config_live_combat_valley | FIXED: now also sets the valley's melee token cap (combat_enemies.json melee_by_difficulty); new valley-path proof; journey path (valley/menu/JourneyKnobs) |
| `combat.friendly_fire` | advanced | test_config_live_wave7b_gameplay_rules, test_config_live_combat_valley | FIXED: a player blow that meets no foe but an own-side soldier lands at the journey's share (off never, reduced 0.35, full); journey path (valley/menu/JourneyKnobs) |
| `combat.permadeath` | basic | test_config_live_world | journey path (valley/menu/JourneyKnobs) |
| `combat.defeat_outcomes` | advanced | test_config_live_combat, test_config_live_defeat | FIXED: a downed hero in the valley now wakes to the drawn outcome (ValleyDefeat: purse, hours, health, journey.defeats); was a fixed 2.5 s get-up; journey path (valley/menu/JourneyKnobs) |
| `combat.destruction` | advanced | test_config_live_wave8b_world_rules | FALSE-LIVE (demotion proposed): only VoxelBreachSim reads it, and nothing in game/ builds VoxelBreachSim; no weapon blow in the walked valley breaks a voxel, so no live path can honour 'breakable doors/crates/walls' |
| `combat.hit_stop` | advanced | test_config_live_combat | journey path (valley/menu/JourneyKnobs) |
| `content.gore` | basic | test_config_live_combat | journey path (valley/menu/JourneyKnobs) |
| `content.gore_decay_days` | advanced | test_config_live_wave8b_world_rules, test_config_live_road_sims | FIXED: road WildlifeEcologySim now takes the journey's rules too (session sim already did); journey path (valley/menu/JourneyKnobs) |
| `content.dark_places` | basic | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `content.dark_events` | advanced | test_config_live_quests | journey path (valley/menu/JourneyKnobs) |
| `content.whimsy` | advanced | test_config_live_people | journey path (valley/menu/JourneyKnobs) |
| `content.ruin_frequency` | advanced | test_config_live_wave10_culture_biomes_world | unit-level proof; valley feeds it via ValleySession site plans (overrides_of) |
| `dungeon.depth` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `dungeon.loop_ratio` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `dungeon.set_pieces` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `dungeon.era_layers` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `dungeon.trap_rate` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `dungeon.loot_richness` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `quests.density` | basic | test_config_live_quests | journey path (valley/menu/JourneyKnobs) |
| `quests.moot_enabled` | advanced | test_config_live_quests | journey path (valley/menu/JourneyKnobs) |
| `quests.clock_speed` | advanced | test_config_live_quests | journey path (valley/menu/JourneyKnobs) |
| `quests.twist_rate` | advanced | test_config_live_quests | journey path (valley/menu/JourneyKnobs) |
| `quests.director_strength` | advanced | test_config_live_quests | journey path (valley/menu/JourneyKnobs) |
| `quests.journal_hints` | advanced | test_config_live_wave7b_gameplay_rules | journey path (valley/menu/JourneyKnobs) |
| `camera.default` | basic | test_config_live_camera | FIXED: made live here: New Journey row -> slot's Camera View pref -> the valley's starting view (launcher + wizard path); journey path (valley/menu/JourneyKnobs) |
| `player.skill_rate` | advanced | test_config_live_world | journey path (valley/menu/JourneyKnobs) |
| `player.perk_pace` | advanced | test_config_live_world | journey path (valley/menu/JourneyKnobs) |
| `player.morphology` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `player.companion_cap` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `player.companion_death` | advanced | test_config_live_wave7b_gameplay_rules | journey path (valley/menu/JourneyKnobs) |
| `player.needs` | advanced | test_config_live_world | journey path (valley/menu/JourneyKnobs) |
| `player.crime_witnesses` | advanced | test_config_live_people | journey path (valley/menu/JourneyKnobs) |
| `player.property_upkeep` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `travel.encounter_rate` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `travel.fast_travel` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `travel.mounts` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `systems.magic` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession m9_spell_bridge.apply_knobs |
| `systems.religion` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession post_m14.religion.apply_knobs |
| `systems.plague` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession livelihoods.apply_knobs |
| `systems.monsters` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession boss_sim.apply_knobs; ValleySession.ensure_lair_sim apply_knobs |
| `systems.migration` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `systems.plots` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `systems.succession_crises` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `systems.dynamic_roads` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `systems.rumor_delay` | advanced | test_config_live_wave8b_world_rules, test_config_live_road_sims | FIXED: road RumourContractEngine now takes the journey's rules (was schema default); journey path (valley/menu/JourneyKnobs); note: the HUD notice board's RumourContractEngine (world_hud_orchestrator.gd) now takes it too (RS07) |
| `systems.weather` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession weather_sim.apply_knobs |
| `systems.fire_spread` | advanced | test_config_live_wave8b_world_rules, test_config_live_fire | FIXED: off: ValleySpellCaster shuts MagicSystem's burning cap, heat and igniting paint fizzle, no fire starts at a matter site; journey path (valley/menu/JourneyKnobs) |
| `systems.naval` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession maritime_sim/shipyard_sim.apply_knobs |
| `rng.salt.cnt` | advanced | test_config_live_wave12_rng_salts | journey path (valley/menu/JourneyKnobs) |
| `rng.salt.mag` | advanced | test_config_live_wave12_rng_salts | journey path (valley/menu/JourneyKnobs) |
| `quests.reward_scale` | advanced | test_config_live_wave7b_gameplay_rules | journey path (valley/menu/JourneyKnobs) |
| `quests.complication_rate` | advanced | test_config_live_quests | journey path (valley/menu/JourneyKnobs) |
| `quests.callback_rate` | advanced | test_config_live_wave8b_world_rules | unit-level proof; valley feeds it via ValleySession quest_director.apply_knobs |
| `quests.lure_rate` | advanced | test_config_live_wave8b_world_rules | unit-level proof; valley feeds it via ValleySession quest_director.apply_knobs |
| `quests.opening_hook` | basic | test_config_live_quests | journey path (valley/menu/JourneyKnobs) |
| `quests.arrival_director_days` | advanced | test_config_live_quests | journey path (valley/menu/JourneyKnobs) |
| `dialogue.verbosity` | basic | test_config_live_people | journey path (valley/menu/JourneyKnobs) |
| `dialogue.variety` | advanced | test_config_live_people | journey path (valley/menu/JourneyKnobs) |
| `dialogue.quirk_tics` | advanced | test_config_live_people | journey path (valley/menu/JourneyKnobs) |
| `dialogue.deed_talk` | advanced | test_config_live_people | journey path (valley/menu/JourneyKnobs) |
| `dialogue.bark_rate` | advanced | test_config_live_people | journey path (valley/menu/JourneyKnobs) |
| `dialogue.persuasion_difficulty` | advanced | test_config_live_people | journey path (valley/menu/JourneyKnobs) |
| `history.chronicler_bias` | advanced | test_config_live_wave8a_magic_history | journey path (valley/menu/JourneyKnobs) |
| `history.era_min_years` | advanced | test_config_live_wave8a_magic_history | journey path (valley/menu/JourneyKnobs) |
| `culture.lore_variety` | advanced | test_config_live_wave10_culture_biomes_world | unit-level proof; valley feeds it via ValleySession post_m14.religion.apply_knobs |
| `culture.holiday_density` | advanced | test_config_live_wave10_culture_biomes_world, test_config_live_road_sims | FIXED: road FestivalTourneySim now takes the journey's rules (was schema default); journey path (valley/menu/JourneyKnobs); note: the dev-console festival sim in world_hud_orchestrator.gd (PC lane) is still unfed; the road one is what the player meets |
| `culture.border_blend` | advanced | test_config_live_wave10_culture_biomes_world | unit-level proof; valley feeds it via ValleySession hub_notables.apply_knobs |
| `culture.minor_observances` | advanced | test_config_live_wave10_culture_biomes_world, test_config_live_road_sims | FIXED: road FestivalTourneySim now takes the journey's rules (was schema default); journey path (valley/menu/JourneyKnobs); note: as culture.holiday_density |
| `start.near_holiday_days` | basic | test_config_live_world | journey path (valley/menu/JourneyKnobs) |
| `magic.cost_scale` | advanced | test_config_live_magic | journey path (valley/menu/JourneyKnobs) |
| `magic.will_regen` | advanced | test_config_live_magic | journey path (valley/menu/JourneyKnobs) |
| `magic.learning_speed` | advanced | test_config_live_wave8a_magic_history | journey path (valley/menu/JourneyKnobs) |
| `magic.spellmaking` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `magic.mind_spells` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `magic.profane` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `magic.lore_density` | advanced | test_config_live_wave8a_magic_history | journey path (valley/menu/JourneyKnobs) |
| `magic.guild_politics` | advanced | test_config_live_wave8a_magic_history | journey path (valley/menu/JourneyKnobs) |
| `magic.witch_hunts` | advanced | test_config_live_wave8a_magic_history | journey path (valley/menu/JourneyKnobs) |
| `magic.ley_density` | advanced | test_config_live_wave8a_magic_history | journey path (valley/menu/JourneyKnobs) |
| `magic.cast_variance` | advanced | test_config_live_magic | journey path (valley/menu/JourneyKnobs) |
| `combat.arms_level` | advanced | test_config_live_wave10_culture_biomes_world | unit-level proof; valley feeds it via ValleySession m9_world.apply_knobs |
| `combat.wounds` | advanced | test_config_live_wave7b_gameplay_rules, test_config_live_defeat | FIXED: ValleyDefeat rolls the wound at the journey's chance; a wound lowers max health (reapplied on load); journey path (valley/menu/JourneyKnobs) |
| `combat.npc_mercy` | advanced | test_config_live_wave7b_gameplay_rules, test_config_live_defeat | FIXED: ValleyDefeat: below 1 part of the weight goes unspared ('left', 6 h, 10%); above 1 the wound chance is divided by it; journey path (valley/menu/JourneyKnobs) |
| `combat.max_attackers` | advanced | test_config_live_wave7b_gameplay_rules, test_config_live_combat_valley | FIXED: was read only by a unit test; now caps the valley's per-target melee token pools; journey path (valley/menu/JourneyKnobs) |
| `combat.durability` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `monsters.migration_rate` | advanced | test_config_live_wave7a_world_systems, test_config_live_road_sims | FIXED: road WildlifeEcologySim now takes the journey's rules too (session sim already did); journey path (valley/menu/JourneyKnobs) |
| `monsters.sim_coupling` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession.ensure_lair_sim apply_knobs |
| `monsters.recolonize_years` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession.ensure_lair_sim apply_knobs |
| `monsters.named_rate` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession boss_sim.apply_knobs |
| `monsters.brood_pulse` | advanced | test_config_live_wave7a_world_systems | unit-level proof; valley feeds it via ValleySession.ensure_lair_sim apply_knobs |
| `monsters.harvest_display` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `monsters.growth_cadence` | advanced | test_config_live_wave8b_world_rules | unit-level proof; valley feeds it via ValleySession.ensure_lair_sim apply_knobs |
| `settlement.seat_grandeur` | advanced | test_config_live_wave10_culture_biomes_world | unit-level proof; valley feeds it via ValleySession institutions_hub.apply_knobs |
| `content.history_marks` | advanced | test_config_live_wave10_culture_biomes_world | unit-level proof; valley feeds it via ValleySession SiteDungeonStory.hooks(overrides_of) |
| `crafting.complexity` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `crafting.variance` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `crafting.discovery` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `crafting.spoilage` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `crafting.buff_strength` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `crafting.power_cap` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `crafting.max_quirks` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `crafting.regional_spread` | advanced | test_config_live_wave8b_world_rules | unit-level proof; valley feeds it via ValleySession m9_world.apply_knobs |
| `crafting.resource_personality` | advanced | test_config_live_wave8b_world_rules | unit-level proof; valley feeds it via ValleySession m9_world.apply_knobs |
| `crafting.lore_density` | advanced | test_config_live_wave8b_world_rules | unit-level proof; valley feeds it via ValleySession m9_world.apply_knobs |
| `crafting.feast_impact` | advanced | test_config_live_wave8b_world_rules | unit-level proof; valley feeds it via ValleySession livelihoods.apply_knobs |
| `crafting.station_required` | advanced | test_config_live_wave7b_gameplay_rules | journey path (valley/menu/JourneyKnobs) |
| `crafting.promoted_cap` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `crafting.settlement_item_cap` | advanced | test_config_live_wave7b_gameplay_rules | journey path (valley/menu/JourneyKnobs) |
| `crafting.cold_short` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `player.gather_yield` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `player.farm_variance` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `content.lock_rate` | advanced | test_config_live_wave8b_world_rules | unit-level proof; valley feeds it via ValleySession heist_sim.apply_knobs |
| `people.hardship_imprint` | advanced | test_config_live_wave7b_gameplay_rules | journey path (valley/menu/JourneyKnobs) |
| `politics.election_volatility` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `people.disease_virulence` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `tone.audio_variety` | advanced | test_config_live_wave9_society_factions | journey path (valley/menu/JourneyKnobs) |
| `player.gamble_luck` | advanced | test_config_live_wave6_reach | journey path (valley/menu/JourneyKnobs) |
| `rng.salt.crf` | advanced | test_config_live_wave12_rng_salts | journey path (valley/menu/JourneyKnobs) |
| `rng.salt.plr` | advanced | test_config_live_wave12_rng_salts | journey path (valley/menu/JourneyKnobs) |
| `player.watch_shift_pay` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `player.requisition_days` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `player.levy_days` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `player.war_band_scale` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `player.manor_raid_rate` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `player.manor_produce_scale` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |
| `player.manor_war_tax` | advanced | test_config_live_phase_b_reach | journey path (valley/menu/JourneyKnobs) |

### Chronicle (81)

Each is proved by `test_config_chronicle_reach` (two Chronicles grown 20 years from one seed, knob at default against a far value, must differ in settlements, realms, notables, caravans, prices or events; the KNOB table itself is excluded) and must be referenced as `KnobId::` in chronicle/src (config_reach R4). The walked world runs on the wizard's Chronicle (test_journey_continuity JC04), so these change the realm the player reads and walks into.

`world.landmass`, `world.sea_level`, `world.mountainousness` (region on: live), `world.river_density`, `world.lake_density`, `world.rainfall` (region on: live), `world.resource_richness`, `world.wilderness_share`, `settlement.density` (region on: live), `settlement.size_distribution` (region on: live), `settlement.max_tier` (region on: live), `settlement.growth_rate`, `people.notable_density`, `people.trait_spread`, `people.demography_rate`, `people.migration_rate`, `culture.count`, `economy.volatility`, `economy.caravan_density`, `economy.starting_wealth`, `politics.realm_structure`, `politics.realm_count`, `politics.minor_realms`, `politics.max_realm_share`, `politics.admin_capacity_mult`, `politics.war_frequency`, `politics.war_curve`, `politics.diplomacy_rate`, `politics.revolt_response`, `politics.succession_laws`, `politics.government_mix`, `politics.colony_founding`, `sim.dynamism`, `sim.injector_rate`, `sim.injector_set`, `magic.fire_spread_in_towns`, `magic.fire_spread_rate`, `sim.fire_brigade_share`, `sim.firebreak_demolition`, `sim.town_fire_rate`, `sim.rebuild_rate`, `sim.fire_lethality`, `time.days_per_season`, `combat.autoresolve_variance`, `rng.salt.sys`, `rng.salt.wg`, `rng.salt.gen`, `rng.salt.dem`, `rng.salt.eco`, `rng.salt.ppl`, `rng.salt.pol`, `rng.salt.inj`, `rng.salt.fire`, `rng.salt.mon`, `rng.salt.qst`, `rng.salt.trv`, `monsters.fauna_density`, `world.generator`, `politics.directive_days`, `politics.directive_tax_raise`, `politics.directive_tax_lower`, `politics.directive_unrest_raise`, `politics.directive_unrest_lower`, `politics.directive_peace_bonus`, `politics.directive_muster_levy`, `politics.directive_wall_cost`, `politics.directive_wall_max`, `politics.directive_min_fame`, `time.live_politics_days`, `politics.live_war_boost`, `politics.live_peace_boost`, `politics.army_speed`, `politics.siege_rate`, `politics.tax_cp_per_coin`, `politics.tax_refuse_unrest`, `politics.tax_refuse_opinion`, `economy.caravan_weather_delay`, `economy.caravan_war_delay`, `economy.caravan_raid_rate`, `politics.model`, `economy.model`

