# Data packs: a guide for modders

A data pack changes the game's design data: creatures, materials, recipes, quests, dialogue, biomes, cultures,
interface skins. It is a folder of JSON files. It cannot contain or run code. The full rules, and the reasons
for them, are in `docs/prod/packs/DESIGN.md`; this page is what you need to make one.

## 1. Layout

```
my_pack/
  pack.json                     the manifest (required)
  data/                         mirrors the game's data/ folder
    ai/wildlife.json
    themes/fantasy/combat/wounds.json
  README.md, preview.png        allowed, never read
```

Put the folder in the game's `mods` folder (`user://mods/`, or the folder named by `REALM_MODS_DIR`) and list
its id in `mods/enabled.json`:

```json
{ "format": "realm-pack-enabled/1", "enabled": ["my_pack"] }
```

A pack that is not listed does nothing. `REALM_NO_MODS=1` turns every pack off. Packs are read when the game
starts; restart after changing them.

A worked example lives in `tools/mod_lint/examples/example_pack/`.

## 2. The manifest, `pack.json`

```json
{
  "format": "realm-pack/1",
  "id": "my_pack",
  "name": "My pack",
  "version": "1.0.0",
  "priority": 100,
  "themes": ["fantasy"],
  "remove_files": ["biomes/fen.json"]
}
```

| Key | Required | Meaning |
|---|---|---|
| `format` | yes | `"realm-pack/1"` |
| `id` | yes | 3 to 32 characters: lower-case letters, digits, `_`, starting with a letter. Must equal the folder name exactly. |
| `name` | yes | Shown to the player. 1 to 80 characters. |
| `version` | yes | `1.0.0` form. |
| `priority` | no | 0 to 1000, default 100. Higher loads later and wins. |
| `themes` | no | Theme ids the pack is for. Under any other theme it is skipped. |
| `remove_files` | no | Files under `data/` to delete, e.g. `"biomes/fen.json"`. |
| `description`, `authors`, `homepage`, `license` | no | Free text. |

## 3. Add, override, remove

A file in your pack at `data/<path>` is merged onto the game's file at the same path. You write only what you
change.

**Add a row.** Rows are found by their id (`id` in most files; `name`, `key`, `tag` or `poi` in a few). A row
with a new id is added at the end:

```json
{ "animals": [ { "id": "hare", "spook_dist": 9 } ] }
```

**Override part of a row.** Give the id and the fields you change. The rest of the row stays:

```json
{ "animals": [ { "id": "deer", "spook_dist": 16 } ] }
```

**Replace a row whole.** Add `"$pack": "replace"`:

```json
{ "group_types": [ { "id": "traveller", "$pack": "replace", "size": [1, 2], "pace": "walk" } ] }
```

**Remove a row.** Add `"$pack": "remove"`:

```json
{ "animals": [ { "id": "crow", "$pack": "remove" } ] }
```

Where the rows are an object keyed by id instead of a list, the key is the id:
`"classes": { "drove": { ... }, "lane": { "$pack": "remove" } }`.

**Change a setting.** Plain numbers and text are replaced: `{ "wary_at_flee_mult": 1.8 }`. A list whose rows
have no ids is replaced whole.

