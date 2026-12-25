# Registry map: how every file under `data/` is loaded today

Lane c-packs, written against `claude/overhaul-integration` @ `3dd7b6eb` (267 JSON files, 17 areas).
It is the input for the layered resolver in `DESIGN.md`, and describes the loaders **as they were before the lane**.
What each loader does now is the inventory table in `README.md`. "Loader" means the code that opens the file and
parses it; "caller" means code that asks a loader for rows. This lane owns loaders; c-theme owns callers.

## 1. What is true for every registry

- **Format.** Everything under `data/` is UTF-8 JSON. Nothing else is read from there (no `.tres`, no scenes).
- **Root.** The game finds `data/` through `DataRoot` (`game/core/data_root.gd`): explicit override,
  `REALM_DATA_DIR`, `<exe dir>/data`, then (editor only) `res://../data`. An exported build reads the folder
  beside the executable, so anything the runtime needs must live under `data/`.
- **No single loader.** There are three kinds of reader:
  1. `DataRoot.load_json(rel)`, called directly from 51 non-test scripts (101 call sites);
  2. per-area loader classes that open the file themselves with `FileAccess` + `JSON` (some keep a cache,
     some have their own root override for tests);
  3. Python tools, which read the same files with `json.load` and never go through the game.
- **C++ does not read registries.** `chronicle/` reads only `config/schema.json` and a preset, by a path the
  caller passes in. `gdx/` (voxel engine) reads no data file; biome placement is pushed in from GDScript.
  Some registries are mirrored as append-only C++ tokens (`chronicle/src/core_tokens.h`: situation kinds,
  building type tags, clock ladders, predicate fields; `knob_ids.h` is generated from the schema). A pack can
  add rows to those registries, but a new row has no core index until C++ is rebuilt.
- **Lint.** Three linters cover the data, all Python, all read-only:
  - `tools/datalint/` (rules S001-S005, R101-R112, U201-U203, K301-K302; `docs/DATALINT.md`) is the
    cross-area linter. It has a GitHub workflow (`.github/workflows/datalint.yml`) but is **not** in
    `tools/ci/data_tools_ci.sh`.
  - `tools/config_lint.py` (L1-L27) owns `data/config/**` and some cross-file rules (gate 1 of `data_tools_ci`).
  - One tool per generated or tuned area: `m4_check`, `surfacing_lint`, `ui_skin_lint`, `input_lint`,
    `client_prefs`, `audio_audit`, `gear_grids`, `world_grammar`, `combat_profiles`, `ai_schedules`,
    `ai_combat`, `ai_traffic`, `ai_props`, `biome_sheets`, `textgen_preview` (all gated in `data_tools_ci`).
- **Runtime validation.** Several loader classes have a `validate()` that re-checks references at load
  (`CraftingData`, `MonsterData`, `QuestData`, `CombatSysData`, `CcData`, `SgData`). They are independent
  re-implementations of parts of datalint, not a shared rule source.
- **Goldens and digests.** No test hashes a raw data file. Goldens are taken from what the loaders *produce*
  (registry hashes, generated meshes, plans, worlds). Any change to a merged document therefore moves them,
  and an unchanged document cannot. That is the property the resolver's no-pack test checks.

## 2. Per-area map

Columns: **Id key** is how a row is identified inside the file (`list/id` = a list of objects keyed by `id`,
`map` = an object whose keys are the ids). **Golden** names suites that exercise the loader's output (counts, digests,
generated plans). Most are core-list suites; these exist under `game/**/tests/` but are **not** in the core
list: every name ending in `_integrated`, `test_m4_structures_in_game`, `test_structure_registry_132`,
`test_combat_profiles`, `test_input_and_prefs_wiring`. The lists are the direct users, not every indirect one.

### 2.1 `ai/` (9 files)

