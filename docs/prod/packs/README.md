# Lane c-packs: layered data packs

Branch `claude/cloud-c-packs`. Contains `claude/overhaul-integration` @ `6453f306`. Sixth session (2026-12-18); what
it did is the next section, the hand-over is the last.

## State

Done for this round; see "Hand-over".

- **Resolver** `game/core/data_packs.gd` + `game/core/packs/` (spec, scan, merge): `core -> theme -> packs`, add /
  override / remove by id, validation from the shared rule file `data/packs/registries.json`, conflict report,
  fingerprint, cache key.
- **Python twin and lint** `tools/mod_lint/` (`packlib/`, `mod_lint.py`, 159 pytest cases), in
  `tools/ci/data_tools_ci.sh` (3 gates: tests, example pack `--strict`, parity fixture `--check`).
- **Example pack** `tools/mod_lint/examples/example_pack/`; 14 deliberately bad fixture packs and 5 clean ones under
  `tools/mod_lint/tests/fixtures/`. Hostile cases that cannot live in git (symbolic links, mixed-case twins, device
  names, floods, oversize and deep files, `.tres` / `.tscn` / `.gd` / `.res` files) are built in a temp folder by the
  tests.
- **In-game suite** `game/core/tests/test_data_packs.gd` (core list). It compares the game's resolver with the
  Python one on 20 pack sets (`tests/fixtures/expected.json`).
- **Docs**: `docs/MODDING.md` (for modders), `DESIGN.md` (rules and reasons), `REGISTRY_MAP.md` (the before-state,
  not kept current: the table below is).

## Sixth session (2026-12-18)

Checked on the branch first: the work an earlier session was said to have lost (theme documents through the
resolver, `siblings_alike`, craft and field caches keyed by pack content) is all committed (`themedoc.*`,
`siblings.*`, `cache.*`; `DataPackMerge.siblings_alike` and its Python twin).

| Item | What | Proof |
|---|---|---|
| Merges | integration `abe8c832` (`5b07ab07`), `07954815` (`22492204`), `2b115976` (`41e781dc`), `cd896c90` (`35ca7bbf`), `4881c47a` (`7508bed6`; a helper pushed the same merge as `835d5a72`, identical tree, joined at `8dc04d55`) and `eaaf71f4` (`acee5c28`, release-smoke files only). The only conflict each time was `docs/FORK_DRIFT.md`, regenerated with `fork_drift.py --write-doc` | `fork_drift --check` fresh |
| Rule rows | integration had added 8 data files with no rule row, so `mod_lint` failed `test_spec_covers_every_open_data_file` and the parity fixture went stale (data_tools 58/60 on the first merge). Rows added for `ai/animal_voices.json` (`species` map), `ui/codex_words.json` (`chapters`, `entries` maps), `world/settlement_people.json`, `world/settlement_talk.json` (plain objects), `world/settlement_animals.json` (`habits` map, `rules` list by `id`), `world/settlement_rules.json` (`trades` by `id`, `centres`, `patterns` maps; `layout_bias` has a `""` key and is left a plain object), `world/journey_starts.json` (`places` by `place`), `dungeons/site_kinds.json` (`origins`, `packs` maps). No model kind or grid assumed. Their readers already read through `DataRoot.load_json`. | mod_lint 159/159, `sixth.rule_row.*` (8) |
| More rule rows | later heads added `combat/view_framing.json` (plain object; read through `CombatData`) and `world/settlement_dress.json` (`trades` map; `sizes` holds lists and stays plain). Both readers already use the resolver | `sixth.rule_row.*` (now 10), mod_lint 159/159 |
| Migration: `SettlementPlanner.biome_settlement` | cloud F's planner read `biomes/<id>.json` with its own `FileAccess` + `JSON.parse_string`; now `DataRoot.load_json` (the same read when nothing is layered; null when missing or not JSON). 5 lines, function-scoped | `sixth.planner.*` (6): no pack = core block, missing biome = `{}`, a pack's override and new biome are seen, core again without the pack; settlement suites (Gates) |
| INBOX 12:44 proof | one key function: `ShippedCache.data_key()` (core data hash, memoised per data folder; `DataPacks.content_key()` asked on every call and folded in when not `""`). `VoxelTerrainField._cache_path` and `VoxelCraftJob._sources_hash` add it when a layer is active. `cache.*` proves it for prefab data (`structures/`); new `sixth.terrain_*` proves it for terrain data: a pack changing one number in a biome's `terrain` block moves `data_key`, the shipped field name (no such file shipped) and the field's `user://` key, and all come back without the pack | `cache.*`, `sixth.terrain_*` (4); `test_shipped_cache` 6/6 (its SC05 is the perf lane's copied-data miss); `shipped_cache_check.sh` (Gates) |

Left as they are, on purpose: the biome id lists in `GameSession` (`schema` cache) and
`ConfigOverrideValidator._discover_biome_ids` list `biomes/` with `DirAccess`. They decide which biome ids a world
config may name, and the Chronicle C++ reads core `data/` itself, so a pack biome offered there would be accepted
by the validator and unknown to the generator. Open them with `config/` (order 3 below).

## Merge order (total, and where it is written)

`DESIGN.md` sections 1 and 3. Layers: core, then the active theme's `overrides/` tree (one layer, only if the theme
has that folder), then packs sorted by (`priority`, `id`). Pack ids are unique (two folders with one id refuse both),
so the order is total. Inside a pack there is one file per path; inside a file, rows apply in the file's own order;
an overridden row keeps its place, a new row goes to the end. No step reads a directory listing unsorted or depends
on the order `enabled.json` or the caller lists packs in (tested: both hand-over orders in the game, reversed
`listdir`/`walk` in Python). Paths are lower case with `/`, and `.gitattributes` is `* -text`, so the fixtures and
the fingerprint are the same bytes on Windows and Linux.

