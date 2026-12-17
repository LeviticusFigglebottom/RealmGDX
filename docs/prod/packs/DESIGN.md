# Layered data packs: design

Lane c-packs. One resolver answers "what is the document at `data/<rel>`?" for the game and for the tools.
It is the base for the modding SDK (B8) and the second theme (B5). Background: `REGISTRY_MAP.md`.

## 1. Layer order

```
0  core            data/<rel>
1  theme           data/themes/<active>/overrides/<rel>      (only if the theme has that folder)
2+ packs           <mods>/<pack id>/data/<rel>               sorted by (priority, id), lowest first
```

A later layer wins. The order never depends on directory listing order: packs are sorted by the manifest's
`priority` (0 to 1000, default 100) and then by id, and file lists are sorted by name.

- **Packs are opt-in.** `<mods>` is `user://mods` (or `REALM_MODS_DIR`). Only ids listed in
  `<mods>/enabled.json` (`{"format": "realm-pack-enabled/1", "enabled": ["some_pack"]}`) load; the order of
  that list means nothing. No file, no packs. `REALM_NO_MODS=1` turns every pack off.
- **Themes have two parts.** A theme's own documents (`themes/<theme>/<area>/<file>`, nouns and text keyed
  by core ids) are ordinary addresses: a loader asks for them by path (`DataPacks.theme_rel("monsters/species.json")`).
  The theme *layer* is the optional `themes/<theme>/overrides/` tree, which patches core files the same way a
  pack does. Fantasy has no `overrides/` folder, so today the layer is empty. A pack patches theme documents
  at `data/themes/<theme>/...` like any other file.
- **With no theme overrides and no enabled pack the resolver adds nothing**: `DataPacks.load_json(rel)` is
  `DataRoot.load_core_json(rel)`, and `DataPacks.has_overlay(rel)` is false for every path, so a migrated
  loader runs the same code on the same bytes as before. Whether anything *could* be layered is answered from
  three folder checks (theme `overrides/`, the mods folder, `enabled.json`); when the answer is no, the rule
  file `data/packs/registries.json` is not even opened. `test_data_packs` runs the no-pack path against a data
  folder that has no rule file at all.
- **A partial theme boots.** `theme_rel(sub)` answers with the default theme's copy when the active theme does
  not ship that file.

## 2. A pack

```
<pack id>/
  pack.json            manifest (required)
  data/                mirrors the game's data/ folder; only *.json files are read
  README.md, *.png     allowed, never read
```

`pack.json`:

| Key | Required | Meaning |
|---|---|---|
| `format` | yes | `"realm-pack/1"` |
| `id` | yes | lower-case letters, digits, `_`; 3 to 32 characters; must equal the folder name |
| `name` | yes | shown to the player, 1 to 80 characters |
| `version` | yes | `1.0.0` form |
| `priority` | no | whole number 0 to 1000, default 100; higher loads later and wins |
| `themes` | no | theme ids the pack is for; it is skipped (with a note) under any other theme |
| `remove_files` | no | paths under `data/` to delete from the lower layers, e.g. `"biomes/fen.json"` |
| `description`, `authors`, `homepage`, `license` | no | free text |

Unknown keys are ignored with a warning.

## 3. Merge semantics

A pack file at `data/<rel>` is merged onto the lower layers' document at the same `<rel>`:

1. **No lower file:** the pack's file is the document (add). Use this to add a biome, a culture, a skin.
2. **Objects** merge key by key, recursively. A key the base lacks is added at the end.
3. **Lists of rows with an id** merge by id: a row whose id exists is overridden *in place* (its position is
   kept), a new id is appended in the pack's order. The id field is `id` unless
   `data/packs/registries.json` names another (`name`, `key`, `tag`, `poi`, ...). A list is treated as id-keyed
   without a spec entry when every base row is an object with a unique string `id`.
4. **Maps of rows** (objects whose keys are the ids, declared in the spec) merge the same way, key = id.
5. **Overriding a row** deep-merges the pack's row into the base row, so a pack states only what it changes.
6. **Everything else** (numbers, strings, lists without ids) is replaced by the pack's value.
7. **Directives** use the one reserved key `"$pack"` inside an object:
   - `{"id": "crow", "$pack": "remove"}` (list row) or `"crow": {"$pack": "remove"}` (map row or any key):
     delete it.
   - `{"id": "traveller", "$pack": "replace", ...}`: use this object as the whole row instead of deep-merging.
   - `"$pack": "replace"` at the top of a file: replace the whole file.
   Core data uses other `$name` keys (quest role slots); only the exact key `$pack` is a directive.
8. **Whole files** are removed with the manifest's `remove_files`.
9. **Append-only collections.** Some rows are referred to by *position*: material numbers are stored in voxels,
   and quest kinds, situation kinds, clock ladders, predicate fields and building types mirror compiled C++
   tables. Their collections carry `"append_only": true` in the rule file. A pack may add rows at the end and
   change rows in place; a row `remove`, a container `remove`/`replace`, a whole-file `replace` that drops or
   reorders rows, and `remove_files` on such a file are all rejected, by one check after the merge: the
   collection must still start with the rows it had, in the order it had them. `MatterRegistry` holds the same
   line across its three source files: with a pack active, built-in materials keep the numbers they have
   without it and the pack's materials take the next free ones.
