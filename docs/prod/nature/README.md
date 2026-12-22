# Nature lane (prod-nature), stage 4

The living country: ground plants, trees, the plan of the woods, set pieces, small life and its sounds. Terrain shape,
water and biome borders belong to the look lane (prod-look). Frames are judged on the PC's GPU at 1920x1080, High.

## Parts (`game/world/nature/`)

| File | What it is |
|---|---|
| `nature_design.gd` | The woods' plan, pure of seed and place: deer paths, glades, gloom, age. Everything else asks it |
| `plant_meshes.gd`, `ground_carpet.gd` | 46 small plants as shaped meshes; the carpet of them round every lens, one MultiMesh a kind |
| `fine_mesh.gd`, `fine_flora.gd` | Trees, shrubs and stones from the data's forms, in three levels (near, middle, far) |
| `flora_field.gd` | Near and middle trees and shrubs, one MultiMesh a variant for the whole world |
| `nature_pieces.gd`, `nature_places.gd` | 25 kinds of set piece, and which glade holds which |
| `nature_voice.gd` | Songbirds, crows, bees, far wolves; brooks through `WaterVoice` |
| shaders | `nature_plant`, `nature_tree`, `nature_flier`, `nature_pool` |

Data (`data/themes/fantasy/lands/`): `ground_plants.json` (sward, drifts of plants and small life by biome),
`nature_places.json` (what glades hold), `biome_flora.json` (species, `ages`, `fine` numbers, `far_as` with a size).

## Tools

- `world/nature/tools/nature_studio.gd` (window): every plant, tree and piece by itself.
- `world/region/tools/nature_tour.gd` (window, `REALM_REGION=1`): the same spots each time in every biome.
- `world/nature/tools/dump_plants.gd` (headless): triangle counts, raw meshes.
- Before and after in one build: `REALM_CARPET=0 REALM_FINE_FLORA=0` draws the voxel plants.

## Decisions (one line each)

- Levels change plant by plant in the shader, so near and middle trees are one draw call a variant and never pop by the block.
- Trees keep a rider's head clear (1.75 m at the smallest size), stand about 6 m apart, and stay off deer paths (3.1 m wide) and glades.
- Belorgard keeps its scatter tree for tree (digest `e06d99166c033a12` with the voxel meshes); only the meshes, turn and size changed.
- Density follows the graphics preset and `content.flora_density`; the art is the same at every preset.
- The voxel recipes stay in the data: they are the reference the gates check, and the look of `REALM_FINE_FLORA=0`.

## Numbers (RX 9070 XT, 1920x1080, High; the PC was running six other lanes, so compare columns, not targets)

| | before | after |
|---|---|---|
| Ride Belorgard to Fenothas, median frame | 17.1 ms | 18.8 ms |
| the same, 99th percentile | 47.6 ms | 51.8 ms |
| the same, draw calls median / most | 223 / 380 | 269 / 468 (before village greens were thinned) |
| Standing views, draw calls with shadows (22 pictures) | not split | 122 to 349 |
| Ground plants in a view | a few dozen voxel tufts | 40 000 to 85 000 plants, 1.9 to 5.8 million triangles |

The 60 fps 1 % low could not be judged: both runs hold stalls of seconds from the shared machine.

## Not yet seen on the GPU (2026-12-22 04:50)

Everything after the third tour: plants coming first on an arrival, darker pool and brook water, short grass about the set pieces, fewer
plant kinds round villages, and the whole tree after merging prod-look 3dbbd2ac4 (its new water, packed ground, walking people). Headless gates only.

## Known faults

- Belorgard's own woods keep the old even scatter (its digest is fixed); only their trees and ground are new.
- No squirrels; frogs and fish are flat little shapes, not creatures one can meet.
- Battlefields are placed by biome and mood, not by the Chronicle's battles.
- A brook is a 15 m spring between stones; real streams through the woods are the look lane's water.
- Terrace steps still show as dark risers through thin turf.
