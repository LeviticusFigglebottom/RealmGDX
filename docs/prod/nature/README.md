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

- Far trees share a dozen outlines (`far_shape`), each tree with its own kind's colour and autumn; two casters and a snag throw the shade of all trees.
- Levels change plant by plant in the shader, so near and middle trees are one draw call a variant and never pop by the block.
- Each broadleaf has a habit of its own (`FineFlora.HABITS`): how wide, how the limbs rise, storeys of leaf. Oak, lime, ash, beech, maple, elm, poplar, rowan.
- Autumn is by kind and by calendar: `turns` in the data gives each kind its colour and its week; spring and summer are green, only the red maple and copper beech are red all year.
- A wood is shut stands beside open groves (`NatureDesign.stand`, some 60 m across), full to their edges, saplings and shrubs under them; along roads a window opens now and then (`vista`).
- Trees keep a rider's head clear (1.75 m at the smallest size), no two stems nearer than 2.2 m, and stay off deer paths (3.1 m wide) and glades.
- Belorgard's woods are grown by the same rule (`home` in `biome_flora.json`), with the country round it or without.
- Leaves stop the lens, never a body: crowns collide from over a rider's head, a bole as wide as it is drawn (gate N9). Leaves lower than that give way to the view instead (gate N10): what hangs between the lens and a player's body, or within a step of the lens, thins away; its shade stays. `CanopyFade.follow`, the same thing for foes in a fight, is still called by nobody. Its old scatter lives on under `REALM_FINE_FLORA=0`.
- A body carried a long way waits, held or behind the card, until the plants within 36 m stand, 6 s at most.
- Presets change how many plants, how far each reaches and where a tree changes level, never which kinds or their art:

| | Low | Medium | High | Ultra |
|---|---|---|---|---|
| ground plants an area (`foliage_density_scale`) | 0.35 | 0.65 | 1.0 | 1.35 |
| how far the plants reach (`GroundCarpet.REACH`) | 0.62 | 0.80 | 1.0 | 1.12 |
| where trees change level, and their shade (`FloraField.REACH`) | 0.55 | 0.78 | 1.0 | 1.15 |

  Fewer tufts stand broader, so a thin preset is still a sward. `content.flora_density` multiplies the first row.
- The voxel recipes stay in the data: they are the reference the gates check, and the look of `REALM_FINE_FLORA=0`.

## Numbers (RX 9070 XT, 1920x1080, High; the PC was running six other lanes, so compare columns, not targets)

| | before | after |
|---|---|---|
| Ride Belorgard to Fenothas, median frame | 17.1 ms | 18.8 ms |
| the same, 99th percentile | 47.6 ms | 51.8 ms |
| the same, draw calls median / most | 223 / 380 | 269 / 468 (before village greens were thinned) |
| Standing views, draw calls with shadows (22 pictures) | not split | 122 to 349 |
| Ground plants in a view | a few dozen voxel tufts | 40 000 to 85 000 plants, 1.9 to 5.8 million triangles |

Round two (one ride, `gdrun -m`, PC busier than before; Fenothas was rebuilt by the town lanes in between, so its share of the calls is not the same):

| | round one | round two |
|---|---|---|
| draw calls on the ride, median / most | 269 / 468 | 315 / 396 |
| of them sets of plants and trees in the thickest wood | not split | 37 plants, 3 light, 6 small life, 20 near, 27 middle, 5 shade, 12 far |

The 60 fps 1 % low could not be judged: both runs hold stalls of seconds from the shared machine.

## Known faults

- No squirrels; frogs and fish are flat little shapes, not creatures one can meet.
- Battlefields are placed by biome and mood, not by the Chronicle's battles.
- A brook is a 15 m spring between stones; real streams through the woods are the look lane's water.
- Natural ground still steps; the look lane has taken the slopes. Steps of two cells and more have turf hanging over them.
