# Cloud L, lane flora: every biome grows its own trees, shrubs and rocks

Branch `claude/cloud-l-flora` (from `claude/cloud-l-lands`). Region pages only: Belorgard's own scatter, its eight
shared variants and their meshes are byte-identical (gate A), and nothing new is built unless the region is on.

## 1. What there is

- **42 new voxel variants** grown from VoxelVolume shape fills in 1/16 m voxels, the Flora kit's art language:
  hand-picked palette shades (`palette` in the data, 2-6 shades a group), sway by meaning (0.5 broadleaf crowns, 0.35
  needles, 0.4 bush, 1.0 grass and reeds, 0.95 hanging strands and charms, 0 solid), trees meshed at 1/8 m with a 1/4 m
  far mesh and instanced at the hero scale (`TREE_SCALE` 1.36) with Flora's head clearance, small things at 1/16 m.
  - trees (24): `birch_white` (chalk trunk, black foot and bars, airy crown, weeping twigs), `birch_gold`,
    `spruce_snow` (narrow spire, snow on every tier), `larch`, `cypress` (dark column), `krummholz` (wind-thrown mat,
    dead stubs on the weather side), `salt_pine` (sheared umbrella), `rowan` (berries), `maple`, `beech`, `olive`
    (gnarled trunk, silver-green crown), `bog_alder` (buttressed foot in a ring of knees, hanging moss), `acacia`
    (flat crown on forked limbs), `palm` (ringed curved trunk, fronds with leaflets, dates), `saguaro` (ribbed column,
    arms that turn up, flowers), `juniper_snag`, `charred_snag` (ember cracks), `jungle_giant` (pale bole on plank
    buttresses, layered crown, lianas, red epiphytes; 16 x 11 m volume), `tree_fern`, `witch_tree` (black corkscrew
    trunk on clutching roots, curling branches, ember leaves, hanging charm strands each with an amber bead), `willow`
    (curtain of strands nearly to the ground);
  - understory (12): `heather`, `gorse`, `juniper_low`, `hawthorn`, `maquis`, `reed_clump` (bulrush heads), `marram`
    (leaning blades), `steppe_grass` (seed heads), `bracken`, `thornbush`, `ash_shrub`, `witch_bramble`, `broadleaf`;
  - rocks (8): `granite_tor` (square-jointed courses, clitter, lichen), `chalk_stack` (flint, turf cap),
    `sandstone_rocks`, `red_boulders` (strata), `hoodoo` (banded column, hard cap, a smaller one beside it),
    `basalt_columns` (hex lattice, stepped, sulphur), `mossy_stones` (moss caps, ferns), `snow_rocks`.
- **Every name is data**: `data/themes/fantasy/lands/biome_flora.json` holds the palette groups, the variants (form,
  role -> palette group, seed, volume, numbers) and per biome the weighted trees, understory, rocks and waterside
  trees, densities (`forest_mul`, `forest_add`, `under_mul`, `under_add`, `rock_share`, `rock_rw`), clustering
  (`forest`, `copse`, `groves` with `grove_p/scale/cut`, `scattered` with `scatter_p`) and `lone_tree` odds. The code
  knows 21 forms (birch, spire, windbent, round, knees, flat_crown, palm, column, snag, buttress, tree_fern, twisted,
  weeping, mound, clump, tangle, bigleaf, tor, rounded, hoodoo, columns) and reads ids.