| File | Rows / id key | Loader | Lint / generator | Callers | Golden |
|---|---|---|---|---|---|
| `ambient_barks.json` | bark pools by key | `AiData.load_doc(id)` (`game/ai/ai_data.gd`, cached) | none | `ambient_bark_gate.gd` | `test_valley_life` |
| `belorgard_places.json` | `zones` map | `AiData` | `ai_schedules check` | `belorgard_places.gd`, `valley_residents.gd` | `test_resident_schedules` (plan digest) |
| `belorgard_residents.json` | `residents` list/`name`, `zone_map` | `AiData` | `ai_schedules check` | `resident_schedule_table.gd` | `test_resident_schedules` |
| `combat_enemies.json` | `enemies` list/`id` | `AiData` | `ai_combat check` | `combat_brain.gd`, `encounter_actor.gd`, `beast_striker.gd` | `test_combat_brains` |
| `mounts.json` | `horses` list/`id` | `AiData` | none | `game/mounts/mount_data.gd` | `test_valley_mounts`, `test_horse_ride` |
| `road_traffic.json` | `roads`, `group_types` list/`id`; `classes` map | `AiData` | `ai_traffic check` | `road_traffic.gd` | `test_ai_round_three` |
| `valley_clock.json` | flat settings | `AiData` | none | `valley_clock.gd` | `test_day_clock`, `test_living_clock` |
| `voxel_props.json` (1.9 MB, generated) | `models` map | `AiData` via `AiVoxelModels` | `ai_props check` + `export --check` | `ai_props.gd`, wildlife, traffic | `test_grounded_props`, `test_prop_collision` |
| `wildlife.json` | `animals` list/`id` | `AiData` | none | `wildlife_herds.gd` | `test_valley_life` |

### 2.2 `audio/` (1 file)

| File | Rows / id key | Loader | Lint | Callers | Golden |
|---|---|---|---|---|---|
| `sound_requests.json` | `sounds` list/`id` (empty today) | `SoundBank` (`game/audio/sound_bank.gd`) through `DataRoot.load_json`; merged with `res://audio/sounds.json`, which is **not** under `data/` | `audio_audit --strict` | every `SoundBank.play` caller | `test_audio_bank`, `test_audio_pack_146` (counts) |

Sound rows name audio files inside the game's own `res://audio/`. A pack must not be able to point one at an
arbitrary path (see `DESIGN.md`, security rule on path-like strings).

### 2.3 `biomes/` (40 files)

| File | Rows / id key | Loader | Lint | Callers | Golden |
|---|---|---|---|---|---|
| `_index.json` | `biomes` list/`id` | `BiomeLoader` (`game/world/streaming/biome_loader.gd`, own `_read_json_file`, optional explicit dir); also `DataRoot.load_json` in `spawn_picker.gd`, `poi_registry.gd`, `weather_climate_sim.gd`, `fauna_ecology_sim.gd`, `herbalism_sim.gd`, `world_silhouettes.gd`, `biome_soundscape_synth.gd` | datalint S003-S005, R101, U202/U203; `biome_sheets` audit; `m4_check` | terrain streamer, spawn picker, codex | `test_terrain_streamer_integrated`, `test_valley_ground`, `test_m6_integrated` |
| `_pois.json` | `pois` list/`id` | `DataRoot.load_json` in `poi_registry.gd`, `backlog_pois_builder.gd` | datalint R103, R109 | POI placement | `test_world_grammar` |
| `_shared_palette.json` | `groups` map | `BiomeLoader`, `M4BiomeData` (`game/world/structures/m4_biome_data.gd`, own reader) | datalint S003, U203; `biome_sheets` | structure palettes | `test_m4_structures_in_game` |
| `<biome>.json` x37 | one document per id; file name = `id` (S004); inner `quirks` list/`id`, `pois` list/`poi` | `BiomeLoader._json`, `M4BiomeData`, `SgData`, `CottageGrammar`, `WorldCodexModel._read_json_abs` | datalint S003/S004 | as above | as above |

Per-file registries (`biomes/`, `cultures/`, `structures/types/`) need the index and the file to change
together (datalint S005).

### 2.4 `combat/` (26 files)

All rows are read through `CombatData.file(rel)` / `CombatData.combat(name)`
(`game/combat/combat_data.gd`: own `FileAccess` read, per-process cache, `root` override for tests), except
where a second loader is named.

