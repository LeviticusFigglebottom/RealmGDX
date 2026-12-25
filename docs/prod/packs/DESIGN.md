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
- **What the theme layer may replace.** Exactly what a pack may: rows of the open registries (add, override,
  remove, replace) and whole values, under the same validation. What it may not: anything under a closed folder
  (`config/`, `input/`, `l10n/`, `packs/`), the rule file, any `themes/...` document (a theme's words are its
  own files, not overrides of another theme's), a path that is not lower case, or the order of an append-only
  collection. It has no manifest, so it cannot remove a file and has no priority: it always sits directly above
  core and below every pack. Only `*.json` files are read from it. Its changes are reported under
  `theme:<id>`; a pack that changes what the theme changed wins and is *not* listed as a conflict between
  packs (the theme is part of the game the player chose, not a second mod).
- **With no theme overrides and no enabled pack the resolver adds nothing**: `DataPacks.load_json(rel)` is
  `DataRoot.load_core_json(rel)`, and `DataPacks.has_overlay(rel)` is false for every path, so a migrated
  loader runs the same code on the same bytes as before. Whether anything *could* be layered is answered from
  three folder checks (theme `overrides/`, the mods folder, `enabled.json`); when the answer is no, the rule
  file `data/packs/registries.json` is not even opened. `test_data_packs` runs the no-pack path against a data
  folder that has no rule file at all.
- **A partial theme boots.** `theme_rel(sub)` answers with the default theme's copy when the active theme does
  not ship that file. "Ships" is asked of every layer (a theme, or one document of it, that only a pack
  provides is found), and the fallback is per file, also inside a folder the theme does ship. A theme document
  is never merged onto the default theme's: mixing two themes' words row by row is what themes exist to avoid.
  Under the default theme the answer is the literal path, with no file check. `theme_json(sub)` is
  `load_json(theme_rel(sub))`: the one read behind the caller side's `ThemeData.load_json`.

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

12. **Remove, then add.** A removed row is gone; nothing remembers its content. A later layer that names the
   same id therefore *adds a row*: it is validated as a new row (id pattern, required keys, siblings alike), it is
   appended at the end like any new row, and its event is `add` with `previous` set to the layer that removed
   it. When that layer is another pack the event is a conflict between packs ("pack:b wins over pack:a (add)").
   An override written against the game's row and loaded after a pack that removed the row is the hard case:
   it holds only the changed fields. Where the collection has required keys it is refused, and the reason says
   who removed the row; where it has none it is added and a warning names up to three keys that every other
   row has and it lacks. The resolver does not resurrect the core row to merge onto: which pack's intent would
   win must not depend on a hidden copy, and the loser is told in plain words. A second remove of a row
   already removed is a no-op that names the first remover. Remove and add of one id inside one pack is that
   pack's own business (`remove` over the lower layer, then `add` over itself): legal, no conflict, and the row
   moves to the end; `"$pack": "replace"` keeps the place. In an append-only collection the remove is refused,
   so the row that follows is an ordinary override. The same holds for files: `remove_files` over a pack's
   file, then a third pack shipping that file again, is `add file` with `previous` = the remover.
13. **Ids that differ only by letter case.** Row ids are compared exactly, on every platform. A new row whose id
   equals an existing row's except for letter case (`Deer` beside `deer`) is added as its own row and reported
   with a warning: legal, never an override, almost always a mistake. (File paths are stricter: lower case
   only.)
14. **Siblings alike.** What a loader was written against is the data the game ships, so every value a pack
   brings is held to the shape of its siblings, at every depth (`DataPackMerge.siblings_alike`):
   a row added, overridden or replaced, to the rows its collection had when that pack's turn came; a brand-new
   file of a one-file-per-id registry, to all the core files of that registry between them; a new theme's
   document, to the default theme's copy; a file, a value or an id-less list replaced whole, to what it
   replaces. "Shape" is the kind of value (object, list, text, number, true/false, null) under each key and in
   each list, taken as the union over the siblings; a key no sibling has is free, except beside entries that
   are all objects (or all lists), where a new entry must be one too and is checked like them (a map of rows
   inside a row). Siblings that only hold null accept any plain value. The rule reads no key by name and knows
   nothing of what a row describes: it is not a schema, and it does not assume a voxel grid or any other model
   kind. Limits, stated: a kind the game supports but ships no example of is refused (add the key to a core row
   first); ranges, enums and references are not checked here (datalint does that on the merged tree).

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
| No scripts, scenes or resources | A pack that contains a file with a code or resource extension (`.gd`, `.gde`, `.tres`, `.tscn`, `.escn`, `.res`, `.gdextension`, `.dll`, `.so`, `.pck`, ... 83 in all, in any letter case; full list in the spec, and both test suites walk all of it) anywhere in its folder is refused whole. Other non-JSON files are ignored and listed. Hidden files and folders (`.git`, `.gitignore`) are listed and never entered. |
| No path traversal | The resolver never builds a path from pack *content*, except `remove_files`, whose entries must be plain relative `area/file.json` paths (no `..`, no leading `/`, no `\`, no `:`). File and folder names must match `[A-Za-z0-9_][A-Za-z0-9_.-]*` and may not end in a dot. |
| One spelling per data path | Paths under a pack's `data/` are lower case only and may not use a Windows device name (`con`, `nul`, `aux`, `prn`, `com1`..`lpt9`). Core data is all lower case, so a pack cannot ship `AI/Wildlife.json` that overlays `ai/wildlife.json` on Windows and adds a new file on Linux. Such a file is rejected alone. |
| Exact pack folders | An id in `enabled.json` loads only a folder spelled exactly like it (checked against the directory listing, not by opening it), so a case-insensitive disk loads what a case-sensitive one does. |
| No links | Any symbolic link inside a pack refuses the pack (the Python tool also checks the real path stays inside the pack). |
| No resource paths smuggled in data | A string or key rejects its file when it holds `res://`, `user://`, `uid://` or `file://` **anywhere** (any case), a rich-text resource tag (`[img`, `[font`), a `..` path segment, or looks like an absolute path (`/x`, `\\x`, `C:\x`). The only exception is a whole string that matches an allowed pattern (today: fonts the game ships, `res://fonts/<name>.ttf|otf`). Some loaders join data strings into paths and some text reaches rich-text labels, so a pack must not be able to point either at a file, its own or anyone's. |
| Bounded input | 2 MiB per file, 1,024 data files and 16 MiB per pack (512 until the merged tree of 22 Dec 2026 shipped 562 open data files: a pack replacing every one of them must fit), 4,096 files and folders of any kind per pack, 32 packs, 256 ids in `enabled.json`, nesting depth 16, 200,000 values per file, 64 KiB per string, 128 characters per key, 5,000 report events. Sizes are checked before a file is read; the walk stops at the entry cap instead of listing every stray file. Numbers must be finite (`1e999` is rejected). |
| Order never depends on listing | Packs sort by (priority, id); files and folders are sorted by name before use; two folders with one id refuse both. The fingerprint, the merged documents and the report text are equal for any order the folders are handed over in (tested both ways). |
| Safe from several threads | Loaders run on worker threads. The layer set is built under a lock and published whole; merges of layered files take the same lock. The no-pack path takes no lock. |
| Malformed input cannot crash | Unreadable, non-UTF-8, BOM-prefixed or unparsable JSON rejects that file with a reason. A key that appears twice in one object rejects the file in the game and in `mod_lint` alike (read off the text before parsing: the engine's parser would keep the last one silently), and so do `NaN` and `Infinity`. |
| No type confusion | A value keeps the kind the loaders were written for: a merge never changes the kind under an existing key; whatever is new or replaced is held to its siblings at every depth (§3.14); a pack cannot remove a file the game ships, a top-level key, or a row of an append-only collection. |
| Report text cannot be forged | Every field of a report event that came from a pack (ids, keys, reasons quoting pack text) is one line, at most 300 characters, with control characters, line and paragraph separators and direction marks written as `\uXXXX`. Manifest text shown to the player obeys the string rules and holds no control characters. |
| Closed registries | `config/`, `input/`, `l10n/`, `packs/` and a theme's `overrides/` never take overlays. |

## 7. Runtime API (`game/core/data_packs.gd`)

```
DataPacks.load_json(rel) -> Variant        merged document, or null
DataPacks.has_overlay(rel) -> bool         does any layer above core touch this path?
DataPacks.list_json(dir_rel) -> Array      sorted JSON file names in a folder, after every layer
DataPacks.theme_rel(sub) -> String         "themes/<active>/<sub>", or the default theme's when the active one lacks it
DataPacks.theme_json(sub) -> Variant       load_json(theme_rel(sub))
DataPacks.content_key() -> String          "" as shipped; else a hash of theme + layers. World caches do not call it
                                           directly: they call ShippedCache.data_key(), the one cache hook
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
That one edit moves every direct `DataRoot.load_json` call site (104 in 50 scripts, PC-owned ones included,
without touching them). A loader that is handed its own data folder (tests, tools) is never layered:
`overlaid_rel` answers only for paths under the active data root.

A loader migrates by reading through `DataPacks` when `has_overlay(rel)` is true and keeping its old read
otherwise. The pack set is read once, on first use; loaders cache their documents, so changing packs needs a
restart (the Mod Manager screen of B8 will say so). `fingerprint()` is `""` with nothing layered, otherwise a
SHA-256 over the ordered layers and their bytes: a save or a network peer can record which data it ran on.

### Caches built from data

A cache on disk whose content depends on design data must not outlive a change of that data. There is one hook,
`ShippedCache.data_key()` (`game/core/shipped_cache.gd`, the perf lane's file): the shipped caches fold it into
every file name, and the two `user://` caches (`craft_*.bin` of `VoxelCraftJob`, `voxel_field_*.bin` of
`VoxelTerrainField`) add it to keys that already hash scripts and core data files. Its pack part is
`DataPacks.content_key()`. It is `""` for the
game as shipped (default theme, nothing layered), so those keys, and every cache file already on a player's
disk, are what they were; with a pack or another theme it is a SHA-256 over the theme id, the theme's own
documents and `fingerprint()`. A cache written without a pack is therefore never read with one, nor the
reverse, nor across two pack sets that differ by one byte. In-memory loader caches are a different matter: they
live for the process, and a pack set changes only at start.

## 8. Decisions

- Overlay files mirror the core file's shape instead of being lists of patch operations: a pack author
  copies the row they want to change.
- One directive key (`$pack`), because core data already uses `$`-prefixed keys.
- Rows are overridden by deep merge by default; `replace` is the explicit form.
- A pack with a script or resource file is refused whole, not loaded "without that file".
- Rejection is per row where possible, so one bad row does not disable a pack.
- Packs are opt-in through `enabled.json`; a folder dropped into `mods/` does nothing by itself.
- No dependencies between packs in format 1; order is priority, then id.
- (`config/presets/` takes new files of a pack; why the rest stays closed: docs/MODDING.md 8.10.)
- `config/`, `input/`, `l10n/` are closed in format 1 (C++ knob ids, key bindings, string tables).
- The theme layer is `themes/<theme>/overrides/`; theme noun files stay separate documents.
- Python (`tools/mod_lint/packlib`) and GDScript (`game/core/packs`) implement the same rules; a shared
  expected-result fixture keeps them equal.
- Second review (takeover session): the string rule looks anywhere in a string, not at its start; data paths
  are lower case; a stray-file flood refuses the pack; duplicate ids refuse both folders; position-bearing
  registries are append-only; pack-against-pack changes get their own report section; the no-pack path does
  not read the rule file; first use is safe from several threads.
- Fourth review: `siblings_alike` replaces the top-level kind checks of the third review (same wording for
  the cases those caught) and goes to every depth, on overrides as well as new rows, against all sibling files
  instead of the first; theme documents are asked of every layer; disk caches carry `content_key()`; the
  no-pack proof compares with an independent read of the bytes and the merge is shown to be the identity on an
  empty overlay of every file.
- Unknown file types stay "ignored and listed" instead of refusing the pack (a pack may carry a README, a
  licence, preview art). They are never opened, and the extension deny-list covers every script, scene,
  resource, shader, archive and executable type as defence in depth.
- Fifth review: a row or file put back after another layer removed it is a new row / file, reported with the
  remover as `previous` and listed as a conflict when both are packs (it used to be a plain `add` with no hint);
  a part of a removed row is refused or warned about, never merged onto a hidden copy; ids that differ only by
  letter case are warned about; `ShippedCache.data_key()` is the single cache hook, shared with the perf lane;
  the creature kit, the gear volumes and the valley's biome palettes read through the resolver. What a theme
  layer may do is written down (§1) and tested: everything a pack may do to rows of open registries, nothing to
  closed folders, to the rule file, to any theme's documents, to append-only order; it has no manifest, so it
  removes no file and has no priority.
- Third review: the game refuses duplicate keys itself (it used to be the lint only); a pack cannot remove a
  file the game ships, drop or retype a top-level key, or forge report lines (control and direction characters
  are escaped, fields capped at 300 characters); manifest text obeys the string rules.
- Not solved here, owed by B8: saves and network peers should record `DataPacks.fingerprint()` and refuse (or
  warn on) a mismatch. Material numbers are stable for built-in materials under any pack set, but a pack's own
  materials are numbered by pack order, so a world saved with packs needs the same packs.