## Design review, fifth session: what was wrong, what changed

| Point checked | Finding | Change | Test |
|---|---|---|---|
| Remove, then add (two packs) | **Wrong report.** Pack A removes a row, pack B (written against the game) names the same id: B's row was added as a plain `add` with no hint that it undid A, and it was absent from "Conflicts between packs". | A row that arrives after another layer removed it is a new row (validated as one, appended at the end), its event carries the remover as `previous`, and `add` / `add file` with another pack as `previous` are conflicts. `DESIGN.md` 3.12. | fixtures `remover_pack`, `undo_pack`, `undo_again`, parity scenario `remove_then_add`; `undo.*` (game); `test_putting_back_what_another_pack_removed_is_a_reported_conflict` (all 6 hand-over orders give one report) |
| Override of a removed row | **Weak.** B's partial override (`{"id": "fox", "spook_dist": 4}`) of a row A removed became a stub row: legal where the collection requires only its id, and silent. | Not merged onto a hidden copy of the core row (which pack's intent wins must not depend on one). Where keys are required the row is refused and the reason names the remover; elsewhere it is added with a warning that names the keys every other row has and it lacks. A second remove is a no-op that names the first remover. | `undo.part_of_a_removed_row_*`, `undo.second_remove_names_the_first`, `test_a_part_of_a_row_cannot_stand_in_for_a_row_another_pack_removed` |
| Remove and add of one id in one pack | Sound, undocumented: `remove` then `add`, the row moves to the end, no conflict; in an append-only collection the remove is refused and the second row is an override. | Written down (`DESIGN.md` 3.12, `MODDING.md`). The report printed "pack:x over pack:x" for it; it now prints "pack:x (after its own remove)". | `undo.remove_then_add_in_one_pack_is_no_conflict` |
| Conflicts between two packs | **Weak.** Owners were tracked per row and per exact key path: B changing `spawn.rate` after A replaced `spawn` whole was reported as a change over core. | The owner of a value is its own claim, else the nearest value around it that a layer set or replaced. | `conflict.inside_a_value_another_pack_replaced`, `test_a_change_inside_what_another_pack_replaced_whole_is_a_conflict` |
| Ids that shadow core | Override of a core id is reported (`override ... over core`). **Not shown:** `Deer` beside `deer` is a second row on every platform (ids are compared exactly), which is almost always a mistake. | Added as before, with a warning naming the twin. File paths were already lower case only. | `undo.case_twin_is_warned_about`, `test_an_id_that_differs_only_by_case_is_added_and_warned_about` |
| What a theme layer may replace | Sound in code, written nowhere, half tested (closed folders only). | Written (`DESIGN.md` 1): rows and values of open registries as a pack may; never closed folders, the rule file, any `themes/...` document, a non-lower-case path, append-only order; no manifest, so no file removal and no priority; only `*.json` is read; a pack over the theme is not a "conflict between packs". | `theme5.*` (6 checks), `test_what_a_theme_layer_may_and_may_not_replace` |
| A broken pack | Sound: every failure is collected, nothing throws, the layer set is built without it. Proven only pack by pack. | No code change. One test with a good pack beside four broken ones and a missing folder, through `pack_dirs` and through a mods folder with `enabled.json`, and a cut-off `enabled.json`. | `broken.*` (10 checks), `test_a_broken_pack_is_dropped_with_a_reason_and_the_rest_still_load` |
| The game really starts | Not shown before: the suites call the resolver, not the launcher. | Run by hand, once: a mods folder (`REALM_MODS_DIR`) whose `enabled.json` names the example pack, `hostile_script` (a `.gd` and a `.tres`), `hostile_malformed`, a pack with a cut-off `pack.json` and one that is not installed; `godot --headless --path game -- --check-boot`. | `REALM_LAUNCHER_BOOT_CHECK PASS`, 0 errors in the log; `DataPacks.report_text()` in the same setting lists 2 layers (example pack, the readable part of `hostile_malformed`), 10 changes and 7 rejections, each with its pack and reason ("pack refused: data/ai/payload.gd: packs are data only; .gd files are not allowed", "pack refused: pack.json is not valid JSON", "enabled pack 'not_installed' has no folder", ...) |
| `.tres` / `.tscn` / `.gd` / `.res` in a pack | Sound: the pack is refused whole, each file named. **Weak in two places:** the deny-list lacked `.escn` (an exported scene the engine loads like a `.tscn`) and `.gde` (encrypted script), and the test that claimed to cover "the list" covered 14 fixed names. | 19 extensions added (83 now: `escn`, `gde`, more resource kinds, archives); `escn` and `gde` also refused as bare file names inside data. Both twins now walk the whole list from the rule file, lower and upper case; the game test also asks the engine that none of the four planted files is in the resource cache afterwards. | `hostile.whole_deny_list_refuses_the_pack`, `test_the_whole_deny_list_refuses_a_pack_in_any_letter_case`, `broken.tres_tscn_gd_res_refuse_the_pack_each_by_name`, `broken.no_script_or_resource_of_a_pack_was_loaded` |
| Order and platform | Re-read: every listing is sorted by code point before use (ids and data paths are ASCII by rule), no key or fingerprint holds an absolute path, hidden files are listed on every OS, links include Windows junctions (reparse points). | none | existing `order.*`, `test_listing_order_never_reaches_the_result`; `undo.same_result_for_every_hand_over_order` |
| New data from integration | `creatures/*.json`, `creatures/outfits/*.json`, `ai/yard_animals.json`, `combat/voxel_gear_forms.json` had no rule row (the spec-coverage test failed after the merge); `combat/voxel_gear_grids.json` is gone. `CreatureSpec` read with its own `FileAccess`. | Four rule rows (lists merged by `name` for `bones` / `parts` / `legs`; the document must carry its `id`; nothing about what a part is), the dead row removed, `CreatureSpec` on the resolver. | `test_spec_covers_every_open_data_file`, `creature.*` |
| Shipped caches (INBOX 12:44) | The perf lane wrote its own `ShippedCache.data_key()` after this lane's. Two versions of one function. | One function, the perf lane's; see "Caches". | `cache.*` (hold under either version), trial merge below |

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
| Only data files; no `load()` on pack paths | Sound: only `pack.json` and `data/**/*.json` are opened, through `FileAccess` + `JSON`; a source test bans `load(`, `ResourceLoader`, `str_to_var`, `Expression` and the like in the resolver. | Deny-list of extensions extended to 64 types (shaders, materials, meshes, archives, installers, script hosts). Data-fed engine sinks read through: `UiSkin.load_font` (font pattern), `UiArt.tex` and `SoundBank` (a name joined under a fixed folder; `..` is now refused). | `test_every_code_or_resource_extension_is_forbidden` (14 names; the whole list is walked since the fifth session) |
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
| Running pack code | Only `pack.json` and `data/**/*.json` are opened, with `FileAccess` + `JSON`. No `load`, `ResourceLoader`, `str_to_var`, `Expression` in the resolver (source test). A pack holding any of 83 script / scene / resource / archive / binary extensions, in any letter case, anywhere in its folder, is refused whole; none of its files is loaded. | `inert.*`, fixture `hostile_script`, `hostile.whole_deny_list_refuses_the_pack`, `test_the_whole_deny_list_refuses_a_pack_in_any_letter_case`, `broken.no_script_or_resource_of_a_pack_was_loaded` |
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