| File | Rows / id key | Second loader | Lint | Golden |
|---|---|---|---|---|
| `_index.json` | file list | none | none | none |
| `armour_pieces.json` | `pieces`, `constructions` list/`id` | `M9ArmourMaterials`, `CraftingData` | datalint R104 | `test_m9_magic_combat_integrated` |
| `combat_systems.json` | nested settings | `CombatSysData` (has `validate()`) | none | `test_combat_sys` |
| `defeat.json` | `outcomes` list/`id` | none | datalint R106 | none |
| `destruction.json` | `targets` list | none | none | none |
| `encounter_tuning.json` | `encounters` map | `EncounterTuning` (clears the `CombatData` cache) | none | none in the core list |
| `families.json` | `families` list/`id` | `WeaponSkills` (`DataRoot.load_json`) | none | `test_creator_journey`, `test_ws7_economy` |
| `feedback.json`, `gore.json`, `group_fights.json`, `impact_feel.json`, `input_modes.json`, `loadouts.json`, `personalities.json`, `vitals.json` | mixed: lists keyed `id`, maps, flat settings | `M9DirectionalCombat` reads `input_modes` | none | combat feel suites |
| `gear_materials.json` | `materials`, `treatments`, `states`, `rules` list/`id` | `M9ArmourMaterials` | datalint R104 | none |
| `hit_zones.json` | `zones` list/`id` | `M9DirectionalCombat` | none | none |
| `improvised.json` | `items` list/`tag` | none | datalint R107/R108 | none |
| `movesets.json` | `families` map | `M9DirectionalCombat`, `WeaponLoadoutController` | none | `test_combat_sys`, `test_rig` |
| `perks.json` | `perks` list/`id` | `WeaponSkills` | none | `test_creator_journey`, `test_ws7_economy` |
| `profiles.json` | `families` map, `archetypes` list/`key` | `CombatProfiles` | `combat_profiles check` | `test_combat_profiles` |
| `shields.json` | `shields` list/`id` | `WeaponLoadoutController` | datalint R107/R108, U201 | none |
| `stances.json` | `stances`, `styles` list/`id` | `M9DirectionalCombat` | none | none |
| `voxel_gear_grids.json` | `items`, `legend` map (hand-drawn source) | Python only | `gear_grids check` | none |
| `voxel_gear_volumes.json` (generated) | `items` map | `VoxelGear` (`game/rig/gear/voxel_gear.gd`) | `gear_grids export --check` | `test_bow_draw_pose` (mesh digests) |
| `weapons.json` | `melee`, `ranged`, `ammo`, `thrown` list/`id` | `WeaponSkills`, `M9DirectionalCombat`, `CraftingData`, `CcData` | datalint R107/R108, U201 | `test_creator_journey`, `test_ws7_economy` |

### 2.5 `config/` (10 files) - not a pack registry

| File | Rows / id key | Loader | Lint | Golden |
|---|---|---|---|---|
| `schema.json` | `knobs` list/`key`, `rng_streams` list/`stream`, `groups`, `rules` list/`id` | Chronicle C++ (by path), `SchemaConfig`, `GameSession`, `ConfigOverrideValidator`, plus six scripts that read knob defaults | `config_lint` L1-L27, `config_docs --check`, `config_fuzz` | world goldens of every Chronicle test; `knob_ids.h` is generated from it |
| `presets/*.json` x6, `examples/*.json` x2 | override documents | Chronicle C++ (by path), `SchemaConfig`, `WatchMode` | `config_lint` | `test_m6_integrated` |
| `client_prefs.json` | `prefs` list/`key`, `groups` list/`id` | `ClientPrefsStore` | `client_prefs` check | `test_input_and_prefs_wiring` |

The knob schema drives world generation in C++ and the knob ids are compiled in. It stays closed to packs in
format 1; rule overrides belong in a preset-style override document, which is a later step.

### 2.6 `crafting/` (16 files)

