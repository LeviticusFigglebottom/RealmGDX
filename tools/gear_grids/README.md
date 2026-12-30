# Voxel gear forge

The 12 weapons, 3 shields, the arrow and the quiver of `docs/VOXEL_GEAR_SPEC.md` section 4, and (2026-12-21) the 30 weapons, 4 shields and the crossbow bolt that give every row of `weapons.json` and `shields.json` its own model, as parametric forms. The forge builds each part in the way that suits it, voxels where carving gives character and crisp low-poly facets where a stepped edge would look false, and writes the file `game/rig/gear/voxel_gear.gd` reads.

| File | What it is |
|---|---|
| `data/combat/voxel_gear_forms.json` | Source. Each item is a list of parts in centimetres, its markers and its voxel size, plus the role-to-ramp map per material tier. Edit this one. |
| `data/combat/voxel_gear_volumes.json` | Generated (version 3): merged quads per item and tier. Never edit by hand. |
| `tools/gear_grids/gear_forge.py` | The part ops, the greedy mesher with baked crease shading, the preview renderer. |
| `tools/gear_grids/gear_facets.py` | The same ops as faceted geometry: ground blades, axe bits, turned hafts, bow limbs, curved shield boards with texel paint. |
| `tools/gear_grids/gear_grids.py` | `check`, `export`, `render`. |
| `docs/gear-grids/contact_sheet.png` | Preview of every item at steel tier; `contact_sheet_masterwork_gilt.png` the same at the gilt tier. |
| `docs/gear-grids/armoury_*.jpg` | The 35 items of 2026-12-21 in the game itself (`game/tools/visual_audit/new_gear_sheet.gd`): steel, then iron beside gilt. The two contact sheets above predate them. |

```
pip install -r tools/gear_grids/requirements.txt
python3 tools/gear_grids/gear_grids.py check
python3 tools/gear_grids/gear_grids.py export             # after editing the forms
python3 tools/gear_grids/gear_grids.py export --check     # CI: fails if the volumes file is stale
python3 tools/gear_grids/gear_grids.py export --per-metre 64 --out FILE [--voxels]   # another grid, or no facets, to compare
python3 tools/gear_grids/gear_grids.py render OUT_DIR --tier steel --scale 5 [--only falchion,buckler]
python3 -m pytest tools/gear_grids/tests -q
```

## Frames

Centimetres. Weapons: z runs up the weapon from the butt, -y is the striking edge, x the thickness. Shields: x across as seen from the front, y up, z out of the face. `pivot` is where the fist (or the strap arm) holds it and becomes the origin of the built node; `GripL` the second hand; `Base` and `Tip` the hitting segment; a marker is `[y, z]` on weapons, `[x, y, z]` elsewhere.

An item that hangs from the fist (sling, net, flask) has its pivot high and its body below. A crossbow's handle runs along z like any other and its tiller along -y, so it shoots where the fist points; its `Fore` marker is where the left hand belongs, for a pose to come.

Item fields that `game/items/item_models.gd` reads for items the weapon catalogue does not name: `family`, `hands`, `hand_shape` (a `HandMesh` shape), `butt` (true: `butt_m`, a long haft that can stand on the ground), `hang` (true: cord, not a stick; it hangs plumb from the fist whatever the hand does). `family` must be there for any of them to be exported.

## Voxels or facets

`loft`, `blade`, `plate`, `tube`, `helix`, `limbs`, `crystal` and `board` are faceted; `ball`, `box` and any `tube` or `plate` in the roles fitting, inlay and gem (guards, ornament) are voxels. A part says otherwise with `"facet": false` (stay voxels), `"facet": {}` (facets) or `"facet": {...}` (facets, with these fields instead), and `"only": "voxel"` / `"only": "facet"` leaves it out of the other look. Windings, grain and heraldry are painted on the facets in texels of the item's own voxel size. Facet fields: `sides` of a loft or tube; a blade's `grind` (bevel width), `body` (thickness keys), `front_path` / `back_path`, a fuller's `role`, `rs` and `from_back`; an axe bit's `cols`.

## Strings

A bow's `string_r` and a crossbow's `cord` (`pts`, `r`) are half the thickness of the string in centimetres: 0.14 is a string of 3 mm and a little at the size gear is drawn. They are exported as rods (`strings`), not cut into the grid; the shaders keep them one and a half pixels wide where they would be thinner (`shaders/include/string.gdshaderinc`).

## Parts

Later parts overwrite earlier ones. Every part has `op`, `role` (colour and surface) and `s`, its shade: a number on the role's ramp (0 lit; fractions mix neighbours), a list for ops with several faces, or a rule: `wrap` (leather or cord winding), `grain` (wood), `rings`, `facet`, `lit`, `cells`.

| op | makes |
|---|---|
| `loft` | hafts, grips, sockets, collars: radius keys `[z, rx, ry]`, section round, oct, rect, diamond or star; `path` bends it |
| `blade` | a blade from its width keys: lit edges, two facets, `fuller` |
| `plate` | a flat piece from an outline path (SVG `M L Q C Z`); `edge` is its cutting line, from which thickness and shade step |
| `ball`, `box` | pommels, bosses, knots; pegs, langets |
| `tube`, `helix` | quillons, rings, straps; vines and the staff's fingers |
| `limbs` | both limbs of a bow at a draw amount; the limb bends and keeps its length |
| `crystal` | a cut stone, each facet its own shade |
| `board` | a shield: planks, curve round the arm, rim, rivets, painted layers |

Tiers: `"tiers": [...]` or `"not": [...]` filter a part, `"at_silvered+masterwork_gilt": {...}` overrides its fields. A ramp id is one of `data/crafting/palettes.json` (`metal.steel`, `metal.steel/grey`), `people:<group>`, `world:<group>`, or written out, lit to dark: `"#8d97ae #5f6983 #424b64 #2b3148"`.

A data pack adds a weapon by adding a form; no code changes unless it needs a new archetype in the combat data.

## What `check` enforces

Length from `reach_m` (x 0.95, polearms x 0.8; `trim_tip` forgives a dagger's last 2 cm); cell between 1/128 and 1/48 m; under 256 cells an axis and 2,600 faces; nothing floating; pivot, `GripL` and `Tip` on the item; a hold no thicker than 5.2 x 6.0 cm (the piece under the pivot, not a knuckle bow beside it); every role has a ramp at every tier; no two tiers alike. `hang_cm` (flail) is the chain and head stretched out, counted with the haft for length and `Tip`; `arm_reach` (knuckles) means the row's reach is the arm's.

Wire and cord thinner than a voxel carry a stouter `r` or `t` for the voxel cut the checks read and the real one in `"facet"`. The check for floating pieces is therefore blind to gaps under about 1 cm there: look at the picture.

## Export, version 3

Lengths in metres from the pivot. Per item: `kind`, `socket`, `cell_m`, `markers`, `tiers` (mesh keys per tier; a bow has nine, rest to full draw), `materials[i]` (`role`, `shade`, `glow`, `surface`, `colors` per tier) and `meshes[key]` (`origin`, `count`, `quads`). `quads` is base64, 8 bytes a quad: cell x, y, z, width, height, face (0..5 = +x -x +y -y +z -z), material index, corner occlusion (4 x 2 bits, 3 = open). Width and height run along the face's other two axes in x, y, z order. `facets` is base64, 26 bytes a face: four points as 12 int16 in tenths of a millimetre from the pivot, anticlockwise from outside (a triangle repeats its last point), then the material as uint16. The bow adds `strings` (rods per draw step) and `nocks`. Tiers with the same shape share a mesh.