## Caches (INBOX 12:44): the hook agreed with the perf lane

Two kinds of world cache exist: files in `user://cache` keyed by script hashes (`VoxelTerrainField`, `VoxelCraftJob`,
the dungeon volume) and the 13 files shipped in `game/shipped_cache/`, keyed by `CONTENT_VERSION` and the world's
identity.

**The hook is one function, `ShippedCache.data_key()` in `game/core/shipped_cache.gd`, and its pack part is
`DataPacks.content_key()`.** Nothing else keys a world cache on packs.

- `DataPacks.content_key() -> String` (this lane's side of the contract; static, cheap, memoised, safe from worker
  threads): `""` for the game as shipped (default theme, no theme `overrides/`, no enabled pack, also when an
  enabled pack was refused); otherwise a SHA-256 over the active theme id, the bytes of that theme's documents
  (non-default theme only) and `DataPacks.fingerprint()` (the ordered layers, each file's SHA-256).
- `ShippedCache.data_key()` is what callers use: `ShippedCache.file_name` folds it into every shipped name, and
  `VoxelTerrainField._cache_path` and `VoxelCraftJob._sources_hash` add it to their `user://` keys (5 lines each,
  this lane's edits, unchanged by the perf lane's branch).

**Resolved at `dd7ff24b`** (merge of integration `ef298243`, which holds the perf lane): the perf lane's function with the one change below is the only `data_key()`; `_pack_key()` is gone. The rest of this section is the history of how the two versions met.

**Both lanes wrote that function.** State of the two branches then:

| | this branch | perf (`origin/claude/project-thread-vx9ycs-perf` `d8167dab`; `origin/claude/prod-perf` holds the same) |
|---|---|---|
| `data_key()` | `DataPacks.content_key()`: `""` without a pack | SHA-256 of the JSON under `DATA_DIRS` (biomes, cultures, structures, world, themes, magic), plus `DataPacks.content_key()` looked up by name; never `""`; memoised per data folder |
| `file_name` | adds `"|data <key>"` only when the key is not `""`, so the 13 names on integration are unchanged | always adds it; the 13 files were rebaked under new names |
| its test | `cache.*` in `test_data_packs` | `SC05` in `test_shipped_cache` (a copied data folder with two changed files misses) |

**Agreed shape (the perf lane's version wins; it is their file):** when the two branches meet, git reports two
conflict hunks in `shipped_cache.gd` (this branch keeps its function at the place the perf lane put its own, so the
clash is visible instead of leaving two functions of one name). Take the perf lane's side of both, then make one
change inside its `data_key()`: ask for the pack part on every call instead of inside the memo.

```gdscript
		_data_key = ctx.finish().hex_encode().substr(0, 32)     # core data only: memoised per data folder
		_data_key_dir = root
	var out := _data_key
	_data_mutex.unlock()
	var packs := DataPacks.content_key()                        # "" as shipped; memoised by DataPacks
	return out if packs == "" else (out + packs).sha256_text().substr(0, 32)
```

and delete `_pack_key()` (the lookup by name is not needed once `DataPacks` exists). Reason for the change: the perf
lane's memo is keyed by the data folder alone, so a theme set after the first lookup (`ThemeData.set_active` calling
`DataPacks.set_active_theme`), or a test that configures a pack, would go on getting the key of the game without
it. With no pack the value, and so every name the perf lane baked, is exactly what its own version gives.
`cache.*` fails on the unchanged perf version for this reason (it switches packs without `reset_data_key()`), which
is the fault it is there to catch.

`cache.*` holds under either version: with no pack the key is stable and the default inn finds its shipped file;
with a pack the key and all three kinds of name move, no such file is shipped and the inn misses; two packs with
one id and one byte of difference get different keys; a pack that is enabled and refused changes nothing; without
the pack the old key, names and hit are back; another theme has its own key that follows its bytes.

Not touched: `game/scenes/dungeon/dungeon.gd` (PC-owned). Its shipped lookup goes through `file_name`, so it misses
under a pack; its `user://` key (`_generator_key_for` + `config_fingerprint`) does not hold `data_key()`.
`DungeonBuilder` reads no file under `data/`, so nothing is stale today; if it starts to, add `_Shipped.data_key()`
to that key (one line). Granularity: any pack misses, also one that only renames a wound. A per-registry key would
be finer and is not worth a second code path now.

This lane does not change what the field, the crafts or the dungeon generate, so `CONTENT_VERSION` is not raised
and nothing is rebaked here.

**Proof, fifth session (all on Linux, through the shared Godot limiter):**

| What | Where | Result |
|---|---|---|
| No pack: the shipped files are still what the game generates | `tools/ci/shipped_cache_check.sh` on this branch (`53f9f63a`) | **PASS**: 13 files, 5,817,699 bytes, rebaked bytes equal the shipped ones (bake 92 s) |
| No pack: lookups hit | `test_shipped_cache` on this branch | 4/4 (SC04: the default inn finds its file) |
| A real pack, enabled the way a player enables it (`REALM_MODS_DIR` with `enabled.json` naming the example pack) | `test_shipped_cache` on this branch | SC04 fails as it must: `inn=` (empty), the lookup misses. 3/4; the three others do not depend on packs |
| Trial merge with the perf lane, resolved as above | this branch `53f9f63a` + `d8167dab`, one conflicted file (`shipped_cache.gd`, two hunks) | `test_data_packs` **545/545** (all `cache.*`), the perf lane's `test_shipped_cache` **5/5** (SC05, its mod test, included; SC04 hits the perf lane's rebaked names) |
| The same merge with the perf lane's `data_key()` left as it is | same tree | `test_data_packs` 541/545: `cache.craft_key_changes_with_a_pack`, `cache.field_key_changes_with_a_pack`, `cache.a_pack_misses_every_shipped_file` (moved=0), `cache.keys_follow_pack_content_not_pack_name`. The memo keeps the first answer, so a pack configured later changes no key. This is why the one change is needed |

