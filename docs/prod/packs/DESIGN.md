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
  `DataRoot.load_json(rel)`, and `DataPacks.has_overlay(rel)` is false for every path, so a migrated loader
  runs the same code on the same bytes as before.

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
`noop` (a remove that found nothing), `warn`, and `ignore` (a file that is not data). Example:

```
ai/wildlife.json
  override     animals  deer        pack:example_pack over core
  add          animals  hare        pack:example_pack
  remove       animals  crow        pack:example_pack over core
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
| No scripts, scenes or resources | A pack that contains a file with a code or resource extension (`.gd`, `.tres`, `.tscn`, `.res`, `.gdextension`, `.dll`, `.so`, `.pck`, ... full list in the spec) anywhere in its folder is refused whole. Other non-JSON files are ignored and listed. |
| No path traversal | The resolver never builds a path from pack *content*, except `remove_files`, whose entries must be plain relative `area/file.json` paths (no `..`, no leading `/`, no `\`, no `:`). File and folder names must match `[A-Za-z0-9_][A-Za-z0-9_.-]*`. |
| No links | Any symbolic link inside a pack refuses the pack (the Python tool also checks the real path stays inside the pack). |
| No resource paths smuggled in data | A string that starts with `res://`, `user://`, `uid://` or `file://` rejects its file, except the patterns the spec allows (today only fonts the game ships: `res://fonts/<name>.ttf|otf`). Some loaders pass such strings to the engine, so a pack must not be able to point one at its own folder. |
| Bounded input | 2 MiB per file, 512 files and 16 MiB per pack, 32 packs, nesting depth 16, 200,000 values per file, 64 KiB per string, 128 characters per key, 5,000 report events. Sizes are checked before a file is read. |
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
DataPacks.layers() / report() / report_text() / fingerprint()
```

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
