# Lane c-packs: layered data packs

Branch `claude/cloud-c-packs`. Contains `claude/overhaul-integration` @ `e5dcbf03`. Fourth session (the third
session's uncommitted work was lost with its container; its three items were redone here on their merits).

## Fifth session, work in progress (remove this block when the hand-over section is written)

On integration `0df08346` (merged in `68886e89`). Done and pushed so far: rule rows for the data that arrived
(`creatures/*.json`, `creatures/outfits/*.json`, `ai/yard_animals.json`, `combat/voxel_gear_forms.json`); the fifth
design review's code (a row or file put back after another pack removed it is reported as a conflict, a part of a
removed row is warned about or refused, ids that differ only by letter case are warned about) in both twins with
fixtures `remover_pack`, `undo_pack`, `undo_again` and scenario `remove_then_add`; `CreatureSpec` reads through the
resolver; `ShippedCache.data_key()` moved to where the perf lane defines its own (see the merge note in the file);
pytest 157/157. **Not yet run in Godot**: `test_data_packs` section 12 (`_test_fifth_review`) and the changed
`cache.*` checks were written before the toolchain was free. Next: run them, trial merge with
`origin/claude/project-thread-vx9ycs-perf`, gates, then rewrite this README.

## State

Done for this round; see "Gates" and "Ready to merge".

- **Resolver** `game/core/data_packs.gd` + `game/core/packs/` (spec, scan, merge): `core -> theme -> packs`, add /
  override / remove by id, validation from the shared rule file `data/packs/registries.json`, conflict report,
  fingerprint, cache key.
- **Python twin and lint** `tools/mod_lint/` (`packlib/`, `mod_lint.py`, 152 pytest cases), in
  `tools/ci/data_tools_ci.sh` (3 gates: tests, example pack `--strict`, parity fixture `--check`).
- **Example pack** `tools/mod_lint/examples/example_pack/`; 14 deliberately bad fixture packs and 2 clean ones under
  `tools/mod_lint/tests/fixtures/`. Hostile cases that cannot live in git (symbolic links, mixed-case twins, device
  names, floods, oversize and deep files) are built in a temp folder by the tests.
- **In-game suite** `game/core/tests/test_data_packs.gd` (494 checks, core list). It compares the game's resolver with
  the Python one on 19 pack sets (`tests/fixtures/expected.json`).
- **Docs**: `docs/MODDING.md` (for modders), `DESIGN.md` (rules and reasons), `REGISTRY_MAP.md` (the before-state).

## Merge order (total, and where it is written)

`DESIGN.md` sections 1 and 3. Layers: core, then the active theme's `overrides/` tree (one layer, only if the theme
has that folder), then packs sorted by (`priority`, `id`). Pack ids are unique (two folders with one id refuse both),
so the order is total. Inside a pack there is one file per path; inside a file, rows apply in the file's own order;
an overridden row keeps its place, a new row goes to the end. No step reads a directory listing unsorted or depends
on the order `enabled.json` or the caller lists packs in (tested: both hand-over orders in the game, reversed
`listdir`/`walk` in Python). Paths are lower case with `/`, and `.gitattributes` is `* -text`, so the fixtures and
the fingerprint are the same bytes on Windows and Linux.

## Design review, fourth session: what was weak, what changed