Loader: `CraftingData._load_json` (`game/crafting/crafting_data.gd`, own reader, instance `data_dir` override,
has `validate()` with R104-style checks). It loads every `crafting/<stem>.json`, every
`themes/fantasy/crafting/<stem>.json`, and five files from other areas (`monsters/loot`, `monsters/materials`,
`magic/materials`, `combat/weapons`, `combat/armour_pieces`).

| File | Rows / id key | Other loaders | Lint | Golden |
|---|---|---|---|---|
| `materials.json` | `materials` list/`id` | `MatterRegistry.read_json`, `M9ArmourMaterials`, `CcData`, `SgData` | datalint R104 | `test_crafting_integrated`, `test_ws7_economy`, matter suites |
| `ingredients.json` | `ingredients` list/`id` | `CcData`, `SgData`, `CulinaryBrewingSim` | datalint R104 | `test_stealth_gather_integrated` |
| `processes.json` | `heat_sources`, `quench_media`, `tempers`, `stations` list/`id` | `CcData` | none | `test_m7_craft_crime_integrated` |
| `cooking.json` | `methods`, `dish_templates`, `drink_templates`, `buffs` list/`id` | `CcData`, `CulinaryBrewingSim` | none | same |
| `cuisines.json` | `cultures` map | `CcData`, `CulinaryBrewingSim` | datalint R102 | same |
| `alchemy.json`, `derivation.json`, `inventory.json`, `knowledge.json`, `quirks.json` | lists keyed `id` (`derivation.pipeline` keyed `name`) | none | none | `test_crafting_integrated`, `test_ws7_economy` |
| `palettes.json` | `ramps` map | `ui_art` (Python) | none | none |
| `npc_profiles.json` | `per_biome_profiles` map | none | datalint R101 | none |
| `parts.json`, `properties.json`, `examples.json`, `_index.json` | lists without ids / docs | none | datalint K302 (`knobs_requested`) | none |

### 2.7 `cultures/` (18 files)

| File | Rows / id key | Loader | Lint | Golden |
|---|---|---|---|---|
| `_index.json` | `cultures` list/`id` | `DataRoot.load_json` in `culture_drift_vassalage.gd`, `religion_myths.gd`, `spawn_picker.gd`, `notables_v2_sim.gd` | datalint S005, R102 | `test_m6_integrated` |
| `<culture>.json` x11 | one document per id; file name = `id`; inner `holidays` list/`id`, `dress` map | `CultureDress` (lists the folder with `DirAccess`), `CcData`, `CottageGrammar`, `M4BiomeData`, `MindMagic`, `CalendarSeasonHud`, `HeraldryGenerator` | datalint S003/S004, U202; `ui_skin_lint`; `textgen_preview` | `test_hamlet_integration`, `test_creator_rules` |
| `_shared.json` | `values` map, `epithet_triggers` list/`tag`, `policy_tags` | `UiSkin` (palette groups) | datalint R110 | `test_ui_skin` |
| `_eras.json`, `_myth.json`, `_observances.json`, `_religion.json`, `_settlement_identity.json` | maps and lists (`_myth.beats` list/`id`, `_eras.detectors` list/`kind`) | `ReligionMyths`, `EpochScrubber`, `CalendarSeasonHud`, `AstronomyOmensSim`, `WorldCodexModel` | datalint R106 | `test_config_validator_and_calendar_hud` |

`CultureDress` enumerates `data/cultures/` by directory listing; the order it sees is sorted by the caller.

### 2.8 `dialogue/` (9 files)

Loader: `PeopleData.data(rel)` (`game/people/people_data.gd`, cached by absolute path, `root_override` for
tests), used as `D` by `TextGrammar`, `DialogueService`, `BarkDirector`.

