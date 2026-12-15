# Voxel gear grids

The 12 weapons, 3 shields and the arrow of `docs/VOXEL_GEAR_SPEC.md` §4.4 as hand-authored data. `game/rig/gear/voxel_gear.gd` builds its `VoxelVolume`s from the generated file.

| File | What it is |
|---|---|
| `data/combat/voxel_gear_grids.json` | Source. ASCII side views (weapons) and front views (shields), markers, sockets, the rules that make each one 3D, and the role-to-ramp map per material tier. Edit this one. |
| `data/combat/voxel_gear_volumes.json` | Generated, schema version 2 (below). Never edit by hand. |
| `docs/gear-grids/contact_sheet.png` | Isometric preview of every item at steel tier beside a 26-voxel figure for scale; `contact_sheet_masterwork_gilt.png` is the same at the gilt tier. |

```
pip install -r tools/gear_grids/requirements.txt
python3 tools/gear_grids/gear_grids.py check              # 0 errors expected; warnings are open design calls
python3 tools/gear_grids/gear_grids.py export             # after editing the grids
python3 tools/gear_grids/gear_grids.py export --check     # CI: fails if the volumes file is stale
python3 tools/gear_grids/gear_grids.py render OUT_DIR --tier steel --scale 9 [--sheet contact_sheet.png]
python3 -m pytest tools/gear_grids/tests -q
```

`render` writes one PNG per item, per bow frame (`recurve_bow_half.png`, `recurve_bow_full.png`) and per shield back (`heater_shield_back.png`), plus the contact sheet. Trims are drawn at half-voxel size.

## Exported schema (`voxel_gear_volumes.json`, version 2)

Top level: `schema`, `id`, `version` (2), `status`, `doc`, `voxel_m` (0.0625), `trim_voxel_m` (0.03125), `trim_offset_vox`, `tiers`, `surfaces`, `role_ramps`, `items`.

Per item:

| Field | Meaning |
|---|---|
| `kind` | `weapon`, `bow`, `arrow` or `shield` |
| `axes` | The item's axes in words. A shield's string names every z layer (straps, oak back, painted front, relief). |
| `size` | `[x, y, z]` in voxels: bounds the voxels and the trim cells. |
| `voxels` | `[x, y, z, material_index]`, 1/16 m. |
| `trim` | `[x, y, z, material_index]` in **half-voxel** units (1/32 m), same volume frame: cell (x, y, z) fills [x/2, (x+1)/2) voxels on each axis. Empty list when the item has none. Only the bowstring and the dagger's point have any. |
| `materials[i]` | `char`, `role`, `shade`, `glow`, `surface` (`METAL`, `WOOD`, `CLOTH`, `STONE`, `GLASS` or `MATTE`) and `colors`: `{tier: "#rrggbb"}` for iron, steel, bronze, silvered and masterwork_gilt. |
| `markers` | In grid units, as authored. Weapons, bow, arrow: `[y, z]`, y a column index (centre at y + 0.5), z a volume coordinate. Shields: `[x, y]` or `[x, y, depth]` (volume z = depth + 1). `pivot`, `GripL`, `Base`, `Tip`, `StringNock`, `ShieldCenter`, `StrapCenter`. |
| `socket` | `weapon_r`, `weapon_l` or `shield_l` |
| `frames` | The bow only: `half` and `full`, each `{size, markers, voxels, trim}` in the same frame and with the same `materials` as the rest pose. |
| `role_overrides` | Only when the item re-maps a role (the kite's tinctures and blackened rim). Already applied in `colors`. |

Surfaces by role: blade, dark, fitting = METAL; wood, yew, oak, leather = WOOD (the project maps leather to WOOD); cord, field, charge, trim = CLOTH; horn = STONE; crystal = GLASS; glow = MATTE.

Colours: each material's role and shade are resolved per tier through `role_ramps` and the item's `role_overrides`. Plain ids and `/variant` ids come from `data/crafting/palettes.json`; `people:<group>` from `game/people/villagers/villager_palette.gd`; `world:<group>` from `game/world/voxel_palette.gd` (both parsed with a regex). Ramps are lit to dark (`world:brass` is stored dark to light and is flipped; see `WORLD_DARK_TO_LIGHT`). A shade past the end of a ramp clamps to its last colour. A missing ramp, variant or group makes `export` fail with exit 1.

Trim centring: a trim cell sits with its low x and y corner on the centre line it follows (a half-voxel cell cannot be centred on a voxel grid). Add `trim_offset_vox` (`[-0.25, -0.25, 0]` voxels) to the trim mesh to centre it exactly. It is optional: a quarter voxel is 1.6 cm.

## Authoring (`voxel_gear_grids.json`)

- Weapons: `rows` is the side view, tip first. Grid column = y (column 0 is the striking edge), grid row = z. Each cell becomes `thickness` voxels along x, centred in `x_size`; a rule may give a thickness or explicit `x` positions for a z and y range.
- `layers`: `[{"x": [0, 2], "z_top": 20, "rows": [...]}]` lays a side view over the named x layers (`_` erases). Used for the lucerne's four prongs.
- `sections`: `[{"z": [9, 10], "rows": [...]}]` is a top view (rows = x from 0, columns = y) that replaces the whole cross-section at those z. Used for the mace head, collar and knob.
- `extra_voxels`: single `[x, y, z, char]` cells (knots, a curled quillon, the staff's short claws).
- `:` cells and `trim_material`: a `:` is one half-voxel trim cell at the bottom centre of that grid cell, in the colour of the legend character `trim_material` names (the dagger's point is `E`).
- Bow: `string` is `{"nocks": [[y, z], [y, z]], "nock_point": [y, z]}`; the exporter rasterises two straight segments at 1/32 m on the centre plane. `frames.half` and `frames.full` each give their own `rows`, `markers` and `string`.
- Shields: `rows` is the front of the board. `board_depth` 2 adds `layers.back` (oak) behind it; `layers.straps` is one layer behind the board; `layers.relief` is a list of grids, one per layer in front. Depth d: −1 straps, 0 back, 1 front, 2+ relief (the buckler's 1-deep board: −1 grip, 0 board, 1 boss, 2 dome). `layer_docs` words the item's `axes` string.

## What `check` enforces

From `data/crafting/parts.json` conventions and the spec:

- every grid (rows, layers, sections, frames, shield layers) has the right size and only legend characters; the voxel rows match `length_vox`;
- length = round(reach_m × 16 × 0.95), or × 0.8 for polearms, against the item's `weapons.json` row (`proposed_reach_m` for the lucerne, which has no row yet; the arrow has no row);
- volume ≤ 7 × 12 × 40 (x, y, z); head cross-section ≤ 7 × 5; one-handed blades ≤ 3 wide outside guard rows (an item may set `blade_cap` up to 4: the falchion does, its flared end is its silhouette); ≤ 3 glow voxels;
- every voxel is face-connected to the rest; in every frame the pivot and `GripL` sit on a solid voxel;
- trim cells are not inside a voxel; the bow's `StringNock` is its string's `nock_point`;
- shields: no gap in the depth layers, nothing floating in front of or behind the board, `ShieldCenter` present, `StrapCenter` present on forearm shields, the buckler's `pivot` on its grip bar;
- every role has a surface and resolves to a ramp for every tier, and each tier stays within 4 ramps plus 1 accent group (warning when one group over).

## Open calls the checker reports

- `lucerne_warhammer` has no `weapons.json` row yet (spec §8 proposes one): one warning.