| Point checked | Finding | Change | Test |
|---|---|---|---|
| No-pack path "byte-identical" | **Weak proof**: the test compared `DataRoot.load_core_json` with `DataPacks.load_json`, which with no pack is the same function called twice; `JSON.stringify` alone does not tell `1` from `1.0`. | Compared with an independent read (`FileAccess` + `JSON`, no resolver code) as one digest over 268 files: the text of each document in parsed key order **and** `RealmRng.hash_variant` (typed). Checked through `DataRoot.load_json` and `DataPacks.load_json`. | `identity.nopack.*`, `identity.digest_tells_types_apart`, `identity.digest_tells_key_order_apart` |
| Is the merge itself safe? | Not shown: only the gate in front of it was. | A pack that lays `{}` over every open file (253 files go through `merge_document`): same digest, no event. A real pack: every file it does not touch still equals the raw bytes, every file it touches differs. | `identity.blank_pack.*`, `identity.untouched_files_equal_raw_bytes` |
| Type confusion (item b, `siblings_alike`) | **Weak**: kinds were compared at the top level of a new or replaced row only. A nested value, a list item, a key the overridden row lacked but its siblings have, and a new file's keys the *first* core file lacks were unchecked. | One rule, `DataPackMerge.siblings_alike` (twin in `packlib/merge.py`): whatever a pack adds, overrides or replaces is held to the shape of its siblings at every depth (`DESIGN.md` 3.12). Same wording as before for the old cases. | fixture `hostile_siblings` (parity scenario), `siblings.*` (9 checks, one of them 12 unit cases), 5 pytest cases |
| Theme documents (item a) | **Weak**: `theme_rel` asked the layers about a file but the core folder only about a directory, so a theme folder shipped by a pack fell back to the default theme; a new theme's document was held to nothing; no test read the default theme's 74 documents through the theme address. | `theme_rel` asks every layer for files and folders, per file; `theme_json(sub)`; a new theme's document is held to the default theme's copy; `set_active_theme` is a no-op for the same id and locked. | `themedoc.*` (15 checks), `test_a_new_theme_document_is_held_to_the_default_themes_copy` |
| Disk caches (item c) | **Bug waiting**: `user://cache/craft_*.bin` and `voxel_field_*.bin` are keyed by scripts and core files; a pack that changes `structures/`, `cultures/` or `world/` would have been served the buildings and ground grown without it. Integration `e5dcbf03` added shipped caches keyed by world identity, with the same hole. | One hook, `ShippedCache.data_key()`; see "Caches". | `cache.*` (13 checks); `shipped_cache_check.sh` PASS with no pack |
| Does every failure name pack, file and id? | Yes for rows and files; pack-level refusals name the pack and say "pack refused:". Not asserted anywhere. | Asserted over every error event of the 19 parity scenarios, and one expected line per bad fixture through the CLI. | `test_every_failure_names_its_pack_file_and_row`, `test_cli_every_bad_fixture_fails_with_a_readable_line` (14) |
| Threads | `reset` and `set_active_theme` wrote the configuration without the lock. | Both take it. | `threads.first_use_is_whole` (existing) |
| Stale design text | `DESIGN.md` still said only the lint refuses duplicate keys. | Corrected (the game refuses them since the third review). | - |

### Earlier reviews (second and third sessions)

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


Third session (committed part, `23d7ac60`): a file the game ships cannot be removed; a top-level key cannot be dropped
or retyped; the game refuses duplicate keys itself; manifest text obeys the string rules; report fields are one line,
capped, with control and direction characters escaped (fixtures `hostile_shape`, `hostile_dupkeys`, `hostile_manifest`,
`hostile_report`).

Not changed, on purpose: a file of an unknown type (a README, a licence, preview art) is ignored and listed, not a
reason to refuse the pack; hidden folders (`.git`) are listed and never entered. `siblings_alike` refuses a kind of
value the game supports but ships no example of; that is the price of not writing a schema per registry.

## Security model

Packs are untrusted input and are data only. Full table: `DESIGN.md` section 6.