| File | Rows / id key | Other loaders | Lint | Golden |
|---|---|---|---|---|
| `attitudes.json` | `verbs` list/`id` | none | none | `test_ws3_talk` |
| `barks.json` | `triggers` list/`id` | none | none | `test_ws3_talk` |
| `context.json` | `variables` map | none | `textgen_preview` | same |
| `deed_surfacing.json` | `freshness_ladder`, `source_framing` list/`id`, deed judgement tables | `FactionLedger`, `CompanionParty`, `CcData` (`DataRoot.load_json`), `DeedJudge` | datalint R106, `config_lint` L18/L19, `surfacing_lint` | `test_crime_chain`, `test_creator_journey`, `test_ws7_economy` |
| `documents.json` | `generators` list/`id` | none | none | none |
| `quirk_hooks.json`, `voice.json` | lists and maps | none | datalint K302 | `test_ws3_dialogue_s09` |
| `topics.json` | `topics` list/`id` | none | none | `test_ws3_talk` |
| `_index.json` | file list | none | none | none |

### 2.9 `input/` (1 file) and `l10n/` (3 files) - not pack registries in format 1

| File | Rows / id key | Loader | Lint | Golden |
|---|---|---|---|---|
| `input/actions.json` | `actions` list/`id` (127) | `InputBinder` (`DataRoot.load_json`) | `input_lint`, `shortcut_clash_lint`, `client_prefs` | `test_input_and_prefs_wiring` (action count) |
| `l10n/schema.json` | `required_groups` list/`id` | `L10nStringTable` | none | `test_l10n_string_table` |
| `l10n/ui_<locale>.json` x2 | nested string groups, keyed by dotted path | `L10nStringTable` (own byte read, explicit dir override) | `test_l10n_string_table` (key parity, hash) | same |

Input actions are a client concern (key bindings), so they stay closed. String tables are a good later
registry (a pack that adds content needs strings), noted in "remaining".

### 2.10 `magic/` (19 files)

| File | Rows / id key | Loader | Lint | Golden |
|---|---|---|---|---|
| `materials.json` | `materials` list/`name`, `requested_base_links` map | `MatterRegistry.read_json` (`game/matter/matter_registry.gd`), `SimReactor`, `M9ArmourMaterials`, `CraftingData` | datalint R104, U201 | matter suites, `test_step0_core` (it is a `DataRoot` core file) |
| `spells.json` | `spells` list/`id` (68) | `MagicData` (via `MatterRegistry.read_json`), `M9SpellComposer` | datalint R106 | `test_valley_spell_matter` |
| `forms.json`, `substances.json` | `forms`, `substances` list/`id` | `MagicData`, `M9SpellComposer`, `M9CasterLawMorph` | none | `test_valley_spell_matter` |
| `budgets.json`, `costs.json`, `progression.json` | maps / settings (`progression.ranks` list) | `MagicData` | none | same |
| `modifiers.json`, `reagents.json` (list/`tag`), `compose.json`, `interactions.json` | lists keyed `id` (compose `matrix` has no id) | `M9SpellComposer`, `M9AlchemyForge` | none | `test_m9_magic_combat_integrated` |
| `legality.json` (`regimes` map), `npc_casters.json` (`archetypes` list/`id`) | | `M9CasterLawMorph` | none | same |
| `deeds.json`, `effect_ops.json`, `guilds.json`, `ley.json`, `prevalence.json`, `surges.json` | lists keyed `id` | not read by the game yet (design data) | datalint R106 | none |

### 2.11 `monsters/` (13 files)

Loader: `MonsterData` (`game/monsters/monster_data.gd`, `_read_json` / `_load_required`, has `validate()`); it
also reads `themes/fantasy/monsters/{species,lairs,tribes}.json` for display names.

| File | Rows / id key | Other loaders | Lint | Golden |
|---|---|---|---|---|
| `species.json` | `species` map (106) | `SgData`, `WorldCodexModel` | datalint S003, R107, R108, R111 | `test_bestiary_integrated` |
| `archetypes.json`, `behaviours.json`, `bodies.json` (`plans`), `tribes.json` | maps | none | datalint R111 | same |
| `lairs.json` | `lairs`, `classes` map | `LairSim` via `MonsterData`, `WorldCodexModel` | datalint R107/R108 | same |
| `loot.json` | `items`, `hoards` map | `CraftingData` | datalint R107/R108 | `test_crafting_integrated`, `test_ws7_economy` |
| `materials.json` | `materials` map (27) | `MatterRegistry`, `SimReactor`, `CraftingData` | datalint R104, U201 | matter suites |
| `palette.json` | `groups` map | `MonsterPalette` via `MonsterData` | none | rig digests |
| `sim_responses.json` | `responses` map | `SimReactor` via `MonsterData` | datalint R112 | `test_bestiary_integrated` |
| `ecology.json`, `spawn_rows.json`, `_index.json` | settings / list without ids | none | datalint R101 | same |