- **21 biomes** have flora: the brief's 15 (temperate_meadow, mixed_forest, birch_hills, taiga, pine_upland,
  highland_moor, fen, coastal_cliffs, alpine, steppe, desert_dunes, badlands, ashlands, jungle, witchwood) plus
  deepwood, lakeland, chalk_downs, savanna, redrock_canyon and olive_terraces (the registry lane's new biome, on the
  lead's request). A biome the data does not list keeps Belorgard's rule and its shared variants.

| Biome | trees | understory | rocks | how they gather |
|---|---|---|---|---|
| temperate_meadow | oak_a, oak_b, maple | thicket, hawthorn | rocks | copses, lone oaks |
| mixed_forest | oak_a, oak_b, beech, birch_a | thicket, deadfall, bracken | mossy_stones, rocks | forest |
| deepwood | oak_a, oak_b, beech | deadfall, thicket, bracken | mossy_stones | forest, denser |
| lakeland | willow, birch_a, oak_b, bog_alder | reed_clump, thicket | mossy_stones | copses, willows by water |
| birch_hills | birch_white, birch_gold, rowan | bracken, thicket | rocks, granite_tor | groves |
| taiga | spruce_snow, pine_b, birch_white | juniper_low, deadfall | snow_rocks | forest |
| pine_upland | pine_a, pine_b, larch | juniper_low, thicket | granite_tor, rocks | forest |
| highland_moor | rowan, krummholz | heather, gorse | granite_tor | scattered, nearly bare |
| fen | bog_alder, birch_white | reed_clump, heather | mossy_stones | groves (carr) |
| coastal_cliffs | salt_pine, krummholz | marram, gorse | chalk_stack, granite_tor | scattered |
| chalk_downs | beech, rowan | hawthorn, gorse | chalk_stack | copses (beech clumps) |
| alpine | krummholz, spruce_snow | juniper_low | snow_rocks, granite_tor | scattered, rock-strewn |
| steppe | acacia | steppe_grass, thornbush | rocks | scattered, lone trees |
| savanna | acacia | steppe_grass, thornbush | red_boulders | scattered |
| desert_dunes | palm, saguaro | thornbush | sandstone_rocks | groves (palm clumps) |
| badlands | juniper_snag, saguaro | thornbush | hoodoo, red_boulders | scattered |
| redrock_canyon | juniper_snag | thornbush | red_boulders, hoodoo | scattered |
| ashlands | charred_snag | ash_shrub | basalt_columns | scattered |
| jungle | jungle_giant, tree_fern, palm | broadleaf, thicket | mossy_stones | forest, densest |
| witchwood | witch_tree | witch_bramble, deadfall | mossy_stones | forest |
| olive_terraces | olive, cypress | maquis, thornbush | chalk_stack, sandstone_rocks | groves |

## 2. How it runs

- `game/world/foliage/biome_flora_forms.gd`: the 21 forms. `biome_flora_set.gd` (BiomeFloraSet): grows and meshes
  the variants the region's biomes name, once, the first time a page needs them. Each variant has its own palette
  (the overworld's 195 ids plus only the groups it names: 195-209 ids, under 255 whatever the whole set adds up to).
  Building is shared work: `RegionPager.start` queues the variants and starts 4 pool helpers; every page or quad task
  that arrives first takes the next unbuilt variant until none is left, then waits for the ones still growing (no
  thread waits on work no thread is doing, so the pool cannot deadlock). All on workers; nothing on the main thread.
  About 26 s of worker time for all 42 (1 s a tree, 4 s the jungle giant, 0.1 s a shrub), so 6-10 s of wall time
  before the first page with 4 helpers; a region with six biomes needs about a third of them.
- `game/world/region/region_flora.gd` (RegionFlora): per scatter point, the biome whose flora stands there, then that
  biome's tree / understory / rock by its densities and clustering, stands of one species about `stand_m` (36 m)
  across with a quarter strays, waterside trees where RegionDesign says "willow" (river banks).
- **The biome draw** (`biome_at`): one draw from `RegionDesign.biome_weights` at the point pushed about by a two-scale
  wander (`warp_m` 30 m, `warp_fine_m` 6 m), the draw itself one uniform number per wobbly 10 m cell (`clump_m`).
  It does not call `biome_pick`: its clump noise (value noise, which gathers round 0.5) turns the plan's ~50 m blend
  into a 6-15 m step (measured: across 81 borders, 80 % -> 20 % in 6 to 62 m, a third under 18 m, fewest switches
  along a border 1). With a uniform draw the share of a biome's flora follows its weight. **Suggestion for the lead:**
  `biome_pick` could use the same uniform-per-cell draw; then every lane's transitions are as wide as the blend.
- Wiring (small, listed in section 6): `VoxelOverworld.setup_page` takes the chooser when the design is a
  `RegionDesign`, `_scatter_flora` asks it per point (Belorgard: `page_flora` is null, the old branch runs untouched),
  `VoxelFloraBank` answers `is_tree`, `mesh_of`, `far_mesh_of`, `arrays_of`, `boxes_for`, `far_key` for both sets.
  Shadow sets: a new tree species gets its shadow-only MultiMesh the first time a block brings it
  (`VoxelOverworld._add_shadow_set`, main thread, in `_step_show`). Far trees: the quads' far MultiMeshes take any
  species; `far_as` lets look-alikes share one far mesh (oak_b -> oak_a, pine_b and larch -> pine_a, rowan, beech and
  olive -> maple, birch_gold and birch_a -> birch_white, krummholz -> salt_pine): a quad then holds fewer far
  MultiMeshes. Belorgard's own `_group_far_trees` never sees the new variants.
- `REALM_BIOME_FLORA=0` turns the biome flora off on the pages (Belorgard's rule everywhere): the A/B switch the draw
  call report below uses.

## 3. Gates (`game/world/region/tests/test_biome_flora.gd`)

| gate | result |
|---|---|
| A Belorgard's flora scatter (11,645 transforms over 16 regions, every bucket) and the 8 shared variants' near and far meshes hash to the value taken before any change (`e06d99166c033a12/11645`) | PASS |
| B every variant (42) builds twice the same; no floating voxel (26-connected to the ground) and no floating cell of its mesh grid; palette under 255 (195-209 ids); every group exists; none empty; the 70 palette groups keep the sway semantics and 2-6 shades; every tree's side silhouette differs from every other's (closest pair birch_gold / birch_white, overlap 0.72 < 0.85) | PASS (6 checks) |
| C every variant a biome names exists; the 21 biomes' flora sets all differ; the brief's 15 are there | PASS (3) |
| D a plan with 19 of the biomes; the chooser deterministic (4,000 points); across 64 borders the share of A's flora falls from 80 % to 20 % over 20 m or more at 62 of them, over 14 m at all (16 and 18 m where the plan's own blend is steep), median 44 m; along each border's middle the draws switch biome 6+ times in 160 m; a real page (0, 1) with 6 biomes scattered twice gives the same flora block for block | PASS (5) |
| E tree species a block on that page: at most 8, mean 6.2 (Belorgard's rule on the same page: at most 5, mean 4.6) | PASS |

Run: `godot --headless --path game --script res://world/region/tests/test_biome_flora.gd` (about 4 minutes; 0 fails).
`-- skip_b=1` skips the variant builds; `-- digest_only=1` prints Belorgard's digest only.

Floating pieces: the forms are made to join (the jungle giant's crown and the willow's strands did not at first);
the build then removes, in this order, any voxel not 26-connected to the ground, any mesh cell not connected to the
ground through other cells at the mesh grid (1/8 m and 1/4 m), and repeats. The gate checks the final data.

## 4. Draw calls

Per block a tree species costs one near MultiMesh (to 150 m), per quad one far MultiMesh per far species, per
cascade one shadow set per species within 44 m. Undergrowth stays one merged mesh a block (or one MultiMesh a
variant with `under_instanced`).

Measured with `tools/perf/draw_call_report.gd -- configs=on search=0` on the default plan (seed 1, region on), the
same build twice: `REALM_BIOME_FLORA=0` (Belorgard's rule on the pages) and the biome flora. Colour + shadow passes,
the model's numbers (the PC adds its residual, HUD and hero, 89-243 by DRAW_CALLS.md):

| | Belorgard's rule | biome flora |
|---|---|---|
| 28 views (10 PC highroad views, 18 fixed) | 89-206 | 93-197 |
| change per view | | -20 to +4, mean -7.4 |
| worst view | east border looking at the town 206 | the same view 197 |
| far trees, worst | 78 | 72 |
| near trees | 4-15 | 6-18 (+0 to +9: more species near) |
| shadows | 10-28 | 12-30 (+0 to +6) |

More species near (up to +9 near MultiMeshes, +6 shadow sets) is paid for by `far_as`: the far MultiMeshes a quad
holds drop by up to 20 because look-alikes share a far mesh (it also maps Belorgard's shared oak_b, pine_b and
birch_a on the pages). Without `far_as` (first A/B run) the region-on views were +0 to +31 (country views east of the
town +21 to +31). Busiest biome: the page test's page (0, 1) has 6 biomes and up to 8 tree species a block; the
worst PC-style country view stays under 200 + 114 = 314 by the model, as before.

## 5. Other gates (run on this branch)

| gate | result |
|---|---|
| `test_region_pages.gd` | PASS, 39 ok, 0 fail |
| `test_region_valley_build.gd` | PASS, 8 ok; 36 blocks round the crossroads live in 70.9 s with the biome flora, 70.9 s with `REALM_BIOME_FLORA=0` (the variant build hides behind the first pages' fields; a crowded shared machine) |
| `test_region_far.gd` | PASS, 15 ok (the far quads hold the blocks' trees tree for tree, with the new species and `far_as`) |
| `tools/ci/shipped_cache_check.sh` | PASS after `DATA_SKIP` (below); STALE before it |
| `raw_rng_lint check` | PASS, 0 findings (before and after) |

`tools/ci/shipped_cache_check.sh` first went STALE on this branch with no byte of any cache changed: the cache names
hash every JSON under `data/themes/`, so adding `themes/fantasy/lands/biome_flora.json` renamed all 14 files
(proved: with the file moved away the check passes). `ShippedCache.DATA_SKIP` now leaves that one file out of the key
(no generator of a shipped cache reads it; the region is off in the default journey). **Every L lane that adds data
under `themes/fantasy/lands/` will hit the same**; the lead may prefer to skip the whole folder, or rebake once at
merge.

## 6. Files outside this lane's own

- `game/world/grammar/voxel_overworld.gd`: `page_flora` var; `_scatter_flora` (one branch before the old tree/under
  pick, taken only when `page_flora` is set); `setup_page` (takes the chooser); `add_shadow_trees` (creates a new
  species' shadow set via the new `_add_shadow_set`).
- `game/world/foliage/voxel_flora_bank.gd`: additive (region set, `start_region`, `region_flora`, accessors).
- `game/world/region/region_pager.gd` (cloud D's): `start` (one line, `bank.start_region`), `_flora` (bank accessors
  instead of `Bank.TREES` / `bank.meshes` / `bank.arrays` / `bank.boxes`), `_quad_task` (`is_tree`, `far_key`,
  `far_mesh_of`, box from the mesh when `_far_boxes` lacks it).
- `game/world/region/tests/test_region_far.gd`: one line, the block's tree MultiMeshes are counted by `bank.is_tree`.

## 7. Pictures

- `docs/cloud/l/flora/lineup.png`: every variant, orthographic side view projected from the voxels (1 px = 1/16 m
  at the instanced size, x2), Belorgard's eight first.
- `docs/cloud/l/flora/biome_<id>.png` (19): a 96 m plot where the biome rules on seed 1 (plan with every listed
  biome, `world.size` large), scattered with the page rule, top-down and as a skyline from the south.
- `docs/cloud/l/flora/border_topdown.png`: a 160 m square across a border (ground coloured by the flora draw).
- `docs/cloud/l/flora/frames/`: **real frames, llvmpipe / Compatibility renderer under xvfb** (colours and light are
  not Forward+): `lineup_trees_0..2`, `lineup_small_0..1`, `vista_<biome>` (the same plots on flat ground of the
  biome's colour, eye height 1.7 m from the plot's south edge, looking north).

Level-design read: taiga (snow-tiered spruce and barred birch), jungle (buttress roots, lianas, layered canopy),
badlands (hoodoos and saguaros), ashlands (basalt organ pipes, charred snags), desert (palm groves), coast (sheared
pines over marram) and birch hills read from the skyline alone. Weaker: the jungle giant's crown pads are flat
discs (a "mushroom" read from far); `bog_alder` is still a little topiary; heather reads as dark mounds in the
Compatibility frames (purple shows in the projections); the witch tree's ember leaves are sparse at a distance.

## 8. Camera places for the PC (seed 1; New Journey with the region on and `biomes.enabled` = the 21 biomes of the
data, `biomes.target_count` 21, `world.size` large; eye 1.7 m, looking north unless said)

Taken from the plots the pictures show: stand 54 m south of the plot centre on the ground, eye 1.7 m, look north
at the centre (the `vista_` frames are exactly this, on flat ground). y is the design's ground at the plot centre.

| biome | camera (x, y, z) | look at |
|---|---|---|
| alpine | (-760, 69.4, -826) | (-760, 71.7, -880) |
| ashlands | (0, 31.8, -746) | (0, 34.1, -800) |
| badlands | (-1120, 86.7, -1066) | (-1120, 89.0, -1120) |
| birch_hills | (-1120, 67.4, 494) | (-1120, 69.7, 440) |
| chalk_downs | (-40, 13.9, 1134) | (-40, 16.2, 1080) |
| deepwood | (-840, 44.3, -186) | (-840, 46.6, -240) |
| desert_dunes | (480, 33.7, 214) | (480, 36.0, 160) |
| fen | (-520, 17.7, 294) | (-520, 20.0, 240) |
| highland_moor | (400, 37.9, 574) | (400, 40.2, 520) |
| jungle | (440, 22.5, -226) | (440, 24.8, -280) |
| lakeland | (-400, 0.5, 814) | (-400, 0.5, 760) |
| mixed_forest | (-920, 19.6, 1054) | (-920, 21.9, 1000) |
| pine_upland | (-1000, 70.1, -546) | (-1000, 72.4, -600) |
| redrock_canyon | (760, 65.7, 1174) | (760, 68.0, 1120) |
| savanna | (440, 29.2, 894) | (440, 31.5, 840) |
| steppe | (960, 59.6, -66) | (960, 61.9, -120) |
| taiga | (800, 64.8, -1066) | (800, 67.1, -1120) |
| temperate_meadow | (0, 0.5, 414) | (0, 2.8, 360) |
| witchwood | (-800, 30.9, 534) | (-800, 33.2, 480) |
| a border (jungle / desert / mixed forest) | (444, ground + 30, 80) | (444, ground, 0), looking down at the interfingering |

On the default New Journey (region on, default knobs, seed 1) the pages hold temperate_meadow, mixed_forest,
deepwood and their neighbours: the east highroad at x 320-768 looking east is the view the draw-call table above
measured (third-person camera on the road).