| Threat | Defence | Tested by |
|---|---|---|
| Running pack code | Only `pack.json` and `data/**/*.json` are opened, with `FileAccess` + `JSON`. No `load`, `ResourceLoader`, `str_to_var`, `Expression` in the resolver (source test). A pack holding any of 64 script / scene / resource / binary extensions is refused whole. | `inert.*`, fixture `hostile_script`, `test_every_code_or_resource_extension_is_forbidden` |
| Path traversal, absolute paths | No path is built from pack content except `remove_files`, whose entries are checked segment by segment; file names match a pattern; data paths are lower case, no device names, no trailing dot. | fixture `hostile_traversal`, `paths.*`, `test_data_paths_have_one_spelling_on_every_os` |
| Symbolic links | The pack folder, every entry and `enabled.json` are checked before use; Python also checks the real path. | `untrusted.symlink*`, `test_symlinks_refuse_the_pack` |
| Oversized files, floods, deep nesting | Size checked before read; caps on files, entries, bytes, packs, enabled ids, depth (bracket pre-scan), values, string and key length, report events; numbers finite. | `limits.*`, fixture `hostile_malformed`, `test_a_flood_of_stray_files_refuses_the_pack` |
| Duplicate keys | Read off the text before parsing; the file is rejected in the game and the lint. | fixture `hostile_dupkeys` |
| Type confusion | Merges keep the kind under every existing key; `siblings_alike` for everything new or replaced; append-only collections; core files and top-level keys cannot be removed. | fixtures `hostile_shape`, `hostile_siblings`, `append_only_breaker`, `broken_rows` |
| `res://` / `user://` strings reaching `load()` or rich text | Refused anywhere in a string or key, any case, with `uid://`, `file://`, `[img`, `[font`, `..` steps, absolute paths and bare resource file names; one allowed pattern (shipped fonts). Sinks read through: `UiSkin.load_font`, `UiArt.tex`, `SoundBank`. | fixtures `hostile_resource`, `hostile_strings`, `test_string_rule` (21) |
| Text that forges report lines | Report fields from a pack are one line, at most 300 characters, control / separator / direction characters written as `\uXXXX`; manifest text has no control characters. | fixtures `hostile_report`, `hostile_manifest`, `test_report_text_cannot_be_forged_by_pack_text` |
| Order or platform dependence | Everything sorted before use; exact-case folder match; duplicate ids refuse both. | `order.*`, `discover.folder_name_is_exact`, `test_listing_order_never_reaches_the_result` |

Not defended here (stated): a pack can still make the game *play* badly with legal values (a 10,000 hp deer); ranges
and references are datalint's job on the merged tree (`mod_lint` runs it), not the resolver's. Saves and co-op peers do
not yet record `DataPacks.fingerprint()` (B8).

## Caches

Two kinds of world cache exist: files in `user://cache` keyed by script hashes (`VoxelTerrainField`, `VoxelCraftJob`,
the dungeon volume), and since `e5dcbf03` the 13 files shipped in `game/shipped_cache/`, keyed by `CONTENT_VERSION` and
the world's identity. **The hook (for the perf lane to agree to):**

- `game/core/shipped_cache.gd`, new `static func data_key() -> String`: returns `DataPacks.content_key()`.
  That is `""` for the game as shipped (default theme, no theme `overrides/`, no enabled pack); otherwise a SHA-256
  over the active theme id, the bytes of that theme's documents (non-default theme only) and `DataPacks.fingerprint()`
  (ordered layers, each file's SHA-256).
- `ShippedCache.file_name(kind, identity)`: after hashing `"<kind>|v<CONTENT_VERSION>|<identity>"` it adds
  `"|data <data_key>"` **only when `data_key()` is not empty** (3 lines). With no pack nothing is added, so every
  shipped file name is unchanged and still hits; with a pack or another theme every name moves, so `find` misses all
  13 files (field, craft, dungeon) and a bake under a pack cannot overwrite a shipped name.
- `VoxelTerrainField._cache_path` and `VoxelCraftJob._sources_hash` (the `user://` keys) add `"packs <data_key>\n"`
  under the same condition (5 lines each), through the same `ShippedCache.data_key()`. One key function, three users.
- Not touched: `game/scenes/dungeon/dungeon.gd` (PC-owned). Its shipped lookup goes through `file_name`, so it misses
  under a pack; its `user://` key (`_generator_key_for` + `config_fingerprint`) does not hold `data_key()`.
  `DungeonBuilder` reads no file under `data/`, so nothing is stale today; if it starts to, add
  `_Shipped.data_key()` to that key (one line).
- Granularity: any pack misses, also one that only renames a wound. A per-registry key would be finer and is not
  worth a second code path now.

Proof with no pack: `bash tools/ci/shipped_cache_check.sh` under gslot on `6920adc7`: **PASS, 13 files, 5,817,699
bytes, rebaked bytes equal the shipped ones**. So the field, the crafts and the dungeon generate the same bytes with
this lane merged. Proof with a pack: `cache.*` in `test_data_packs` (names are the plain formula without a pack; all
three kinds move with a pack and no such file is shipped; two packs with the same id and one byte of difference get
different keys; without the pack the old keys are back; another theme has its own key that follows its bytes).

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

Each migration is covered three ways: the whole-tree digest (`identity.*`: 268 files, `DataRoot.load_json` and
`DataPacks.load_json` against an independent read of the bytes), a per-loader check that it sees pack rows and sees core rows again without the pack
(`loader.*`, `more.*`), and the unchanged goldens of the core list.

In-memory caches: every loader caches what it read (`AiData`, `CultureDress`, `UiSkin`, `StructureRegistry`,
`PeopleData`, `CottageGrammar`...). Changing the pack set therefore needs a restart; the B8 Mod Manager must say so.
Disk caches: see "Caches" below.


Registries **not** on the resolver, and why: `config/`, `input/`, `l10n/`, `packs/` (closed by design in format 1);
`valley_world.gd`'s own biome reader and `voxel_gear.gd` (PC-owned files with their own `FileAccess` readers; two lines
each when their owners allow); `res://audio/sounds.json` and theme manifests under `res://themes/` (not under
`data/`); the frozen spikes. No registry was moved in this session: the remaining ones are in PC-owned files, and the
session went to the proof and the three redone items instead.

