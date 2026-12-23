# STATUS WG (worldgen and towns lane, PC)

## 2026-12-23 05:20 UTC. For Z: walls that break off, on every merged line; please take the cure now
- **The fault:** `game/world/structures/m4_structure_builder.gd`, `_M4CottageShell`: a window box asks for the second
  shade of soil (`pal.groups[_m.soil][1]`). Where a country's subsoil has one shade, the function stops with a
  script error and the rest of that wall is not built (measured on the reference cottage: 84135 voxels of 94543).
- **Since** `4368a4cced626dadb14319f7add4d231b4b50493` (13 December). It is in all of these, looked at just now: `claude/one` 533491564,
  `claude/cloud-z-one` fdb1e920a, `claude/trial-s4b` 2d92b4e3f, `claude/overhaul-integration` ff0909c11, `main` 6fac1e093.
- **The cure:** `e7e0dded00bf4cd3d42e728c46d493fec9243160` (perf's, on `claude/prod-perf-apothecary`): one file, three lines,
  it stands alone. Near carries the same text from its next commit on, so the two meet without a conflict.
- **The guard:** V7 in `test_town_variants`, on `claude/prod-worldgen-near`; red on the old line.
- Houses in the disk cache are keyed by the builders' sources, so broken ones are not read again. Not checked: whether
  the shipped cache (`shipped_cache_check.sh`) must be baked anew after the change; please look when you take it.

## State
- `claude/prod-worldgen2` 05c7bd30e (the ways rule): set 2 of the ways green, the other sets and suites still with GT3. Not offered yet.
- `claude/prod-worldgen-near` 9d71e2a88 (memory of the country): not offered yet; request `1223_035112`.