10. **Remove is not a cascade.** Removing a row deletes that row and nothing else. Rows in other registries
   that name it are left as written. `mod_lint` runs datalint's reference rules (R101 to R112) over the merged
   tree and fails the pack for each reference the removal leaves dangling; in the game, the loaders that
   validate on load (`CraftingData`, `MonsterData`, `QuestData`, `CombatSysData`, `CcData`, `SgData`) report it
   the way they report a bad core file. Run `mod_lint` before shipping a pack that removes anything.
11. **Two packs, one id.** Packs apply in (priority, id) order, so the later pack's row is merged onto the
   earlier pack's row exactly as it would be onto a core row, and the later value wins key by key. This is
   legal, deterministic, and listed under "Conflicts between packs" in the report. Two *folders* that claim the
   same pack id are a different thing: both are refused, because choosing one would depend on listing order.

Validation happens per row, after the merge, with the rules in `data/packs/registries.json`:
a row must be an object, keep its id, and have its collection's `required` keys; a new id must match the id
pattern; a whole file must have its registry's document keys and, for one-file-per-id registries, an id equal
to the file name. **A row that fails is rejected alone**: the base row stays as it was, the reason goes in the
report, and the rest of the pack still loads. A file whose merged result breaks a document rule is rejected
whole. A pack whose manifest or folder breaks a safety rule is refused whole.

## 4. The conflict report

`DataPacks.report()` / `report_text()` in the game, `tools/mod_lint` on the command line. One event per
decision, in layer order: `add`, `override`, `remove`, `set`, `replace list`, `add file`, `replace file`,
`remove file` (each with the layer that did it and the layer it won over), `reject` (with the reason),
`noop` (a remove that found nothing), `warn`, and `ignore` (a file that is not data). A change whose
previous owner is another pack is repeated under **Conflicts between packs**, with the winner named; the
report's `conflicts` field counts them. Example:

```
ai/wildlife.json
  override     animals  deer        pack:example_pack over core
  add          animals  hare        pack:example_pack
  remove       animals  crow        pack:example_pack over core
Conflicts between packs (1):
  ai/wildlife.json  animals  deer: pack:second_pack wins over pack:example_pack (override)
Rejected (1):
  pack:broken_rows  ai/wildlife.json animals  wolf: row changes its own 'id'
```

## 5. Shared rule source

`data/packs/registries.json` holds, for every registry: which files it covers, its collections (path, list or
map, id field) and the required keys of rows and documents; plus the limits, the manifest keys, the forbidden
file types and the closed folders. Three readers, one file:

- the game (`game/core/packs/`), at run time;
- `tools/mod_lint`, which also runs the whole existing datalint rule set over the merged tree and reports only
  what the packs introduce;
- `tools/datalint` rules S003/S004, whose required-key lists now come from this file instead of Python
  constants (same keys, moved).

It lives under `data/` because an exported build reads `data/` beside the executable.

## 6. Security rules

Packs are untrusted input and are **data only**.