**Add a file.** A file the game does not have is added as it is (a new biome, culture or skin). One-file-per-id
folders (`biomes/`, `cultures/`, a theme's `cultures/`) need the file name to equal the id inside.

**Replace a file whole.** Put `"$pack": "replace"` at the top of the file. **Remove a file** with
`remove_files` in the manifest.

Removing a row removes only that row. If something else in the game still names it, `mod_lint` tells you;
fix those rows in the same pack.

### Rows you cannot remove

Materials, quest kinds, situation kinds, clock ladders, predicate fields and building types are stored by
position in saves or in the game's built-in tables. You can add to them and change them, but not remove or
reorder them. The report says so when you try.

### New data looks like the game's data

A row you add or change must look like the rows beside it: where they have a number you give a number, where
they have a list of text you give a list of text, at every depth. The same holds for a new file (compared with
the game's other files of that kind), for a file or a value you replace whole (compared with what it replaces),
and for a new theme's document (compared with the default theme's copy). A key the game's rows do not have is
yours to use. The report names the place:

```
pack:my_pack  ai/wildlife.json animals  hare: 'flee_m.sneak' is text; the rows already there have number
```

The rule knows nothing about what a key means, so it does not care what kind of model, sound or text a row
describes; it only stops a value of one kind from standing where the game reads another.

### A theme's documents

A theme's words live in `data/themes/<theme>/<area>/<file>.json`. A pack patches them like any other file, and
can ship documents for a theme of its own (`"themes": ["my_theme"]` in the manifest keeps the pack off under
other themes). The game looks for each document in the active theme first and takes the default theme's copy
when the active theme has none, file by file, so a theme can start with one file.

## 4. Load order

```
1  the game's own data
2  the active theme's overrides
3  packs, lowest priority first; equal priorities in id order
```

A later layer wins. The order never depends on the order of `enabled.json` or of the folders on disk. When
two packs change the same row, the later one wins field by field, and the report lists it under
"Conflicts between packs".

**When another pack removed the row you change.** The row is gone by the time your pack loads, so what you wrote
for it arrives as a new row: it goes to the end of the list, it must hold everything a new row must hold, and
the report lists it under "Conflicts between packs" (`pack:yours wins over pack:theirs (add)`). If you wrote only
the fields you wanted to change, you get a warning naming the fields every other row has and yours lacks, or a
refusal where the game requires them. Write the whole row if your pack must work beside one that removes it.
Removing and adding the same id inside one pack is allowed and moves the row to the end; use
`"$pack": "replace"` to keep its place.

**Ids are case-sensitive.** `Deer` beside the game's `deer` is a second row, never an override. It is almost
always a typing mistake, so the report warns about it.

**Animals.** `data/creatures/<id>.json` is one species per file; `bones`, `parts` and `legs` are lists merged by
`name`. A new file adds a species; a file with the id of one of the game's changes it.

## 5. What is refused

The whole pack is refused when:

- `pack.json` is missing or wrong, or the folder name is not the id;
- it holds a script, scene, resource, shader, archive or program (`.gd`, `.tscn`, `.tres`, `.res`,
  `.gdextension`, `.pck`, `.dll`, `.so`, `.exe`, `.py`, `.zip` and the like), anywhere;
- it holds a symbolic link, or a file name with characters other than letters, digits, `_`, `-`, `.`;
- it is too big: more than 512 data files, 16 MiB of data, or 4,096 files and folders in all;
- another enabled folder uses the same id (both are refused).

One file is rejected (the rest of the pack still loads) when:

- it is not valid UTF-8 JSON, is over 2 MiB, or nests deeper than 16 levels;
- its path is not lower case, or lies in a closed folder (`config/`, `input/`, `l10n/`, `packs/`);
- any text in it holds a resource path (`res://`, `user://`, `uid://`, `file://`), an `[img` or `[font`
  tag, a `..` path step, or an absolute path such as `/home/...` or `C:\...`. The one exception is a font
  the game ships, written exactly as `res://fonts/<name>.ttf`.

One row is rejected (the rest of the file still loads) when it loses its id, lacks a key its registry
requires, or tries to remove a row that cannot be removed.

## 6. Check your pack

```
python3 tools/mod_lint/mod_lint.py path/to/my_pack
python3 tools/mod_lint/mod_lint.py --mods-dir path/to/mods      every enabled pack, as the game loads them
```

It applies the same rules as the game, prints what your pack adds, overrides and removes and over whom,
lists conflicts with other packs, and runs the game's own data checks over the merged result. Exit code 0
means the game will load it. `--strict` also fails on warnings; `--emit-merged DIR` writes the merged data so
you can read exactly what the game will see.

## 7. Scaffold a starter pack (M13 SDK)

```
python3 -I -B tools/mod_lint/scaffold_pack.py --id my_pack --name "My Pack" --kind all --out path/to/mods --enable
```

`--kind` accepts `wildlife`, `biome`, `theme`, `rules`, or `all`. The generated pack carries a valid `pack.json`,
starter JSON overrides conforming to `data/packs/registries.json`, and passes `mod_lint.py --strict` out of the box.
