# Lane c-packs: layered data packs

Branch `claude/cloud-c-packs`. Base: `claude/overhaul-integration` @ `187b7e51` (merged in).
Second session (takeover after the usage-limit stop at `8b84181e`).

## State

Work complete; the full core list is running at the time of this commit (data tools 60/60 and overhaul checks done).
See "Ready to merge" at the end.

What exists:

- **Resolver** `game/core/data_packs.gd` + `game/core/packs/` (spec, scan, merge): `core -> data/themes/<active>/overrides/ ->
  <mods>/<pack>/`, packs sorted by (priority, id), add / override / remove by id, per-row validation from the shared rule
  file `data/packs/registries.json`, conflict report, fingerprint.
- **Python twin and lint** `tools/mod_lint/` (`packlib/`, `mod_lint.py`, 114 pytest cases), wired into
  `tools/ci/data_tools_ci.sh` (3 gates: tests, example pack `--strict`, parity fixture `--check`).
- **Example pack** `tools/mod_lint/examples/example_pack/` and fixture packs under `tools/mod_lint/tests/fixtures/`
  (`hostile_script`, `hostile_traversal`, `hostile_malformed`, `hostile_resource`, `hostile_strings`,
  `append_only_breaker`, `broken_rows`, `wrong_manifest`, `not_a_pack_ID`, `prehistoric_only`, `second_pack`). Hostile
  cases that cannot live in git on Windows (symbolic links, mixed-case twins, device names, a trailing dot, a
  4,097-file flood, oversize and deep files) are built in a temp folder by the tests.
- **In-game suite** `game/core/tests/test_data_packs.gd` (391 checks), in the core list of
  `tools/ci/run_godot_headless_ci.ps1`. It compares the game's resolver with the Python one on 14 pack sets
  (`tests/fixtures/expected.json`: layers, fingerprint, every event, folder lists, merged documents).
- **Docs**: `docs/MODDING.md` (for modders), `DESIGN.md` (rules and reasons), `REGISTRY_MAP.md` (how each file was loaded
  before this lane; its section 3 is superseded by the inventory below).

## Design review (this session): what was weak, what changed

