# Example pack

A data pack is this folder: `pack.json` plus a `data/` tree that mirrors the game's `data/`.
Copy the folder to `user://mods/example_pack/`, list `example_pack` in `user://mods/enabled.json`, and the
game layers it over the core data. Check it first:

```
python3 tools/mod_lint/mod_lint.py tools/mod_lint/examples/example_pack
```

What it does (see `docs/prod/packs/DESIGN.md` for the rules):

| File | Case |
|---|---|
| `data/ai/wildlife.json` | changes a number, overrides one field of `deer`, adds `hare`, removes `crow` |
| `data/ai/road_traffic.json` | overrides one field of the `lane` class (a map row), adds the `drove` class, replaces the `traveller` group whole |
| `data/ai/example_pack_notes.json` | a file the core does not have |
| `data/themes/fantasy/combat/wounds.json` | renames one theme noun |

This README is not data: the game and the linter never read it.