## Coordination with c-theme (`claude/cloud-c-theme`) and c-config

Read at c-theme `76404eac` ("Meeting c-packs" / "For c-packs") and c-config `208e373b` ("For c-packs").

**The contract, this side.** c-theme owns the callers and one swap point, `game/themes/theme_data.gd`. What it needs
exists and is tested here (`themedoc.*`):

| c-theme asks | c-packs provides |
|---|---|
| `ThemeData.set_active(id)` also calls the resolver | `DataPacks.set_active_theme(id)` (no-op for the same id) |
| `ThemeData.resolve_rel(sub)` | `DataPacks.theme_rel(sub)`: files and folders asked of every layer, per-file fallback to the default theme, the literal path under the default theme |
| `ThemeData.load_json(sub)` | `DataRoot.load_json(DataPacks.theme_rel(sub))`, or `DataPacks.theme_json(sub)` |
| `set_pack_root(theme, dir)` in tests | `DataPacks.configure({"theme": id, "pack_dirs": [pack]})` with the theme's files under `<pack>/data/themes/<id>/` and a `pack.json` |
| finding 43, `DEFAULT_THEME` in `data_packs.gd` | marked `# theme-lint: ok`; `theme_lint check` passes in the trial merge |
| rule rows for the 7 moved documents | added to `data/packs/registries.json` (`themes.quests.names`, `.resolution_branches`, `.director_prose`, `.emergent_contracts`, `themes.structures.furnish_archetypes`, `.hamlet_roles`, `themes.chronicle.tags`) |

One difference from c-theme's suggested rows: only `emergent_contracts` `specs` / `clues` / `anchors` are declared
collections. A declared map means "rows are objects"; the other tables hold text or lists, so they are plain objects,
merged key by key (a pack changes or adds a key; a list is replaced whole, which suits seeded-pick pools where order
is behaviour).