## Inventory: every registry and loader under `data/`

"Through DataRoot" means the loader calls `DataRoot.load_json(rel)`, which is now layered itself (one edit in
`game/core/data_root.gd`; with nothing layered it is the old body, `load_core_json`). That moved all 104 direct call
sites in 50 scripts at once, PC-owned callers included, without touching their files.

| Area (files) | Loader script(s) | Migrated | How / why not |
|---|---|---|---|
| `ai/` (10) | `game/ai/ai_data.gd` (`AiData.load_doc`; `AiVoxelModels` and `YardAnimals` read through it) | yes | `has_overlay`, then `DataPacks.load_json` |
| `audio/sound_requests.json` (1) | `game/audio/sound_bank.gd` | yes | through DataRoot. `res://audio/sounds.json` is not under `data/` and is not layered |
| `biomes/` (40) | `game/world/streaming/biome_loader.gd`; `game/world/structures/m4_biome_data.gd` | yes | own readers ask `overlaid_rel`; `has_biome` and the culture fallback ask `DataPacks.file_exists` |
| `biomes/` second readers | `spawn_picker.gd`, `poi_registry.gd`, `weather_climate_sim.gd`, `fauna_ecology_sim.gd`, `herbalism_sim.gd`, `world_silhouettes.gd`, `biome_soundscape_synth.gd`, `backlog_pois_builder.gd` | yes | through DataRoot |
| `biomes/` in the settlement planner | `game/world/settlement/settlement_planner.gd` (`biome_settlement`) | yes (sixth session) | `DataRoot.load_json`; 5 lines |
| `biomes/` in the valley | `game/scenes/valley/valley_world.gd` (`_StreamBiomeLoader._json`) | yes (fifth session) | `overlaid_rel`, then `DataPacks.load_json`; 5 lines in a PC-owned file, the old read when nothing is layered |
| `combat/` (26) | `game/combat/combat_data.gd` (`CombatData.file`) | yes | function-scoped edit in a PC-owned folder (9 lines; see "Shared files") |
| `combat/` second readers | `WeaponSkills`, `M9ArmourMaterials`, `M9DirectionalCombat`, `WeaponLoadoutController`, `CombatProfiles`, `CombatSysData`, `EncounterTuning` | yes | through DataRoot or `CombatData`; no edit in `game/combat/` |
| `combat/voxel_gear_volumes.json` | `game/rig/gear/voxel_gear.gd` (`VoxelGear.data`) | yes (fifth session) | `overlaid_rel`, then `DataPacks.load_json`; 4 lines in a PC-owned file. Generated mesh data; the rule row names the `items` map only |
| `combat/voxel_gear_forms.json` | Python only (`tools/gear_grids`) | n/a | source for the generator, never read by the game; a pack that changes it changes nothing until the volumes are regenerated |
| `creatures/` (21) and `creatures/outfits/` (3) | `game/creatures/creature_spec.gd` (`_read`, `species_ids`) | yes (fifth session) | `overlaid_rel` + `DataPacks.files_at`; 8 lines. `CreatureSpec.add_dir` folders are outside the data root and are read as before (tests and tools only: no pack path is ever handed to it) |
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
| `res://people/data/named_faces.json`, `res://audio/sounds.json` | `game/people/`, `SoundBank` | n/a | shipped inside the game package, not under `data/`; not layered |
| `spikes/hamlet/` copies of loaders | frozen spike | no | left alone on purpose |
| Python tools (`datalint`, `config_lint`, `m4_check`, `ai_*`, `gear_grids`, `textgen_preview`...) | read core `data/` | n/a | they lint core data; `mod_lint --emit-merged` gives them a merged tree |