### 2.12 `quests/` (11 files)

Loaders: `QuestData` (`game/quests/quest_data.gd`) and `M5QuestCatalog` (`game/quests/m5_quest_catalog.gd`);
both take an optional base dir and read through `DataRoot.load_json(absolute path)`. Both also read
`themes/fantasy/quests/*`.

| File | Rows / id key | Lint | Golden |
|---|---|---|---|
| `quest_kinds_m4.json`, `situation_kinds.json` | `kinds` list/`id`; `core_index` mirrors a C++ enum | datalint R106, R109, R112; `m4_check`; `surfacing_lint` | `test_quests_integrated`, Chronicle goldens |
| `story_templates.json`, `dark_templates.json` | `templates` list/`id` | datalint S003, R105, U201; `doccounts` | `test_quests_integrated` |
| `approaches.json`, `clocks.json` (`ladders`), `director.json` (`nudges`), `job_sources.json` (`sources`), `predicates.json` (`fields`) | lists keyed `id`; clock ladders and predicate fields mirror C++ tokens | datalint R106 | same |
| `consequences.json` | `rows` map (77) | datalint R106, R110 | same |
| `_index.json` | file list | none | none |

### 2.13 `structures/` (14 files)

Loader: `StructureRegistry` (`game/world/structures/structure_registry.gd`, own `_read_json_dict`, optional
data dir). It reads `_index.json`, then lists `structures/types/` with `DirAccess` to find the group files.

| File | Rows / id key | Other loaders | Lint | Golden |
|---|---|---|---|---|
| `_index.json` | `registry` list/`id` (132) | none | datalint S005; `doccounts` | `test_m4_structures_in_game`, `test_m5_structures_integrated`, `test_structure_registry_132` |
| `types/<group>.json` x9 | `types` list/`id`; ids unique across the nine files (U201) | none | datalint S003, R103, U201; `m4_check` | same |
| `_vocab.json` | `rooms`, `hours`, `player_verbs`, `services` map | `InteriorKitAssembler`, `FurnitureOps` | datalint R103 | interior suites |
| `variation_matrix.json` | `biomes`, `cultures`, `government`, `temple_form`, `era` map | `M4BiomeData` | datalint R101-R103 | `test_m4_structures_in_game` |
| `settlements.json` | `kinds`, `layouts`, `districts` map | `LandPlan` (`DataRoot.load_json`) | datalint R103 | `test_m12_craft_civic_integrated` |
| `examples.json` | `examples` list/`id` | not read by the game | none | none |

`bt.<id>` building-type tags are append-only C++ tokens in `chronicle/src/core_tokens.h`.

### 2.14 `surfacing/` (1 file)

| File | Rows / id key | Loader | Lint | Golden |
|---|---|---|---|---|
| `channels.json` | `channels`, `deeds`, `situations`, `world_events` map | `NoticeFeed` (`game/core/notice_feed.gd`, `DataRoot.load_json`, optional explicit path) | `surfacing_lint --strict` against `docs/SIM_CONTRACT.md` | `test_step0_core` |

### 2.15 `world/` (2 files)

| File | Rows / id key | Loader | Lint | Golden |
|---|---|---|---|---|
| `roadside_vignettes.json` | `types` list/`name` (27) | `WorldGrammar` (`game/world/grammar/world_grammar.gd`, `DataRoot.load_json`) | `world_grammar check` (Python mirror of the planner) | `test_world_grammar` (plan digest) |
| `valley_grammar_inputs.json` | `settlements`, `keep_clear` list/`name`, `zones` | same | same | same |