| Rule | How |
|---|---|
| Nothing in a pack is executed | Only `pack.json` and `data/**/*.json` are opened, with `FileAccess` and `JSON`. The resolver never calls `load`, `ResourceLoader`, `str_to_var`, `bytes_to_var` or `Expression`. A lint test greps the resolver sources for these. |
| No scripts, scenes or resources | A pack that contains a file with a code or resource extension (`.gd`, `.tres`, `.tscn`, `.res`, `.gdextension`, `.dll`, `.so`, `.pck`, ... full list in the spec) anywhere in its folder is refused whole. Other non-JSON files are ignored and listed. Hidden files and folders (`.git`, `.gitignore`) are listed and never entered. |
| No path traversal | The resolver never builds a path from pack *content*, except `remove_files`, whose entries must be plain relative `area/file.json` paths (no `..`, no leading `/`, no `\`, no `:`). File and folder names must match `[A-Za-z0-9_][A-Za-z0-9_.-]*` and may not end in a dot. |
| One spelling per data path | Paths under a pack's `data/` are lower case only and may not use a Windows device name (`con`, `nul`, `aux`, `prn`, `com1`..`lpt9`). Core data is all lower case, so a pack cannot ship `AI/Wildlife.json` that overlays `ai/wildlife.json` on Windows and adds a new file on Linux. Such a file is rejected alone. |
| Exact pack folders | An id in `enabled.json` loads only a folder spelled exactly like it (checked against the directory listing, not by opening it), so a case-insensitive disk loads what a case-sensitive one does. |
| No links | Any symbolic link inside a pack refuses the pack (the Python tool also checks the real path stays inside the pack). |
| No resource paths smuggled in data | A string or key rejects its file when it holds `res://`, `user://`, `uid://` or `file://` **anywhere** (any case), a rich-text resource tag (`[img`, `[font`), a `..` path segment, or looks like an absolute path (`/x`, `\\x`, `C:\x`). The only exception is a whole string that matches an allowed pattern (today: fonts the game ships, `res://fonts/<name>.ttf|otf`). Some loaders join data strings into paths and some text reaches rich-text labels, so a pack must not be able to point either at a file, its own or anyone's. |
| Bounded input | 2 MiB per file, 512 data files and 16 MiB per pack, 4,096 files and folders of any kind per pack, 32 packs, 256 ids in `enabled.json`, nesting depth 16, 200,000 values per file, 64 KiB per string, 128 characters per key, 5,000 report events. Sizes are checked before a file is read; the walk stops at the entry cap instead of listing every stray file. Numbers must be finite (`1e999` is rejected). |
| Order never depends on listing | Packs sort by (priority, id); files and folders are sorted by name before use; two folders with one id refuse both. The fingerprint, the merged documents and the report text are equal for any order the folders are handed over in (tested both ways). |
| Safe from several threads | Loaders run on worker threads. The layer set is built under a lock and published whole; merges of layered files take the same lock. The no-pack path takes no lock. |
| Malformed input cannot crash | Unreadable, non-UTF-8, BOM-prefixed or unparsable JSON rejects that file with a reason. Duplicate keys and `NaN`/`Infinity` are rejected by `mod_lint` (the engine's parser keeps the last key). |
| Closed registries | `config/`, `input/`, `l10n/`, `packs/` and a theme's `overrides/` never take overlays. |

## 7. Runtime API (`game/core/data_packs.gd`)

```
DataPacks.load_json(rel) -> Variant        merged document, or null
DataPacks.has_overlay(rel) -> bool         does any layer above core touch this path?
DataPacks.list_json(dir_rel) -> Array      sorted JSON file names in a folder, after every layer
DataPacks.theme_rel(sub) -> String         "themes/<active>/<sub>"
DataPacks.active_theme() / set_active_theme(id)
DataPacks.configure({theme, mods_dir, pack_dirs, enabled}) / reset()
DataPacks.layers() / report() / report_text() / fingerprint() / conflicts(events)

for loaders that open or list files themselves (each is the plain engine call when nothing is layered there):
DataPacks.overlaid_rel(abs_path) -> String   "" = read as before; else the path to give load_json
DataPacks.file_exists(abs_path) -> bool      FileAccess.file_exists after every layer
DataPacks.files_at(abs_dir) -> PackedStringArray   DirAccess.get_files_at after every layer
DataPacks.lists_differ(abs_dir) -> bool
```

`DataRoot.load_json(rel)` is layered too: it asks `DataPacks.is_active()` and, only when a layer touches the
file, returns the merged document; otherwise it is `DataRoot.load_core_json(rel)`, the old body unchanged.
That one edit moves every direct `DataRoot.load_json` call site (104 in 51 scripts, PC-owned ones included,
without touching them). A loader that is handed its own data folder (tests, tools) is never layered:
`overlaid_rel` answers only for paths under the active data root.

A loader migrates by reading through `DataPacks` when `has_overlay(rel)` is true and keeping its old read
otherwise. The pack set is read once, on first use; loaders cache their documents, so changing packs needs a
restart (the Mod Manager screen of B8 will say so). `fingerprint()` is `""` with nothing layered, otherwise a
SHA-256 over the ordered layers and their bytes: a save or a network peer can record which data it ran on.

## 8. Decisions

- Overlay files mirror the core file's shape instead of being lists of patch operations: a pack author
  copies the row they want to change.
- One directive key (`$pack`), because core data already uses `$`-prefixed keys.
- Rows are overridden by deep merge by default; `replace` is the explicit form.
- A pack with a script or resource file is refused whole, not loaded "without that file".
- Rejection is per row where possible, so one bad row does not disable a pack.
- Packs are opt-in through `enabled.json`; a folder dropped into `mods/` does nothing by itself.
- No dependencies between packs in format 1; order is priority, then id.
- `config/`, `input/`, `l10n/` are closed in format 1 (C++ knob ids, key bindings, string tables).
- The theme layer is `themes/<theme>/overrides/`; theme noun files stay separate documents.
- Python (`tools/mod_lint/packlib`) and GDScript (`game/core/packs`) implement the same rules; a shared
  expected-result fixture keeps them equal.
- Second review (takeover session): the string rule looks anywhere in a string, not at its start; data paths
  are lower case; a stray-file flood refuses the pack; duplicate ids refuse both folders; position-bearing
  registries are append-only; pack-against-pack changes get their own report section; the no-pack path does
  not read the rule file; first use is safe from several threads.
- Unknown file types stay "ignored and listed" instead of refusing the pack (a pack may carry a README, a
  licence, preview art). They are never opened, and the extension deny-list covers every script, scene,
  resource, shader, archive and executable type as defence in depth.
- Known difference between the two implementations: `mod_lint` rejects a JSON object that repeats a key; the
  engine's parser keeps the last one. The lint is the stricter of the two.
- Not solved here, owed by B8: saves and network peers should record `DataPacks.fingerprint()` and refuse (or
  warn on) a mismatch. Material numbers are stable for built-in materials under any pack set, but a pack's own
  materials are numbered by pack order, so a world saved with packs needs the same packs.