`QuestData.load_all` resolves a theme's whole `quests/` folder at once; per file is better. Switch it to
`ThemeData.resolve_rel("quests/<file>")` when the adapter lands (c-theme's note; the file is theirs to edit).

**Trial merge** (throwaway worktree, not pushed): c-packs `6920adc7` + c-theme `76404eac`.

| File | Where | Conflict | Resolution |
|---|---|---|---|
| `docs/SAVES.md` | the `none:data-loader` rows after `data_root.gd` | both lanes add one row at the same line | keep both rows |
| `tools/ci/data_tools_ci.sh` | header comment list, and the gate list after `ai_budget report --check` | both lanes add gates at the same two places | keep both blocks; renumber c-theme's header line to `(23)` |
| `docs/FORK_DRIFT.md` | summary block | counts | take either side, run `fork_drift.py --root . --quiet --write-doc docs/FORK_DRIFT.md` |

No code conflict: `quest_data.gd`, `m5_quest_catalog.gd`, `structure_registry.gd`, `ui_skin.gd`,
`world_codex_model.gd` and the `.ps1` merge cleanly. The adapter, applied in the trial tree, is three edits in
`theme_data.gd`: in `set_active` add `DataPacks.set_active_theme(_active)`; in `resolve_rel`, when `base_dir` is empty,
`return DataPacks.theme_rel(sub)`; in `load_json` replace the last four lines by
`return DataRoot.load_json(DataPacks.theme_rel(sub))`. Results in the merged tree: TRIAL_RESULTS

**c-config.** `config/` is closed to packs in format 1, so no pack adds a knob today and the schema's new fields
(`reach`, `proof`, `reach_waits_on`) never pass through the resolver. When `config/schema.json` is opened: a deep
merge carries unknown fields through untouched (rule 5 of the merge), and the rule row for knobs must list `reach` as
required. Knobs registered at run time through `register_dynamic_knob` are outside this lane.

## Gates

GATES_BLOCK

Progress note (WIP, 14:00 UTC): on `53d2d4c7` (integration `aa8059c2` merged) data_tools 60/60, overhaul_checks exit 0
(pytest 67/67), mod_lint 152/152; core list running (82 of 116 done at 14:19, 0 failures; integration moved to `5c7e1292` past halfway, the run is being finished on `aa8059c2`); pack suites, shipped_cache_check and
the trial-merge suites are queued for a Godot slot.

## Shared files edited

This session:

- `game/core/shipped_cache.gd` (perf lane's file): `data_key()` and three lines in `file_name` (13 lines; "Caches").
- `game/world/grammar/voxel_craft_job.gd` (`_sources_hash`), `game/world/grammar/voxel_terrain_field.gd`
  (`_cache_path`): 5 lines each, function-scoped, no-op without a pack.
- `data/packs/registries.json`: 7 rule rows for c-theme's documents.
- `docs/FORK_DRIFT.md` regenerated at both merges.

Earlier sessions:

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
  `tools/datalint/lintlib/rules_shape.py` (S003 / S004 required keys read from `data/packs/registries.json`),
  `docs/SAVES.md` (1 row).
- No file under `game/actors/player/`, `game/people/creator/`, `game/rig/`, `game/mounts/`, `game/actors/critters/`, the
  HUD, `game/scenes/` or the named valley scripts was edited.

## Art direction (PC lead, 04:48 UTC)

No lint or schema added here assumes a voxel grid. The rule file's entries for `ai/voxel_props.json`,
`combat/voxel_gear_grids.json` and `combat/voxel_gear_volumes.json` name the id-keyed containers only
(`"required": []`): a model row may carry any model kind. Creature, weapon and figure rows have no shape rule at all.

Since then: `siblings_alike` compares kinds of JSON value only and reads no key by name, so it holds for any model
kind a row may come to describe.

## Frames owed

None. The lane adds no rendered output; with no pack active every document, every cache key and every shipped cache
byte is what it was.

## Open items (not blocking the merge)

- B8: Mod Manager screen (enable, order, the text of `DataPacks.report_text()`, "restart to apply"), and storing
  `DataPacks.fingerprint()` in saves and in the co-op handshake. A pack's own materials are numbered by pack order, so
  a world saved with packs needs the same packs.
- The three-edit adapter in `theme_data.gd` when c-theme and c-packs are both merged (above).
- `valley_world.gd` and `voxel_gear.gd` readers (PC-owned; two lines each).
- The dungeon's `user://` cache key (PC-owned; one line, only needed once the dungeon builder reads `data/`).
- `l10n/` as a pack registry (a pack that adds content needs strings) and `config/` knobs; closed in format 1.
- `siblings_alike` cannot accept a value kind the game supports but ships no example of.

## Ready to merge

READY_BLOCK