| Point checked | Finding | Change | Test |
|---|---|---|---|
| Path traversal in file names, `remove_files`, ids | Sound: names are matched against a pattern; `..`, `/`, `\`, `:` are refused; the resolver builds no path from pack content. | File names may no longer end in a dot (Windows opens `x.json.` as `x.json`). | `test_data_paths_have_one_spelling_on_every_os`, `paths.*` |
| `res://` / `user://` injected in data | **Weak**: only a string that *started* with a scheme was refused. A loader that joins strings, or text that reaches a rich-text label (`[img]user://...[/img]`, `[font=...]`), got through. | The rule looks anywhere in a string or key, any case; it also refuses `[img` / `[font` tags, `..` path steps and absolute paths (`/x`, `\\x`, `C:\x`). Only a whole string matching `res://fonts/<name>.ttf|otf` is allowed. | fixture `hostile_strings`, `test_string_rule` (21 cases), `strings.*` |
| Case and OS differences | **Weak**: `data/AI/Wildlife.json` overlaid `ai/wildlife.json` on Windows and was a new file on Linux; an enabled id opened a differently-cased folder on Windows only. | Data paths must be lower case and not a Windows device name; an enabled id loads only a folder spelled exactly like it (checked against the listing). | `test_mixed_case_and_device_names...`, `discover.folder_name_is_exact` |
| Symlink escape | Sound: the pack folder, every entry and `enabled.json` are checked with `is_link` before use; Python also checks the real path. | none | existing symlink tests |
| Only data files; no `load()` on pack paths | Sound: only `pack.json` and `data/**/*.json` are opened, through `FileAccess` + `JSON`; a source test bans `load(`, `ResourceLoader`, `str_to_var`, `Expression` and the like in the resolver. | Deny-list of extensions extended to 64 types (shaders, materials, meshes, archives, installers, script hosts). Data-fed engine sinks read through: `UiSkin.load_font` (font pattern), `UiArt.tex` and `SoundBank` (a name joined under a fixed folder; `..` is now refused). | `test_every_code_or_resource_extension_is_forbidden` (parametrised over the list) |
| Size and depth limits | Mostly sound (size checked before read, bracket-depth pre-scan, node / string / key caps). **Weak**: a pack with a million stray non-JSON files produced a million report lines; `enabled.json` could list thousands of ids; `1e999` parsed to infinity. | `max_entries_per_pack` 4,096 (the walk stops), `max_enabled_ids` 256, numbers must be finite. | `test_a_flood_of_stray_files...`, `limits.entry_flood_refuses_pack`, `strings.numbers_must_be_finite` |
| Deterministic pack order | Sound for the mods folder. **Weak** with two folders claiming one id: the first one handed over won. | Both are refused. Fingerprint, merged documents and report text are compared for both hand-over orders. | `order.independent_of_folder_order`, `test_duplicate_pack_ids_and_pack_cap` |
| Id collision between two packs | Defined (the later pack merges onto the earlier pack's row) but invisible in the report. | New report section "Conflicts between packs" and a `conflicts` count (game and lint). | `conflict.*`, `test_conflicts_between_packs_are_listed`, `test_two_packs_adding_the_same_new_id...` |
| What "remove" does to references | **Weak**: undefined, and removing a material shifted every later material's number (voxels store numbers); quest kinds, clock ladders, predicate fields and building types mirror compiled tables. | `append_only` collections in the rule file (9): rows may be added at the end and changed in place, never removed or reordered, by any route (row remove, container remove / replace, file replace, `remove_files`). `MatterRegistry` keeps built-in material numbers fixed under any pack. Elsewhere remove is not a cascade; `mod_lint` reports dangling references through datalint (R1xx) on the merged tree. | fixture `append_only_breaker`, `append_only.*`, `test_removing_a_row_does_not_touch_rows_that_refer_to_it`, `test_cli_datalint_catches_a_dangling_reference` |
| No-pack fast path | Byte-identical, but the first call still parsed the 2,500-line rule file and compiled its patterns. | Three folder checks decide whether anything can be layered; if not, the rule file is never opened and `load_json` is the core read. Tested on a data folder with no rule file. | `fast.*`, `nopack.*` (whole-tree digest through DataRoot and DataPacks is equal) |
| Threads | **Weak**: `_ready` was set before the layers were built, so a worker thread could read a half-built set. | Built under a mutex and published whole; merges take the same lock; the no-pack path takes none. | `threads.first_use_is_whole` |
| Line endings | The first session rewrote `game/combat/combat_data.gd` and `game/matter/matter_registry.gd` from CRLF to LF (438 and 609 changed lines for 9 and 52 real ones). | CRLF restored; the diff against integration is the real change only. | `git diff --stat` |

Not changed, on purpose: a file of an unknown type (a README, a licence, preview art) is ignored and listed, not a reason
to refuse the pack; hidden folders (`.git`) are listed and never entered.

## Inventory: every registry and loader under `data/`

"Through DataRoot" means the loader calls `DataRoot.load_json(rel)`, which is now layered itself (one edit in
`game/core/data_root.gd`; with nothing layered it is the old body, `load_core_json`). That moved all 104 direct call
sites in 50 scripts at once, PC-owned callers included, without touching their files.

| Area (files) | Loader script(s) | Migrated | How / why not |
|---|---|---|---|
| `ai/` (9) | `game/ai/ai_data.gd` (`AiData.load_doc`; `AiVoxelModels` reads through it) | yes | `has_overlay`, then `DataPacks.load_json` |
| `audio/sound_requests.json` (1) | `game/audio/sound_bank.gd` | yes | through DataRoot. `res://audio/sounds.json` is not under `data/` and is not layered |
| `biomes/` (40) | `game/world/streaming/biome_loader.gd`; `game/world/structures/m4_biome_data.gd` | yes | own readers ask `overlaid_rel`; `has_biome` and the culture fallback ask `DataPacks.file_exists` |
| `biomes/` second readers | `spawn_picker.gd`, `poi_registry.gd`, `weather_climate_sim.gd`, `fauna_ecology_sim.gd`, `herbalism_sim.gd`, `world_silhouettes.gd`, `biome_soundscape_synth.gd`, `backlog_pois_builder.gd` | yes | through DataRoot |
| `biomes/` in the valley | `game/scenes/valley/valley_world.gd` (inner `_json`, own reader) | **no** | not migrated: PC-owned until Phase A merges. A two-line change then (`DataPacks.overlaid_rel`) |
| `combat/` (26) | `game/combat/combat_data.gd` (`CombatData.file`) | yes | function-scoped edit in a PC-owned folder (9 lines; see "Shared files") |
| `combat/` second readers | `WeaponSkills`, `M9ArmourMaterials`, `M9DirectionalCombat`, `WeaponLoadoutController`, `CombatProfiles`, `CombatSysData`, `EncounterTuning` | yes | through DataRoot or `CombatData`; no edit in `game/combat/` |
| `combat/voxel_gear_volumes.json` | `game/rig/gear/voxel_gear.gd` (own reader) | **no** | not migrated: PC-owned until Phase A merges (`game/rig/`). Generated mesh data; the rule file sets no shape for it |
| `combat/voxel_gear_grids.json` | Python only (`tools/gear_grids`) | n/a | source for the generator, never read by the game |
| `config/` (10) | Chronicle C++, `SchemaConfig`, `ConfigOverrideValidator`, `ClientPrefsStore`, `SiteSource`, `GameSession` | closed | by design: knob ids are compiled into C++; `has_overlay` is false for every `config/` path |
| `crafting/` (16) | `game/crafting/crafting_data.gd`; `CcData`, `SgData`, `CulinaryBrewingSim` | yes | `has_overlay` / through DataRoot |
| `cultures/` (18) | `game/people/villagers/culture_dress.gd` (lists the folder); `CottageGrammar`; `M4BiomeData`; `UiSkin` (`_shared.json`) | yes | `DataPacks.files_at`, `overlaid_rel` |
| `cultures/` second readers | `culture_drift_vassalage.gd`, `religion_myths.gd`, `spawn_picker.gd`, `notables_v2_sim.gd`, `MindMagic`, `HeraldryGenerator`, `EpochScrubber`, `AstronomyOmensSim`, `CalendarSeasonHud` (PC, untouched) | yes | through DataRoot |
| `dialogue/` (9) | `game/people/people_data.gd` (`PeopleData.data`); `FactionLedger`, `CompanionParty`, `DeedJudge` | yes | `has_overlay` / through DataRoot |
| `input/` (1), `l10n/` (3) | `InputBinder`, `L10nStringTable` | closed | by design in format 1 (key bindings; string tables are a later registry) |
| `magic/` (19) | `game/matter/matter_registry.gd` (`read_json`, used by `MagicData`); `M9SpellComposer`, `M9CasterLawMorph`, `M9AlchemyForge`, `SimReactor` | yes | `has_overlay`; `SimReactor._read_json_abs` asks `overlaid_rel`; built-in material numbers stay fixed |
| `monsters/` (13) | `game/monsters/monster_data.gd`; `SimReactor`; `MonsterPalette`, `LairSim` | yes | `has_overlay` / `overlaid_rel` |
| `packs/registries.json` (1) | `DataPackSpec`, `tools/mod_lint`, `tools/datalint` (S003 / S004 keys) | closed | the rule file itself |
| `quests/` (11) | `game/quests/quest_data.gd`, `game/quests/m5_quest_catalog.gd` | yes | `has_overlay` |
| `structures/` (14) | `game/world/structures/structure_registry.gd` (index + listed `types/`); `game/world/interiors/interior_kit_assembler.gd` (`_vocab`); `M4BiomeData`; `LandPlan`, `FurnitureOps` | yes | `overlaid_rel`, `lists_differ` + `list_json`; through DataRoot |
| `surfacing/` (1) | `game/core/notice_feed.gd` | yes | `DataPacks.load_json` |
| `world/` (2) | `game/world/grammar/world_grammar.gd` | yes | `DataPacks.load_json` |
| `themes/fantasy/combat/` (5) | `WeaponSkills` and UI name lookups | yes | through DataRoot; `WeaponSkills` asks `DataPacks.theme_rel` |
| `themes/fantasy/crafting/` (6) | `CraftingData`, `CulinaryBrewingSim` | yes | `theme_rel` |
| `themes/fantasy/cultures/` (15) | `HamletPeople` and `TextGrammar` via `PeopleData`; `NotablesV2Sim`, `HeraldryGenerator`, `CulinaryBrewingSim` | yes | `theme_rel` + `DataPacks.file_exists` |
| same folder | `JourneyStart` (`game/scenes/valley/journey_start.gd`), `CalendarSeasonHud` | data yes, path no | read through DataRoot (layered), but still spell `themes/fantasy/`: left for c-theme / PC (valley scene, HUD) |
| `themes/fantasy/dialogue/` (15) | `game/dialogue/text_grammar.gd` (lists the folder) | yes | `DataPacks.files_at` + `PeopleData.data`; `shared()` takes the active theme |
| `themes/fantasy/magic/` (8) | `M9SpellComposer`, `WorldCodexModel` | yes | `theme_rel`; the codex's `_read_json_abs` asks `overlaid_rel` |
| `themes/fantasy/monsters/` (5) | `MonsterData`, `WorldCodexModel`, `MonsterArchitecture` | yes | `theme_rel` / through DataRoot |
| `themes/fantasy/quests/` (4) | `QuestData`, `M5QuestCatalog` | yes | `has_overlay` (c-theme moves the path spelling in these two files) |
| `themes/fantasy/structures/` (3) | `HeraldryGenerator`, `SettlementSignage`, `MonsterArchitecture`, `WorldCodexModel` | yes | through DataRoot (the paths are c-theme's) |
| `themes/fantasy/ui/` (13) | `game/ui/ui_skin.gd` (lists and reads) | yes | `DataPacks.file_exists`, `overlaid_rel` |
| Theme manifests in `res://themes/*/data/` | `ThemeRegistry` | n/a | not under `data/`; `res://` paths are never layered |
| `spikes/hamlet/` copies of loaders | frozen spike | no | left alone on purpose |
| Python tools (`datalint`, `config_lint`, `m4_check`, `ai_*`, `gear_grids`, `textgen_preview`...) | read core `data/` | n/a | they lint core data; `mod_lint --emit-merged` gives them a merged tree |

Each migration is covered three ways: the whole-tree digest (`nopack.whole_tree_digest_identical`: 268 files, equal
through `DataRoot` and `DataPacks`), a per-loader check that it sees pack rows and sees core rows again without the pack
(`loader.*`, `more.*`), and the unchanged goldens of the core list.

Caches: every loader caches what it read (`AiData`, `CultureDress`, `UiSkin`, `StructureRegistry`, `PeopleData`,
`CottageGrammar`...). Changing the pack set therefore needs a restart; the B8 Mod Manager must say so.

## Coordination with c-theme (`claude/cloud-c-theme`)

`git diff --stat origin/claude/overhaul-integration...origin/claude/cloud-c-theme` checked at `4319f1ae`. Files both
lanes edit:

| File | c-theme | c-packs | Result of a trial merge |
|---|---|---|---|
| `game/quests/quest_data.gd`, `game/quests/m5_quest_catalog.gd` | theme path spelling | layered read in the JSON reader (first session, 9 lines each) | merges cleanly |
| `game/world/structures/structure_registry.gd` | furnish table moved to theme data | `_read_json_dict`, group listing | merges cleanly |
| `game/ui/ui_skin.gd` | `default_skin_dir` | four file checks and reads further down | merges cleanly |
| `game/ui/codex/world_codex_model.gd` | six theme paths, `theme_id` | `_read_json_abs` | merges cleanly |
| `tools/ci/run_godot_headless_ci.ps1` | `test_theme_data` | `test_data_packs` | merges cleanly |
| `tools/ci/data_tools_ci.sh` | 2 gates | 3 gates | **conflict**: both add gates at the same place; keep both blocks |
| `docs/SAVES.md` | one row | one row | **conflict**: keep both rows |
| `docs/FORK_DRIFT.md` | counts | counts | **conflict**: regenerate |

Trial merge: `git merge-tree --write-tree HEAD origin/claude/cloud-c-theme` (c-theme @ `4319f1ae`). Three conflicts, all
of the "both lanes appended here" kind; no code conflict.

For whoever merges both lanes:

- c-theme's `ThemeData` reads through `DataRoot.load_json`, so it is layered already. It keeps its own active theme id.
  Add one line to `ThemeData.set_active`: `DataPacks.set_active_theme(_active)`, so the theme's `overrides/` layer,
  a pack's `themes` filter and `DataPacks.theme_rel` follow the same id. Until then `DataPacks` stays on `fantasy`,
  which is today's behaviour.
- `ThemeData.resolve_rel` and `DataPacks.theme_rel` apply the same fallback (active theme, else default).
- Still spelling `themes/fantasy/`, left to c-theme / PC: `journey_start.gd:163`, `calendar_season_hud.gd:509,528`,
  and the callers c-theme already moved on its branch.

## Shared files edited

- `game/core/data_root.gd`: `load_json` layered, old body kept as `load_core_json` (12 lines).
- `game/combat/combat_data.gd` (**PC-owned folder**): `CombatData.file`, 9 lines, function-scoped, CRLF kept.
- `game/matter/matter_registry.gd`: layered `read_json`; built-in material numbers fixed under packs (52 lines, CRLF kept).
- Loaders, function-scoped, 2 to 20 lines each: `ai_data.gd`, `notice_feed.gd`, `world_grammar.gd`, `monster_data.gd`,
  `people_data.gd`, `quest_data.gd`, `m5_quest_catalog.gd`, `crafting_data.gd`, `cc_data.gd`, `sg_data.gd`,
  `biome_loader.gd`, `m4_biome_data.gd`, `culture_dress.gd`, `ui_skin.gd`, `structure_registry.gd`,
  `interior_kit_assembler.gd`, `text_grammar.gd` (CRLF kept), `sim_reactor.gd`, `world_codex_model.gd`,
  `cottage_grammar.gd`, `hamlet_people.gd`.
- One-line theme path edits: `weapon_skills.gd`, `m9_spell_composer.gd`, `notables_v2_sim.gd`,
  `culinary_brewing_sim.gd` (2 lines).
- `tools/ci/data_tools_ci.sh` (3 gates), `tools/ci/run_godot_headless_ci.ps1` (`test_data_packs` in the core list),
  `tools/datalint/lintlib/rules_shape.py` (S003 / S004 required keys now read from `data/packs/registries.json`),
  `docs/SAVES.md` (1 row), `docs/FORK_DRIFT.md` (regenerated).
- No file under `game/actors/player/`, `game/people/creator/`, `game/rig/`, `game/mounts/`, `game/actors/critters/`, the
  HUD, or the named valley scripts was edited.

## Art direction (PC lead, 04:48 UTC)

No lint or schema added here assumes a voxel grid. The rule file's entries for `ai/voxel_props.json`,
`combat/voxel_gear_grids.json` and `combat/voxel_gear_volumes.json` name the id-keyed containers only
(`"required": []`): a model row may carry any model kind. Creature, weapon and figure rows have no shape rule at all.

## Frames owed

None. The lane adds no rendered output; with no pack active every document is the one the game read before.

## Open items (not blocking the merge)

- B8: Mod Manager screen (enable, order, the text of `DataPacks.report_text()`), and storing
  `DataPacks.fingerprint()` in saves and in the co-op handshake. Built-in material numbers are stable under any pack
  set; a pack's own materials are numbered by pack order, so a world saved with packs needs the same packs.
- `valley_world.gd` and `voxel_gear.gd` readers once Phase A has merged (two lines each).
- `l10n/` as a pack registry (a pack that adds content needs strings); closed in format 1.
- The engine's JSON parser keeps the last of two equal keys; `mod_lint` rejects the file. The lint is stricter.

## Ready to merge

Pending the core list result.
