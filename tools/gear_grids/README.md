# Voxel gear grids

The 12 weapons and 3 shields of `docs/VOXEL_GEAR_SPEC.md` §4.4 as data, so the Gear track of the visual overhaul loads them instead of re-typing the ASCII grids.

| File | What it is |
|---|---|
| `data/combat/voxel_gear_grids.json` | Source. The spec's grids (elided rows written out), markers, sockets, thickness and depth rules that turn each side or front view into a 3D volume, and the role-to-ramp map per material tier. Edit this one. |
| `data/combat/voxel_gear_volumes.json` | Generated. Every voxel as `[x, y, z, material_index]`, plus size, markers, socket and the 1/32 m trim cells. A GDScript loader only has to loop over `voxels` and call `VoxelVolume.set_voxel` (GDExtension class; see `game/rig/rig_parts.gd:94`). |
| `docs/gear-grids/contact_sheet.png` | Isometric preview of all 15 at steel tier beside a 26-voxel figure for scale. |

No game code reads either JSON file yet.

```
pip install -r tools/gear_grids/requirements.txt
python3 tools/gear_grids/gear_grids.py check              # 0 errors expected; warnings are open design calls
python3 tools/gear_grids/gear_grids.py export             # after editing the grids
python3 tools/gear_grids/gear_grids.py export --check     # CI: fails if the volumes file is stale
python3 tools/gear_grids/gear_grids.py render OUT_DIR --tier steel --scale 9
python3 -m pytest tools/gear_grids/tests -q
```

## What `check` enforces

From `data/crafting/parts.json` conventions and the spec:

- every grid character is in the legend, rows are one width, the voxel rows match `length_vox`;
- length = round(reach_m × 16 × 0.95), or × 0.8 for polearms, against the item's `weapons.json` row (`proposed_reach_m` for the lucerne, which has no row yet);
- volume ≤ 7 × 12 × 40 (x, y, z); head cross-section ≤ 7 × 5; one-handed blades ≤ 3 wide outside guard rows; ≤ 3 glow voxels;
- the pivot and `GripL` sit on a solid grip voxel;
- every role resolves to a ramp for every tier, and each tier stays within 4 ramps plus 1 accent group (warning when one group over).

## Expansion rules

- Weapons: grid column = y (column 0 is the striking edge), grid row = z (tip at the top of the list). Each cell becomes `thickness` voxels along x, centred in `x_size`. A rule may give explicit `x` positions, or `mode: radial` for a row that is round in cross-section (mace head, rondel discs, collars): the side view is turned about the axis column.
- Shields: grid column = x, grid row = y. `depth` voxels stand forward from the board (rim, boss, curve); `back_voxels` are grips one layer behind.
- `:` cells are 1/32 m trim (bowstring, dagger point). They are listed separately, never in the 1/16 m volume.

Values the spec does not give are marked "inferred" in each item's `notes` and rule `doc`; the Gear track may change them.

## Open calls the checker reports (as of the first version)

- `spell_staff` uses five ramps plus glow (steel cage, crystal, ash, linen cord, brass ring) at every tier: one group over the budget. Drop the brass ring or the cord, or count the ring as the accent.
- `lucerne_warhammer` has no `weapons.json` row yet (spec §8 proposes one).
- The heater's oak back can't show with a 1-deep board, because one voxel takes one colour. Make it 2 deep with an oak back layer if wanted.