### 2.16 `themes/fantasy/` (74 files): the only theme folder under `data/`

Theme files are **not overlays of core files**. They are separate documents that hold the setting's nouns
and text, keyed by the core ids, and each loader joins the two by id.

| Folder | Files | Id key | Loader | Lint | Golden |
|---|---|---|---|---|---|
| `combat/` | `armour`, `barks`, `styles`, `weapons`, `wounds` | maps keyed by core id | `WeaponSkills` (`styles`); the rest is read by name lookups in UI | datalint R107 | `test_creator_journey`, `test_ws7_economy` |
| `crafting/` | `dishes`, `grammar`, `ingredients`, `materials`, `processes`, `quirks` | `nouns` map keyed by core id | `CraftingData` | datalint R104 | `test_crafting_integrated`, `test_ws7_economy` |
| `cultures/` | one file per culture + `_eras`, `_myth`, `_observances`, `_religion` | file name = `culture`; `deities`, `holidays` map | `HamletPeople` / `TextGrammar` via `PeopleData`, `CalendarSeasonHud`, `NotablesV2Sim`, `HeraldryGenerator`, `JourneyStart` | datalint S003/S004, R102; `textgen_preview` (names and lines, 20 seeds) | name digests in `test_hamlet_integration`, `test_creator_rules` |
| `dialogue/` | 15 grammar files | symbol -> expansions | `TextGrammar` (lists the folder; `theme` argument already exists) | `textgen_preview` floors | `test_ws3_dialogue_s09`, `test_ws3_talk` |
| `magic/` | `schools`, `spells`, `reagents`, `casters`, `guilds`, `barks`, `tomes`, `spell_grammar` | maps keyed by core id (`tomes` list/`id`) | `M9SpellComposer` (`schools`), `WorldCodexModel` | datalint R107 | `test_m9_magic_combat_integrated` |
| `monsters/` | `species`, `lairs`, `tribes`, `items`, `names` | maps keyed by core id | `MonsterData`, `WorldCodexModel` | datalint R107 | `test_bestiary_integrated` |
| `quests/` | `text_kinds`, `text_templates`, `text_consequences`, `nouns` | maps keyed by core id | `QuestData`, `M5QuestCatalog` | datalint R105 | `test_quests_integrated` |
| `structures/` | `types`, `settlements`, `heraldry` | `types` map (132) | `HeraldryGenerator`, `SettlementSignage`, `MonsterArchitecture`, `WorldCodexModel` | datalint R103, R107 | `test_m12_craft_civic_integrated` |
| `ui/` | 13 skins, one per culture + `neutral`, `dark` | file name = skin id | `UiSkin` (`game/ui/ui_skin.gd`, lists the folder) | `ui_skin_lint --strict`, `ui_art` contrast | `test_ui_skin`, `test_ui_reskin` |

Every one of these loaders writes the literal `themes/fantasy/` into its path. That literal is the c-theme
lane's edit; the resolver gives them one place to ask (`DataPacks.theme_rel`).

### 2.17 Theme data that is not under `data/`

`game/themes/` holds the M10 headless theme model: `ThemeRegistry` (pack validation and switching),
`ThemeOpRegistry`, `PlannerCore`, the `fantasy` adapter, and the `prehistoric` and `steampunk` packs with
their own `data/*_theme.json` inside `res://`. Those are single-file "theme manifests" with role tokens; they
are loaded with `DataRoot.load_json` on a `res://` path and are separate from `data/themes/fantasy/`.

## 3. Loader inventory (the things to migrate)