Each migration is covered three ways: the whole-tree digest (`identity.*`: 268 files, `DataRoot.load_json` and
`DataPacks.load_json` against an independent read of the bytes), a per-loader check that it sees pack rows and sees core rows again without the pack
(`loader.*`, `more.*`), and the unchanged goldens of the core list.

In-memory caches: every loader caches what it read (`AiData`, `CultureDress`, `UiSkin`, `StructureRegistry`,
`PeopleData`, `CottageGrammar`...). Changing the pack set therefore needs a restart; the B8 Mod Manager must say so.
Disk caches: see "Caches" below.


### On the resolver, and not

**On it:** every registry under `data/` that format 1 opens: `ai`, `audio`, `biomes`, `combat`, `crafting`,
`creatures`, `cultures`, `dialogue`, `magic`, `monsters`, `quests`, `structures`, `surfacing`, `world` and every
`themes/<theme>/` document. After this session no game script reads an open file under `data/` with a plain
`FileAccess` call that the resolver does not stand in front of (checked by listing every script that uses
`DataRoot.dir()` / `DataRoot.path()` and reading what it does with the path).

**Not on it, with the reason and the order to open them in:**

| Registry | Why not yet | Order |
|---|---|---|
| `l10n/` (string tables) | closed in format 1. A pack that adds content needs words for it, so this is the first one B8 needs. Needs its own merge rule (key -> text per language, no rows) and a rule that a pack may add keys and not change the game's | 1 |
| `res://audio/sounds.json`, `res://people/data/named_faces.json` | not under `data/` at all; a pack cannot reach `res://`. Move the documents under `data/` first (their owners' call), then they are on the resolver through `DataRoot` with no further work | 2 |
| `config/` (world-generation knobs, the New Journey schema) | closed by design: knob ids are compiled into the Chronicle C++ and c-config's `live` flag ties each to code. Opening it means "a pack may change defaults and ranges of existing knobs, never add one"; do it with c-config, after its lane merges | 3 |
| `input/` (key bindings) | closed by design: the player's bindings are the player's. A pack should never ship them; keep closed | never |
| `packs/registries.json` | the rule file itself; a pack that could change the rules could switch them off | never |
| `spikes/hamlet/` copies of loaders | frozen spike code | never |

## Coordination with c-theme (`claude/cloud-c-theme`) and c-config

Read at c-theme `b9db9bca` ("Meeting c-packs" / "For c-packs") and c-config `208e373b` ("For c-packs").

**API c-theme (and any caller) should use.** Callers never open a file under `data/` themselves:

| Need | Call |
|---|---|
| a document under `data/` | `DataRoot.load_json(rel)` (layered; the plain read when nothing is layered) |
| one of the active theme's documents | `DataPacks.theme_json("quests/nouns.json")`, or `DataRoot.load_json(DataPacks.theme_rel(sub))` |
| the path of a theme document or folder | `DataPacks.theme_rel(sub)` (per-file fallback to the default theme) |
| does a file exist / what is in a folder | `DataPacks.file_exists(abs_path)`, `DataPacks.files_at(abs_dir)`, `DataPacks.list_json(dir_rel)`; never `FileAccess.file_exists` / `DirAccess.get_files_at` on `data/` |
| switch theme | `DataPacks.set_active_theme(id)`, before anything reads theme data (loaders cache what they read) |
| a loader with its own absolute path | `var rel := DataPacks.overlaid_rel(path)`; when it is not `""`, read `DataPacks.load_json(rel)` instead of the file |
| key a disk cache on design data | `ShippedCache.data_key()`, never `DataPacks.content_key()` directly |
| show the player what packs did | `DataPacks.report_text()`; `DataPacks.report()["conflicts"]` / `["errors"]` for a badge |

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

**Trial merge, fifth session** (throwaway worktree, not pushed): this branch at `53f9f63a` + c-theme `b9db9bca`.

| File | Where | Conflict | Resolution |
|---|---|---|---|
| `docs/SAVES.md` | the `none:data-loader` rows after `data_root.gd` | both lanes add one row at the same line | keep both rows |
| `tools/ci/data_tools_ci.sh` | header comment list, and the gate list after `ai_budget report --check` | both lanes add gates at the same two places | keep both blocks; renumber c-theme's header line |
| `docs/FORK_DRIFT.md` | summary block | counts | take either side, run `fork_drift.py --root . --quiet --write-doc docs/FORK_DRIFT.md` |

No code conflict. Godot in the merged tree, as merged (no adapter): `test_data_packs` **545/545** (the suite as it was
at `53f9f63a`), `test_theme_data` **46/46**. c-theme's fourth session saw 493/494 there
(`themedoc.pack_patches_theme_document_by_key`) and asked for a rerun: it passes now, with this branch's own
`registries.json`. The earlier failure was not reproduced; that run used a hand-edited rule file, the one known
difference, and its cause was not looked for further.

With the adapter applied, three edits in `game/themes/theme_data.gd` (c-theme's file; not pushed anywhere):

1. `set_active`: after `_active = normalize(theme_id)` add `DataPacks.set_active_theme(_active)`;
2. `resolve_rel`: when `base_dir` is empty, `return DataPacks.theme_rel(sub)`;
3. `load_json`: replace the last four lines by `return DataRoot.load_json(DataPacks.theme_rel(sub))`.

Results: `test_data_packs` **545/545**, `test_theme_data` **46/46**, `test_theme_fantasy_digest` **PASS (4/4 sections
identical)**. So the adapter can land with whichever of the two lanes merges second.

**c-config.** `config/` is closed to packs in format 1, so no pack adds a knob today and the schema's new fields
(`reach`, `proof`, `reach_waits_on`) never pass through the resolver. When `config/schema.json` is opened: a deep
merge carries unknown fields through untouched (rule 5 of the merge), and the rule row for knobs must list `reach` as
required. Knobs registered at run time through `register_dynamic_knob` are outside this lane.

## Gates

**Last merge, integration `6453f306`** (`8c5cf242`; parity fixture regenerated in `b9212cb9` because
`ai/wildlife.json` gained a `settlements` block; no new data file, so no new rule row). On `b9212cb9`, toolchain
rebuilt (gdx and chronicle sources changed) and reimported: `test_data_packs` **569/569**, `test_shipped_cache`
**6/6**, `test_shipped_cache_fresh` **2/2** (0 script errors), `shipped_cache_check.sh` **PASS** (14 files,
30,772,094 bytes, byte-identical), `data_tools_ci.sh` **60/60**, mod_lint 159/159. The settlement, region and
overhaul gates below were not rerun on this head.

**Sixth session, final, on `8dc04d55`** (= integration `4881c47a` + this lane; `acee5c28` adds only integration's
release-smoke files from `eaaf71f4`, no input of these gates). Linux, Godot through the shared limiter, toolchain
rebuilt and project reimported after the merge:

| Gate | Result |
|---|---|
| `test_data_packs` (core list) | **569/569**, 0 script errors (494 at the start of the fifth session; + `sixth.*`) |
| `test_shipped_cache` / `test_shipped_cache_fresh` | **6/6** / **2/2** (no pack: shipped files hit) |
| `tools/ci/shipped_cache_check.sh` | **PASS**: 14 files, 30,772,094 bytes; rebaked bytes equal the shipped ones |
| `test_region_plan` (reads biomes through `DataRoot`) | **71/71** |
| `test_settlement_planner`, `_places`, `_start`, `_reasons`, `_doors`, `_actors` (delta for the planner migration) | all PASS (planner 20/20, reasons 53/53), 0 script errors |
| `tools/ci/data_tools_ci.sh` | **60/60** |
| `tools/ci/overhaul_checks_ci.sh` | exit 0, pytest 69/69 |
| mod_lint pytest / parity fixture / example pack `--strict` | 159/159 / current / rc 0 |

One false alarm on the way, recorded so nobody chases it: on `a5a71f22` four settlement suites failed with
`Identifier "SettlementDress" not declared` and the planner suite timed out, because the project had not been
reimported after a merge that added that `class_name`. After the toolchain rerun (reimport) all six pass.

Digests: no pack is active in any of these runs, and the no-pack path is `load_core_json`; `identity.*` (268-file
digest against an independent read) passes inside `test_data_packs`, the shipped cache rebakes byte-identical.

## Shared files edited

Sixth session:

- `game/world/settlement/settlement_planner.gd` (cloud F): `biome_settlement`, 5 lines, function-scoped; the same read
  when nothing is layered.
- `data/packs/registries.json`: 10 rule rows for data files integration added.
- `game/core/tests/test_data_packs.gd`: `sixth.*`.
- `docs/FORK_DRIFT.md` regenerated at each merge.

Fifth session:

- **PC-owned, function-scoped:** `game/scenes/valley/valley_world.gd` (`_StreamBiomeLoader._json`, +5 lines),
  `game/rig/gear/voxel_gear.gd` (`VoxelGear.data`, 2 lines changed, +2). Both read the file exactly as before when
  no layer touches it.
- `game/creatures/creature_spec.gd` (creatures lane): `_read` +7 lines, `species_ids` 1 line.
- `game/core/shipped_cache.gd` (perf lane): `data_key()` moved to where the perf lane defines its own; no change in
  what it returns. See "Caches" for the merge.
- `data/packs/registries.json`: 4 rule rows added (`ai.yard_animals`, `combat.voxel_gear_forms`, `creatures.species`,
  `creatures.outfit`), 1 dead row removed (`combat.voxel_gear_grids`).
- `docs/FORK_DRIFT.md` regenerated at the merge of `0df08346`.

Fourth session:

- `game/core/shipped_cache.gd`: `data_key()` and three lines in `file_name`.
- `game/world/grammar/voxel_craft_job.gd` (`_sources_hash`), `game/world/grammar/voxel_terrain_field.gd`
  (`_cache_path`): 5 lines each, function-scoped, no-op without a pack.
- `data/packs/registries.json`: 7 rule rows for c-theme's documents.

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
- No file under `game/actors/player/`, `game/people/creator/`, `game/mounts/`, `game/actors/critters/`, the HUD or
  the other named valley scripts was edited.

## Art direction (PC lead, 04:48 UTC)

No lint or schema added here assumes a voxel grid. The rule file's entries for `ai/voxel_props.json`,
`combat/voxel_gear_grids.json` and `combat/voxel_gear_volumes.json` name the id-keyed containers only
(`"required": []`): a model row may carry any model kind. Creature, weapon and figure rows have no shape rule at all.

Since then: `siblings_alike` compares kinds of JSON value only and reads no key by name, so it holds for any model
kind a row may come to describe.

Fifth session, with the creature kit, the bodies and the weapon forms in: `data/creatures/*.json` describes an animal
as bones, lofts, tubes and wraps, not as a grid. Its rule row asks for the document's `id` and says that `bones`,
`parts` and `legs` are lists merged by `name`; it names no part kind, no size and no grid. `voxel_gear_forms.json`
and `voxel_gear_volumes.json` rows name the `items` map only. `mod_lint` and the game accept a creature file whose
parts are of a kind the game does not ship yet, as long as each value has a kind of JSON value its siblings use
(tested: `creature.a_model_kind_the_game_does_not_ship_is_carried`).

## Frames owed

None. The lane adds no rendered output; with no pack active every document, every cache key and every shipped cache
byte is what it was.

## Left for B8, on purpose

- The Mod Manager screen: enable and order packs (it writes `enabled.json`), show `DataPacks.report_text()` and the
  conflict and error counts, say "restart to apply" (every loader caches what it read).
- `DataPacks.fingerprint()` in saves and in the co-op handshake, with a refusal or a warning on a mismatch. A pack's
  own materials are numbered by pack order, so a world saved with packs needs the same packs.
- Dependencies and load-order hints between packs (`requires`, `after`): format 1 has priority and id only.
- Ids that collide across files of one namespace (a pack row in `monsters/x.json` with the id of a row in
  `monsters/y.json`): the resolver merges per file and does not know which files share a namespace. `mod_lint` runs
  datalint over the merged tree, which reports the duplicates its rules know.
- Ranges, enums and balance (a 10,000 hp deer is legal): datalint on the merged tree, not the resolver.
- `l10n/` as a pack registry, then `config/` defaults ("On the resolver, and not").
- `siblings_alike` refuses a kind of value the game supports and ships no example of; the cure is an example row
  in core data.
- Hard links cannot be told from files. A pack is only ever parsed as JSON and merged into game data, so a hard
  link to another JSON file discloses nothing and runs nothing; stated, not defended.
- Hot reload of packs in a running game.

## Open items (not blocking the merge)

- The three-edit adapter in `theme_data.gd` when c-theme and c-packs are both merged ("Coordination").
- The one change inside the perf lane's `data_key()` when the perf lane and c-packs are both merged ("Caches").
- The dungeon's `user://` cache key (PC-owned; one line, only needed once the dungeon builder reads `data/`).
- `CreatureLibrary`'s baked models (`res://creatures/baked`) are used only while their `source` hash equals the
  species data, so a pack that changes a species gets a model built from its data; no edit was needed.

## Ready to merge

**READY** at the head named in the lane's last commit message (integration `6453f306` merged). Gates above.
Shared files edited this session: `game/world/settlement/settlement_planner.gd` (`biome_settlement`, 5 lines; cloud
F's file), `data/packs/registries.json` (10 rows), `docs/FORK_DRIFT.md` (regenerated). Frames owed: none.