| # | Loader | File | Reads | Root override | Cache | Risk |
|---|---|---|---|---|---|---|
| 1 | `AiData.load_doc` | `game/ai/ai_data.gd` | `ai/*` | none | per id | low |
| 2 | `WorldGrammar` | `game/world/grammar/world_grammar.gd` | `world/*` | none | instance | low |
| 3 | `NoticeFeed` | `game/core/notice_feed.gd` | `surfacing/channels.json` | explicit path | instance | low |
| 4 | `SoundBank` | `game/audio/sound_bank.gd` | `audio/sound_requests.json` | explicit rel | instance | low |
| 5 | `CombatData.file` | `game/combat/combat_data.gd` | `combat/*`, `config/schema.json` | `root` | per rel | medium (PC lanes edit `game/combat/`) |
| 6 | `MatterRegistry.read_json` | `game/matter/matter_registry.gd` | three material files, `magic/*` through `MagicData` | none | none | medium |
| 7 | `PeopleData.data` | `game/people/people_data.gd` | `dialogue/*`, theme dialogue and culture files, `config/schema.json` | `root_override` | per path | medium |
| 8 | `MonsterData` | `game/monsters/monster_data.gd` | `monsters/*`, theme monsters | none | instance | medium |
| 9 | `QuestData`, `M5QuestCatalog` | `game/quests/` | `quests/*`, theme quests | base dir | instance | medium |
| 10 | `CraftingData` | `game/crafting/crafting_data.gd` | `crafting/*`, theme crafting, five cross-area files | `data_dir` | instance | medium |
| 11 | `CcData`, `SgData` | `game/crime/cc_data.gd`, `game/gather/sg_data.gd` | cross-area subsets | none | instance | medium |
| 12 | `StructureRegistry` | `game/world/structures/structure_registry.gd` | `structures/_index.json`, `structures/types/*` (directory listing) | data dir | static | medium-high |
| 13 | `BiomeLoader`, `M4BiomeData` | `game/world/streaming/`, `game/world/structures/` | `biomes/*` | explicit dir | instance | high (terrain goldens) |
| 14 | `CultureDress`, `UiSkin`, `TextGrammar` | folder listers | `cultures/*`, theme `ui/`, theme `dialogue/` | various | static | high (UI, PC lanes nearby) |
| 15 | `VoxelGear`, `AiVoxelModels` | generated mesh data | `combat/voxel_gear_volumes.json`, `ai/voxel_props.json` | none | static | low value: generated by Python tools |
| 16 | direct `DataRoot.load_json` call sites | 51 scripts | everything | none | none | these are callers (c-theme boundary) |
| 17 | `L10nStringTable`, `InputBinder`, `ClientPrefsStore`, `SchemaConfig`, `ConfigOverrideValidator`, Chronicle C++ | config, input, strings | closed in format 1 | | | not migrated by design |

`spikes/hamlet/` keeps frozen copies of several loaders (`combat_data.gd`, `matter_registry.gd`,
`people_data.gd`, `hamlet_data_root.gd`). They are an older spike and are left alone.

## 4. What this means for the resolver

1. **One document in, one document out.** Every loader ends in "parse the JSON at `<data>/<rel>`". A resolver
   that answers `load_json(rel)` with the layered result fits every loader without changing what it does next.
2. **Ids are regular enough for one merge rule.** Rows are either a map keyed by id, or a list of objects that
   all carry the same id field (`id` in 80% of lists; `name`, `key`, `tag`, `poi`, `stream`, `kind` in the
   rest). Lists without an id field are small ordered tables and are replaced whole.
3. **Themes are a second address space, not an overlay.** `themes/<theme>/<area>/<file>` documents are joined
   to core rows by the loader. The theme layer of the chain is therefore two things: the theme's own files,
   and an optional `themes/<theme>/overrides/` tree that patches core files.
4. **Folder listers need a listing call.** `StructureRegistry`, `CultureDress`, `UiSkin`, `TextGrammar` and
   `BiomeLoader.has` look at the folder. A pack that adds a file is invisible to them until they ask the
   resolver for the list.
5. **Closed registries.** `config/`, `input/` and (for now) `l10n/` do not accept pack overlays.
6. **Lint is Python only today.** The runtime cannot run datalint. The shared rule source is the table of
   required keys and id keys per registry, moved into one JSON file that datalint and the runtime both read;
   `tools/mod_lint` additionally runs the full datalint rule set over the merged tree.
