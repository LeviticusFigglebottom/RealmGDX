# Voxel World Overhaul Spec (Package A)

Status: spec only. Nothing here has been built or rendered. This document was written on a Linux machine where the
Windows-only GDExtensions cannot load, so every visual, timing and draw-call number below is either read from code or
an estimate. Lines marked **VERIFY IN LIVE PLAY** must be confirmed on Aaron's PC before they are trusted.

Scope: the outdoor world outside preset interiors: terrain, water, foliage, roadside content, light and haze. It
extends `docs/STYLE_RULES.md` (grids, palette, surface kinds, flora table) and `docs/SCALE.md` (capsule, step-up,
mantle). It does not change UI (`docs/UI_STYLE.md`, `docs/ui-mockups/`), characters or gear (`docs/VOXEL_GEAR_SPEC.md`),
or AI behaviour (`docs/AI_BEHAVIOR_AUDIT_SPEC.md`, written in parallel; this spec states hooks only).

Tone target (Aaron): "whimsical, but not cartoony; serious and dark fantasy in some places, beautiful and regal in
others, like a true immersion rpg." In this spec that becomes four registers used to tag every vignette:
**whimsical** (beehives, scarecrows, orchards), **regal** (stone bridges, milestones of the old empire, mills),
**serious** (watchtowers, charcoal clearings, hunter camps) and **dark** (gallows, barrows, burned crofts; see
STYLE_RULES C1 to C5: dark is a place or an event, decay over gore).

Ownership (from the revised handoff prompt): the World track owns `game/scenes/valley/valley_world.gd`,
`game/scenes/valley/valley_landscape_builder.gd`, `game/world/foliage/**`, `game/shaders/voxel.gdshader`,
`game/shaders/terrain_splat_organic.gdshader`, `game/world/weather/atmosphere_rig.gd`, new world-grammar files and this
spec. `cottage_builder.gd`, `region_builder.gd`, `region_structures.gd`, `flora.gd`, `masonry.gd`, `voxel_palette.gd`
and `game/world/hamlet/**` are read-only references: the World track calls them, it does not edit them.

---

## 0. Summary of the plan

1. The Living Valley looks generic because it is not a voxel world: a 2 m smooth heightfield with a procedural splat
   shader, smooth low-poly trees and grass, PBR box buildings, about 18 built landmarks on 262,144 m², and road
   stretches of 100 to 166 m with nothing on them. It also does not stream; the native streamer exists but the live
   game never creates it.
2. The hamlet looks charming because of frame-first buildings, palette ramps, baked vertex AO, warm interior lights
   and dense yard dressing. Its one flaw, the "1/16 m confetti", has three code sources (section 1.2), all fixable
   without losing the charm.
3. New outdoor terrain is built from **0.25 m macro voxels** (4 base voxels, equal to the capsule step-up), meshed by a
   new greedy heightfield mesher in GDScript. 1/16 m voxels stay for architecture, vignettes, trees, cover clumps and
   props. Far terrain is 1 m greedy tiles out to 1 km, then a stepped horizon ring to 2 km.
4. A world grammar places 27 vignette types along road splines by RealmRng (max gap 75 m, no repeat in 150 m), and
   fills every off-road 50 m cell with at least one feature plus ground cover.
5. It is proved first on a **150 m × 150 m slice on the west road out of Belorgard** (stone bridge, mill brook and
   timber bridge, strip fields, wood edge, watermill), behind a host switch, then scaled to the 512 m basin and the
   2 km ring.

---

## 1. Audit

### 1.1 How Belorgard hamlet and the Sunken Flagon get their look

There are two different "Belorgards" in the code. Section 6 relies on this distinction.

- **Stamped Belorgard** (the beloved one): `game/scenes/hamlet/hamlet_demo.gd` stamps settlement 4 of the
  `old_empire` seed 1 history (imperial culture, `pine_upland` biome) with `HamletStamper` into one `VoxelVolume` of
  1664 × 224 × 1408 voxels (104 m × 14 m × 88 m, `docs/HAMLET.md`), with 20 lots, 3 roads and 31 residents.
  `load_history` (hamlet_demo.gd:531-605) runs stamp, residents, nav, schedule, then `HamletWorld`.
- **Living Valley "Belorgard Village"**: the area within 54 m of the valley origin
  (`valley_landscape_builder.gd:1180`). Its buildings are PBR boxes (section 1.3). The name is shared; the craft is not.

Where the charm comes from in the stamped hamlet:

| Source | Code | What it does |
|---|---|---|
| Frame-first cottages | `game/world/cottage_builder.gd`, `docs/COTTAGE_GRAMMAR.md`, STYLE_RULES §3 (16-voxel bays) | Posts, beams, braces and infill read as built objects; D1-D15 depth rules give 1-3 voxel reveals at sills, eaves and plinths. |
| Palette ramps | `game/world/voxel_palette.gd` (`register_group`, `pick` :443, `ppick` :449, `apply_biome_tint` :370; grass ramp of 6 shades at :136) | Every material is a ramp of 4-6 shades, jittered darker only (STYLE_RULES J1), so surfaces have hand-painted variation without noise colours. |
| Baked vertex AO | `gdx/src/voxel_volume.cpp:230` (`AO_LEVEL {0.5, 0.68, 0.84, 1.0}`), mesher :317-425 | Four-level per-vertex corner AO gives every crease a soft dark edge. This is most of the "toy diorama" look. |
| Warm interior light | `hamlet_world.gd:330-416` | Hearth omnis at energy 2.1 and range 7.5 m, loft lanterns, up to 20 exterior lamps; windows glow warm (STYLE_RULES L1: warm = safe). |
| Dense yard and green dressing | `hamlet_stamper.gd` `_yard_weeds` :1564-1580, `_gate_flowers` :1545-1561, shrine flower border :1590-1606, `tuft_row` :2118-2150; `hamlet_realizer.gd` `_well` :494, `_shrine` :550 | Every lot edge has something on it. This is the density the outer world lacks. |
| Residents on schedules | `HamletSchedule`, `HamletNpcActor` (`docs/HAMLET.md`) | People doing things in the frame. |
| Environment | `hamlet_world.gd:418-459` | ProceduralSky, ambient sky 0.72/0.68, filmic exposure 1.06, fog 0.0018, aerial 0.35, sun at (-44°, -34°) energy 1.35, shadow distance 180 m. |

Two things the hamlet does **not** use:

- The hamlet's world meshes use a `StandardMaterial3D` with vertex colour and roughness 0.96 (hamlet_demo.gd, around
  lines 306-313). Only the NPCs use `voxel.gdshader`. So wind sway, leaf translucency and wetness never run on hamlet
  terrain, thatch or trees.
- The Sunken Flagon inn (`game/scenes/inn/inn_evening.gd:860-862`) does use `voxel.gdshader` through the matter view
  (`conditions` 0, `sky_floor` 0.5, glow energy 2.4). That interior is the best existing reference for how the shader
  should look under warm light.

### 1.2 Where the 1/16 m ground confetti comes from

Three separate sources. Only (a) and (b) produce single-voxel islands; (c) is a colour effect.

**(a) Terrain heights rounded per 1/16 m column.** Every column gets its own integer height, so every slope becomes a
staircase of 1-voxel steps with ragged 1-voxel edges.
- `game/world/slice_builder.gd:198-282` (`_terrain`): fbm `base_h` (:146) and `cliff_h` (:151) rounded per column.
- `game/world/hamlet/hamlet_stamper.gd:799` (`_build_terrain`): stride-8 coarse grid, then per-column rounding.
- The hamlet gate allows `max_step = 1` voxel between columns (`docs/HAMLET.md`), which is what makes this read as
  grain rather than terrain.

**(b) Single-column dressing.** Tufts, weeds, flowers and reeds are placed as 1-3 voxel columns with a per-column
random test, so many end up alone.
- `slice_builder.gd:362-397` (`_dressing`): reeds 6% at the waterline, tufts at `r < 0.012 + meadow * 0.03`, single
  flower voxel on top of a tuft.
- `hamlet_stamper.gd:2118-2150` (`tuft_row`: tufts 1-2 voxels at `r < 0.010 + meadow * 0.022`, single flowers),
  `:1564-1580` (`_yard_weeds`: 1-3 voxel weeds on a 2-voxel grid), `:1545-1561` (`_gate_flowers`), `:1590-1606`
  (shrine border).
- Native streamer ground cover (`gdx/src/stream/sm_core.cpp:412-425`): height `1..max_h` chosen per column by hash,
  so lone columns happen by construction.

**(c) Per-voxel colour speckle.** Lanes pick pebble at 16% per voxel, the main road picks cobble at 48% near the
centre (`hamlet_stamper.gd:1070-1150`, `_surface_voxel`), and `ppick` jitters per voxel. This makes paths look like
static at distance. It is not an island problem, so the gate in section 7 measures it separately.

The hamlet gate `float_isl = 0` (`docs/HAMLET.md`) counts floating voxels in buildings only, which is why the
confetti passed every existing test.

### 1.3 How the Living Valley builds terrain, foliage and shading, and why it reads as empty

World size: playable 512 m × 512 m (`valley_landscape_builder.gd`, `PLAYABLE`), vista skirt to ±1024 m
(`VISTA_HALF_EXTENT`), host `game/scenes/valley/valley_world.gd` (1357 lines).

| Layer | Code | Finding |
|---|---|---|
| Terrain | `valley_landscape_builder.gd` `CHUNK_GRID 4`, 64 cells per chunk, `CELL_SIZE 2.0`; `build_terrain_chunks` :1197 | 4 × 4 smooth chunks of 2 m cells (257² vertices), 16 draws. A 2 m smooth surface cannot hold a terrace, a step or a crisp bank. |
| Height field | `sample_height` :640-754 | Good design data: village knoll at about 3.35 m within r 56, east terraces in 1.9 m steps (then smoothed away), crag to 20.6 m at the watchtower (-42, 172), barrow shelf 11.6 m at (-14, 136), waterfall drop 10.2 m to -3.6 m. Keep this as the design field; replace the meshing. |
| Splat shader | `game/shaders/terrain_splat_organic.gdshader` (362 lines) | Smooth weights (COLOR.r cobble, g dirt, b gravel, a clover, rest meadow), triplanar cliff below `normal.y 0.76`, procedural noise. Looks like any engine's default terrain, and clashes with the voxel characters. |
| Rivers and roads | `_build_splines_and_buckets` :449-555 | River spline from (-82, -258) through the bridge (-66, 6) and millpond (-80, 28) to (-144, 258), half-width 5.4 to 15.6 m. Six roads: `west_bridge_mill`, `east_caravan_highroad`, `north_quarry_road`, `south_watchtower_switchback`, `east_farmland_lane`, `deepwood_glade_trail`. Reusable as-is. |
| Foliage | `game/world/foliage/organic_foliage_scatter.gd` (1518 lines) | Smooth low-poly tufts, flowers, ferns, reeds, boulders and oak/willow/pine/spruce meshes. |
| Grass density | `organic_foliage_scatter.gd:1109-1115` | Budget `22000 * density`; the valley passes 0.72 (`valley_world.gd:197`), so 15,840 tufts over 262,144 m²: one tuft per 16.5 m², about 4.07 m apart. This is a bare lawn. |
| Foliage culling | `_add_multimesh_batch` :1358-1388, `VIS_RANGE_*` :15-20 | One MultiMeshInstance3D per foliage type for the whole 512 m region, with `visibility_range_end` 72-95 m set on the whole instance. Godot measures visibility range to the instance, not per item, so all grass, flowers, ferns and reeds should vanish together once the camera is more than about 72-95 m from the instance origin near the valley centre, and draw everywhere when it is within. **VERIFY IN LIVE PLAY**: stand at (200, 0) and toggle F3; if the grass is gone, this is the main cause of the "empty outer world". |
| Determinism | `organic_foliage_scatter.gd:96, 125, 188, 246, 299, 381, 467, 531, 587, 1015, 1073` | Uses `RandomNumberGenerator.new()` with seeds and `randf_range`, against the RealmRng invariant (`game/core/rng.gd:7`, "ZERO raw engine RNG calls") and against the landscape builder's own header claim (`valley_landscape_builder.gd:20`). |
| Buildings | `valley_landscape_builder.gd:1799-1925`, `_MaterialBatcher` | PBR boxes batched into about 16 material keys plus 2 emissive, so about 18 draws. They do not share the voxel look. |
| Landmarks | `valley_landscape_builder.gd:1091-1176` | Tavern (-28, -24), smithy (22, 16), training yard (34, 16), granary (28, -26), well (-8.5, 6.5), market cross (-6, -22), watermill (-102, 26), jetty (-66, 29), quarry (12, -148), barn (112, 18), wayside shrine (88, -6), wheat terraces (136, 48), standing stones (136, 152), watchtower crag (-42, 172), sunken barrow (-14, 136). About 18 built places on 262,144 m². |
| Road emptiness | computed from the road points and landmark positions above | East highroad: village edge (about x 40) to the shrine at x 88 is 48 m, then nothing for 166 m to x 254. North road: 108 m from the village edge to the quarry. West road: bridge and mill within 60 m, then about 150 m of nothing to (-254, 56). Target is 75 m or less. |
| Environment | `valley_world.gd:1174-1220` builds its own WorldEnvironment; `living_valley.gd:668-676` disables it and uses `AtmosphereRig` | Two environment setups exist; only the rig is live in Living Valley. |

### 1.4 Streaming

- The native `TerrainStreamer` (`gdx/docs/STREAMING_API.md`, `docs/STREAMING.md`) exists: 64³ sections (4 m), full-res
  ring of 10 sections (40 m), LOD column tiles of 4 m and chunk tiles of 16 m with 1/4 m cells out to 8 chunks, far
  tiles of 128 m with 2 m cells 8 tiles out, fog 160-1150 m, `vscale` 0.7 voxels per map metre, 4 km map.
- It is **not used by the live game**. `valley_world.gd:107` declares `terrain_streamer` but never assigns it; the
  `enable_streamer` option read at `valley_world.gd:191` is never used. `TerrainStreamHost`
  (`game/world/streaming/terrain_stream_host.gd`, `DEFAULT_RADII` mesh 10, collision 2, near_extra 4, lod_chunks 8,
  far_tiles 8) is only exercised by tests.
- Known limits of the native streamer that matter here: one render instance per non-empty 64³ section (draw-call
  risk), ground cover only at full res so the LOD band is bare (a visible line), cover placed per column by hash
  (confetti, 1.2 b), `place_prefab` is a stub, and `PrefabCache` is not consumed yet.
- Conclusion: the slice and the 512 m basin should not wait on native streamer work. They use a GDScript tile manager
  (section 2.6). The native streamer is the scale-out path beyond 512 m once its four gaps are fixed (section 6.4).

### 1.5 Current draw-call drivers

Measured counter: `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME`, shown on the F3 HUD
(`game/polish/perf_telemetry_hud.gd:675`). `valley_world.gd:534-551` (`get_draw_call_estimate`) counts mesh surfaces
only, with no shadow passes and no depth prepass, so it under-reports.

| Driver | Where | Approximate draws (before shadows) |
|---|---|---|
| Valley terrain chunks | 16 chunks | 16 |
| Vista skirt, river | 1 + 1 | 2 |
| PBR architecture | material batcher | ~18 |
| Foliage MMIs | one per type | ≤13 |
| Characters | `VoxelRig` makes one `MeshInstance3D` per rigid part (`game/rig/voxel_rig.gd:59`) | ~15 per character |
| Stamped hamlet (hamlet_demo only) | `hamlet_world.gd:297-327`: one `MeshInstance3D` per 64-voxel (4 m) chunk | 1664/64 × 1408/64 = 26 × 22 = 572 chunks, up to 2 surfaces each |

So the valley is under budget today because it is empty, and the hamlet is likely over budget because of 4 m chunks
(**VERIFY IN LIVE PLAY**: F3 reading in `hamlet_demo` on the green at noon). Characters are the largest risk: ten
villagers in view at 15 parts each is 150 draws before shadows. Character batching belongs to the Gear and AI specs;
this spec reserves a fixed line for it (section 3.6).

### 1.6 Shader and atmosphere findings

`game/shaders/voxel.gdshader` (160 lines):
- Line 113: `WET[clamp(int(kind + 0.5), 0, 10)]` clamps HANG (11) and SEEP (12) to entry 10, although the `WET`
  table has 13 entries. Wet hanging cloth and seep stone get the grass response. Fix: clamp to 12.
- Lines 107-108: one roughness (0.92) and one specular (0.25) for every surface kind. METAL, GLASS and WOOD only
  differ when wet. There is no metal glint anywhere.
- Lines 138-139: AO only scales sky fill (`AO_LIGHT_AFFECT = 0.0`), so in direct sun the baked crevice AO disappears.
  This is why sunlit voxel scenes lose their diorama depth at noon.
- Wind sway (69-101) and leaf translucency (148-155) are good and should be kept.

`game/world/weather/atmosphere_rig.gd` (725 lines):
- Golden windows 5.5-8.0 and 15.8-19.2 (:120-131). At golden hour the sun goes to `#ffab58` at 0.75 and energy × 0.78
  (:405-406). Clear fog density 0.00055, aerial 0.45.
- SSAO radius 0.85 and intensity 1.35 (:53-54): a 0.85 m radius is larger than most 1/16 m details and blurs crevices
  that are already baked.
- Sun shadow distance is fixed at 120 m (:64) while GraphicsQuality High sets 150 m with 4 PSSM splits
  (`game/polish/graphics_quality.gd:78-91, 221`). Whichever runs last wins. Pick one source.

---

## 2. Terrain design

### 2.1 Two grids

| Grid | Size | Used for |
|---|---|---|
| Base voxel | 1/16 m (0.0625 m) | Architecture, vignettes, props, trees, shrubs, hedges, walls, crops, cover clumps. Unchanged from STYLE_RULES §1. |
| Macro voxel | 0.25 m = 4 base voxels | All outdoor terrain outside stamped settlements: ground, banks, cliffs, road beds, river beds. |
| Far cell | 1.0 m | Far tiles, 128 m to 1 km from the camera. |
| Horizon cell | 8 m | Horizon ring, 1 km to 2 km. |

Why 0.25 m: it equals the capsule step-up (4 base voxels, `docs/SCALE.md`), so any single macro step can be walked
without a ramp, and two steps (0.5 m) equal the mantle limit. 0.5 m terraces are used only as deliberate field and
bank edges (2.2). All macro coordinates are multiples of 0.25 m in world space so 1/16 m structures always land on a
whole number of base voxels.

### 2.2 Smoothing rules

All rules run on a per-tile heightfield `h[x][z]` in macro units (integer, 1 unit = 0.25 m), sampled from the design
field `ValleyLandscapeBuilder.sample_height` and then quantised. "Plateau" means a 4-connected set of cells with the
same height.

1. **Quantise.** `h = round(sample_height(x, z) / 0.25)`.
2. **Minimum plateau.** Any plateau smaller than 6 cells is merged into the neighbour height with the longest shared
   border. Repeat until stable (at most 4 passes). The gate only fails size 1; the generator aims for 6 so that
   islands never appear.
3. **Walkable slope.** On ground marked walkable, each step plateau is at least 2 cells (0.5 m) deep along the slope:
   at most one 0.25 m step per 0.5 m, about 26.6°. Meadow and pasture use at least 4 cells (1 m, about 14°), so open
   ground reads as soft terraces.
4. **Deliberate edges.** A 2- or 3-step rise (0.5-0.75 m) is allowed only where the field marks a terrace edge, a
   field boundary, a river bank tier or a road cut. Each such edge gets a ramp of single steps at least every 12 m,
   and its face gets the step-face shade (one shade darker, J1) or a dry-stone retaining face from the 1/16 m layer.
5. **Sculpted cliffs.** A rise of 4 or more steps (1 m or more) between neighbours is a cliff, not walkable. Cliff
   rules: faces at least 3 cells wide (no 1-cell spires); every 1.0-1.5 m of height the face shifts back 1 cell to
   leave a ledge at least 2 cells deep; strata bands 0.5 m tall from the biome `cliff` and `stone` ramps; ledges take
   moss or fern cover clumps. No overhangs in the macro layer; overhangs and caves are 1/16 m vignette work.
6. **Road corridors.** Inside `half_width + 1.5 m verge` of a road spline: cross-section flat (cross-fall 0); the
   centreline height is the smoothed design height, quantised so consecutive 0.25 m steps are at least 3 m apart along
   the spline (8.3% grade max). Outside the corridor, terrain eases back to the field over 3-6 m with at most one step
   per 2 cells. Where a cut or fill exceeds 0.75 m, place a dry-stone retaining wall (vignette dressing, not terrain).
   Road surface is colour, not geometry: kind 1 roads get two wheel ruts 0.5 m wide in the `dirt` ramp at ±0.8 m from
   the centre and a grass median in the darkest meadow shade; kind 2 trails get one 1.25 m worn strip. Cobbles appear
   only within 30 m of settlement gates and on bridges, in the 1/16 m layer.
7. **Stepped river banks.** Water surface height is constant per reach, in 0.25 m levels. From the water edge
   outward: first tier at water + 0.25 m, then a 0.25 m step every 1-2 m until the bank meets the field. Bed depth
   0.5-1.25 m below the surface, stepped. Reeds and rush clumps sit on the first two tiers.
8. **Weirs and waterfalls.** Water only falls (STYLE_RULES §10). A reach boundary drops 1 to 3 steps for a weir and 4
   or more for a waterfall. A waterfall face is stacked stone ledges of 0.25-0.5 m, each with its own water sheet; the
   plunge pool radius is at least twice the drop. The design waterfall at (-82, -170) drops 13.8 m (10.2 to -3.6) and
   becomes about 9 ledges of 1.5 m with mist and wet stone (SEEP).
9. **Material patches, not speckle.** Top colour comes from the field material (meadow, pasture, field soil, dirt,
   gravel, stone, mud, sand) and a shade chosen per 2 m patch (8 × 8 cells) by quantised value noise over the
   material's ramp. Within a patch the shade is constant. Step side faces use the next darker shade. This removes
   per-voxel speckle and lets the greedy mesher merge large faces.
10. **Structure pads.** Under every 1/16 m structure footprint, terrain cells are set to one height (a multiple of
    0.25 m) plus a 1-cell skirt that steps down to the surroundings. The structure builder fills footings from its
    floor down to the pad (as `hamlet_realizer.gd` footings do), so nothing floats.

### 2.3 Rule: zero single-voxel islands in the terrain and ground-cover layer

Definition used by the gate:

- **Macro terrain layer:** a size-1 plateau (a single cell whose height differs from all 4 neighbours, raised or
  sunk) counts as one island.
- **1/16 m layers:** inside any 1/16 m volume (vignette volumes, tile dressing volumes, cover clump variants), voxels
  whose palette group is a terrain group (`dirt`, `path`, `stone` ground, `mud`, `sand`) or a cover group (`grass`,
  `flower`, `fern`, `reed`, `moss`, `pebble`, `clover`) form the ground layer. A 6-connected component of ground-layer
  voxels of size 1 is an island. A component of any size that touches neither the ground plane of its volume nor an
  architecture voxel is floating and also fails. Architecture groups are exempt, as the handoff states.
- **Cover instances:** every MultiMesh cover clump variant must itself be one 6-connected component of at least 12
  voxels with a footprint of at least 3 × 3 voxels, and every placed instance must sit fully on one plateau (its base
  y equals the plateau height and its footprint does not hang over a step edge).

Sketch of the check (pseudo-GDScript; to be implemented as `game/tests/world/test_terrain_islands.gd`; not created
by this spec):

```gdscript
# Macro terrain: count size-1 plateaus in one tile (heights in macro units).
func count_macro_islands(h: PackedInt32Array, w: int, d: int) -> int:
	var islands := 0
	for z in range(1, d - 1):
		for x in range(1, w - 1):
			var c := h[z * w + x]
			if h[z * w + x - 1] != c and h[z * w + x + 1] != c \
					and h[(z - 1) * w + x] != c and h[(z + 1) * w + x] != c:
				islands += 1
	return islands  # tile borders are checked with a 1-cell apron from the neighbour tile


# 1/16 m volume: 6-connected components of ground-layer voxels.
func count_voxel_islands(vol: VoxelVolume, ground_ids: Dictionary, arch_ids: Dictionary) -> Dictionary:
	var seen := PackedByteArray(); seen.resize(vol.nx * vol.ny * vol.nz)
	var singles := 0
	var floating := 0
	for each voxel p with ground_ids.has(vol.get_voxel(p)) and seen[p] == 0:
		var comp_size := 0
		var supported := false
		var queue := [p]; seen[p] = 1
		while not queue.is_empty():
			var q = queue.pop_back(); comp_size += 1
			if q.y == 0: supported = true
			for n in six_neighbours(q):
				var id := vol.get_voxel(n)
				if arch_ids.has(id): supported = true          # resting on a wall or plinth is fine
				elif ground_ids.has(id) and seen[n] == 0:
					seen[n] = 1; queue.push_back(n)
		if comp_size == 1: singles += 1
		if not supported: floating += 1
	return {"singles": singles, "floating": floating}
```

`hamlet_realizer.gd:416` (`_prune_floating`) already does a 6-connected ground-support flood; the test should share
its neighbour walk. Ground and architecture groups come from the palette group names registered in
`voxel_palette.gd` (`register_group`), mapped to byte ids per volume.

### 2.4 Near, far and horizon tiers

| Tier | Tile | Cell | Range from any focus point | Shadows | Built by |
|---|---|---|---|---|---|
| N: near macro terrain | 32 m (128 × 128 cells) | 0.25 m | ≤112 m; ≤160 m for tiles touching a road corridor, settlement or POI | yes | GDScript greedy heightfield mesher (2.5) |
| D: 1/16 m detail | one volume per vignette; one dressing volume per N tile (hedges, walls, bank stones) | 1/16 m | ≤160 m | yes for vignettes ≤60 m, otherwise off | existing builders into `VoxelVolume`, native `build_mesh` |
| F: far | 128 m (128 × 128 cells) | 1 m | 112 m to 1024 m | no | same greedy mesher; trees baked in as 2-4 m canopy blobs |
| H: horizon ring | 8 sectors of 45° | 8 m | 1024 m to 2048 m | no | built once per world; colours pre-mixed toward the biome `far_rgb` |

- "Real voxel near roads, towns and POIs": tier N covers these to 160 m; tier D adds the 1/16 m content there.
- Focus points are every local player's camera (`world.players`, per player slot; no player singleton), so split
  screen streams around each view.
- Seams: N tiles carry a 2 m skirt on open edges. F tiles are rebuilt with holes at 32 m granularity where N tiles are
  loaded, plus a 0.5 m overlap skirt. At most one F tile rebuild per frame. The H ring sits 0.5 m below F at its inner
  edge.
- Fog does the rest of the hand-off: clear-day fog density 0.00055 gives 58% transmittance at 1 km and 33% at 2 km.

### 2.5 Mesher choice

- **Macro and far tiers: new GDScript greedy heightfield mesher** (`game/world/terrain/macro_terrain_mesher.gd`). The
  terrain is 2.5D, so it does not need a volume: top faces are merged into rectangles of equal height, equal shade
  and full AO (all four corners at AO level 3); cells next to a step keep per-cell quads with 4-level corner AO
  computed from neighbour heights, matching the native AO levels (`voxel_volume.cpp:230`). Side faces are emitted per
  step run with the step-face shade. Output: one `ArrayMesh` per tile with the same vertex layout as the native mesher
  (COLOR.rgb albedo, COLOR.a AO, UV.y surface kind), so `voxel.gdshader` works unchanged.
- Why not the native mesher at macro scale: `VoxelVolume.build_mesh(from, to, scale, offset)`
  (`gdx/src/voxel_volume.h:75`) accepts a scale, but its render path is per face (greedy merge exists only for
  collision, `voxel_volume.cpp:435-466`). A flat 32 m tile would be 16,384 top quads. The greedy heightfield path
  should bring a typical tile to 3,000-7,000 quads (12k-28k vertices); 40 near tiles about 1.1 M vertices.
  **VERIFY IN LIVE PLAY** with the tile stats overlay.
- Budget: ≤12 ms per tile on a `WorkerThreadPool` worker; at most one tile commit per frame on the main thread. If
  profiling shows more, port the mesher to C++ as a later step; the vertex layout stays the same.
- Collision: per N tile, a `ConcavePolygonShape3D` from the top and side quads, for tiles within 64 m of any player
  and tiles the AI spec marks active. Navigation baking hooks into the same geometry (owned by the AI spec).
- **1/16 m tier: native `VoxelVolume.build_mesh`** on worker threads, as the hamlet already does
  (`hamlet_world.gd:311-316`). Built meshes are cached with `PrefabCache` (`put`/`fetch`, zstd, `PFB1` files;
  `gdx/docs/STREAMING_API.md:37`) keyed by `make_key(builder, version, inputs)`; volumes can be saved with
  `VoxelVolume.get_data()`/`set_data()` (`voxel_volume.h:61-62`).
- Palette limit: a `VoxelVolume` holds 1 byte per voxel (≤255 ids). Builders such as `bridge_voxel_builder.gd`
  bring their own palette (`make_bridge_palette` :181), so each vignette builds into its own volume and becomes its own
  mesh. No id remapping between builders.

### 2.6 Tile manager

New file `game/world/terrain/terrain_tile_streamer.gd`, a child of the valley world:
- Inputs: focus points (all local player cameras), the design field (`ValleyLandscapeBuilder`), the grammar output
  (section 5), a world seed.
- Each frame: compute wanted N, D and F sets; queue missing tiles by distance; free tiles beyond range + 16 m
  hysteresis with `queue_free()` so no orphan nodes remain (checked by `Performance.OBJECT_ORPHAN_NODE_COUNT` in the
  gate).
- Deterministic: tile content depends only on (world seed, tile coords, builder version). Any random choice uses
  `RealmRng.draw_*` with `STREAM_WG_HEIGHT` (0x0101) for terrain patches, `STREAM_CNT_FLORA` (0x0B0A) for trees and
  cover, and `STREAM_WG_POI` (0x010B) for vignettes; `entity_id` is an integer hash of the tile or road id.
- Cache: tile meshes keyed by `PrefabCache.make_key("macro_tile", MESHER_VERSION, [seed, tx, tz])`, written under
  `user://` so second visits skip meshing.

---

## 3. Foliage and trees

### 3.1 Rules shared by all foliage

- All foliage is 1/16 m voxels built with `flora.gd` operations (`oak` :32, `birch` :63, `pine` :85, `dead` :105,
  `bush` :123, `fern` :140, `mushrooms` :152, `stump` :173, `fallen_log` :189, `boulder` :203) or new operations in
  the same style, then meshed once per variant.
- Instances keep the grid: positions snapped to 1/16 m, rotations in 90° steps only, mirroring allowed, no non-uniform
  scale. Size variety comes from variants, not scaling.
- Leaf and grass voxels keep their surface kinds (LEAF, GRASS, HANG) so `voxel.gdshader` sway and translucency run on
  merged meshes too (sway is computed from world position).
- Trees follow STYLE_RULES §10 heights (oak 46-72 voxels, birch 72-108, pine 92-138, dead 50-80), T1 trunk spacing
  (r1 + r2 + 11, at least 17 voxels) and T2 canopy clearance (30 voxels over paths).

### 3.2 Trees: clustered, layered

- Trees are placed in **clusters**, not singly: a cluster is 3-9 trees of one or two species around a seed point,
  with a mature tree, younger trees on the sunny side and a shrub skirt. Lone trees are allowed only as deliberate
  landmarks (a field oak, a hanging tree).
- **Wood edges are layered:** 2-4 m of bramble and hazel shrubs, then 4-8 m of saplings and young birch, then the
  mature canopy. A wood edge is never a wall of identical trunks.
- **Canopies are layered:** each variant has 2-3 leaf masses at different heights with visible gaps and darker
  undersides (shade one step darker on downward faces), so silhouettes pass the STYLE_RULES silhouette test on 3 axes.
- LOD:
  - LOD0, ≤64 m: MultiMesh per (64 m cell, variant), at most 4 variants per cell (chosen by biome and cluster).
  - LOD1, 64-192 m: one merged static mesh per 64 m cell, built from variants resampled to 1/4 m (mode filter on 4³
    blocks); about 1/16 of LOD0 faces.
  - LOD2, beyond 192 m: canopy blobs baked into F tiles.
  - Shadows: LOD0 and LOD1 cast shadows; because LOD1 ends at 192 m and the High shadow distance is 150 m, tree
    shadows fall in the nearer splits only. If the counter shows tree shadows above budget, LOD1 cells switch to
    `SHADOW_CASTING_SETTING_OFF` first.

### 3.3 Hedgerows, walls and crops

- **Hedgerows:** 4 m modules (64 voxels long), 1.2-1.8 m tall (19-29 voxels), 1.0 m thick (16 voxels), leaf clump
  cell 9 (STYLE_RULES §10), hawthorn and hazel shades, a standard tree every 20-40 m, gaps with a stile or a field gate.
  Built into the tile dressing volume, so a whole tile of hedges is one mesh.
- **Dry-stone walls:** 4 m modules, 0.9-1.2 m tall (14-19 voxels), 0.6 m base tapering to 0.4 m, `masonry.rubble`
  coursing, a coping of upright stones, through-stones every 1 m, moss on the shaded face. Also in the dressing volume.
- **Crops:** MultiMesh per (32 m tile, crop variant) within 96 m, row-aligned to field edges, no shadows. Beyond 96 m
  the field soil colour and stripe pattern in the macro terrain carry the field.

### 3.4 Ground cover

- Cover is **clumps**, never single columns: each variant is a 2 m × 2 m patch holding 3-6 clumps; each clump is one
  connected component of at least 12 voxels, footprint at least 3 × 3, 2-6 voxels tall.
- MultiMesh per (32 m tile, cover family): grass, flowers, ferns and reeds. Within 48 m; visibility fade margin 8 m
  (`visibility_range_end_margin`, fade mode SELF) so there is no hard line. No shadows.
- Placement: Poisson-disc in 2 m cells by `STREAM_CNT_FLORA`, density from the field (meadow 70-90% of cells, pasture
  40-60%, wood floor 30-50% ferns and moss, road verges 80% short grass), never on road ruts, never across a step
  edge (2.3).
- Beyond 48 m the macro top shade carries the meadow tone; the two must match within one ramp step (screenshot check).

### 3.5 Variant counts

| Family | Variants | Notes |
|---|---|---|
| Trees | 22 | oak 5, birch 3, pine 4, apple 3, willow 2, alder 2, dead or snag 2, sapling 1 |
| Shrubs | 6 | hawthorn 2, hazel 2, bramble 2 |
| Hedge and wall modules | 10 | hedge straight (3 heights), hedge corner, hedge stile, hedge gate; wall straight, wall corner, wall gap, wall stile |
| Crops | 8 | wheat green, wheat ripe, barley, cabbage rows, bean poles, turnips, flax, stubble |
| Ground cover | 22 | grass 8, flower 4, fern 3, reed 2, clover 2, pebble and stone 3 |
| Total | 68 | each meshed once at LOD0 and, for trees and shrubs, at LOD1 |

### 3.6 Draw-call budget: 350 at 1080p High

Assumed view: the slice road with Belorgard in view behind, noon, clear weather, GraphicsQuality High (MSAA 2X, PSSM
4 splits, shadow distance 150 m, SSAO on, max 4 shadowed omnis; `graphics_quality.gd:78-91`). "Shadow" counts
caster draws over all splits.

| Category | Main | Shadow | Total |
|---|---|---|---|
| Terrain near tiles (32 m, ~18 in view) | 18 | 30 | 48 |
| Terrain far tiles (128 m, 1 m cells) | 10 | 0 | 10 |
| Horizon ring sectors | 4 | 0 | 4 |
| Water (river, millpond, brook, falls) | 3 | 0 | 3 |
| Belorgard, re-chunked to 16 m render chunks (from 572 to 42; ~28 in view, plus glow surfaces) | 34 | 28 | 62 |
| Vignettes (one mesh each, ~12 in view; glow surface when lit) | 12 | 8 | 20 |
| Tile dressing volumes (hedges, walls, bank stones; one per tile) | 6 | 6 | 12 |
| Trees LOD0 MultiMesh (≤64 m) | 16 | 16 | 32 |
| Trees LOD1 merged cells (64-192 m) | 10 | 8 | 18 |
| Crops MultiMesh (≤96 m) | 6 | 0 | 6 |
| Ground cover MultiMesh (≤48 m, 3 families × ~5 tiles) | 15 | 0 | 15 |
| Characters, mounts, carts (reserve; needs rig batching from the Gear and AI specs) | 40 | 20 | 60 |
| Held items, particles, decals, matter FX | 10 | 0 | 10 |
| UI (HUD, compass, prompts) | 20 | 0 | 20 |
| Sky, environment, post | 3 | 0 | 3 |
| **Subtotal** | **207** | **116** | **323** |
| Headroom | | | 27 |
| **Cap** | | | **350** |

How to measure:
1. **Calibrate the counter first.** In a test scene with 100 identical voxel cubes, read
   `RENDER_TOTAL_DRAW_CALLS_IN_FRAME` with shadows off, then with one directional shadow, then with SSAO. This shows
   whether Forward+ depth prepass and each PSSM split add draws per instance. Record the multipliers in
   `docs/visual-audit/world/README.md` and rescale this table if the prepass doubles opaque draws.
2. **Per-category breakdown.** A debug action `world_draw_breakdown` (added to `data/input/actions.json`, not a
   hard-coded key) hides each category in turn for one frame and logs the counter delta.
3. **Fixed path.** The 30-second camera path from section 6.3, 1080p High, reports p50 frame time, 1% low and max
   draw calls, as the handoff requires.

If the cap is exceeded, cut in this order: tree shadows to split 1 only; LOD0 tree range 64 to 48 m; Belorgard glow
surfaces merged; cover range 48 to 40 m. Never cut vignette density.

---

## 4. Shader and atmosphere

### 4.1 `voxel.gdshader` changes

1. **Per-kind surface table** replacing the single roughness and specular at lines 107-108:

   | Kind | Roughness | Specular | Extra |
   |---|---|---|---|
   | MATTE, CLOTH, SOIL, MUD | 0.95 | 0.18 | |
   | GRASS, LEAF, HANG | 0.82 | 0.30 | translucency as now |
   | STONE | 0.88 | 0.28 | |
   | WOOD | 0.80 | 0.30 | |
   | METAL | 0.32 | 0.85 | glint lobe (item 2), `METALLIC` 0.5 |
   | GLASS | 0.08 | 1.0 | |
   | SKIN | 0.70 | 0.35 | |
   | SEEP | 0.40 | 0.55 | always slightly wet |

2. **Metal glints.** In `light()`, for METAL add a narrow Blinn lobe (`pow(n_dot_h, 96.0) * 1.6 * sun colour`) on top
   of the normal specular. On a flat-shaded voxel face this produces one bright flash per face as the view crosses the
   reflection angle: a glint, not a sheen. Applies to iron fittings, bridge chains, gear (shared with the Gear spec).
3. **Fix the WET clamp** at line 113: `clamp(int(kind + 0.5), 0, 12)`.
4. **Crevice AO in sunlight.** Replace lines 138-139 with
   `float c = pow(COLOR.a, crevice_gamma); AO = mix(1.0, mix(sky_floor, 1.0, c), sky_occlusion); AO_LIGHT_AFFECT = crevice_light;`
   with `crevice_gamma` 1.4 and `crevice_light` 0.25. The baked 4-level AO then darkens creases a little in direct
   sun too.
5. **Warm bounce.** Add a ground-bounce term to ambient for faces with `NORMAL.y < 0`: `bounce_color` (global,
   default `#8a6a3c`) × `bounce_strength` 0.12 × sun energy. Eaves, bridge arches and canopy undersides get warm
   shade instead of grey.
6. **Step-face darkening** is baked in vertex colour by the macro mesher (2.2 rule 9), not computed in the shader.
7. Keep wind sway (69-101), leaf translucency and the wetness grid unchanged.
8. **Apply this material to the stamped hamlet when it is mounted in the valley** (section 6), so terrain, thatch and
   trees there get sway, translucency and wetness. `hamlet_demo.gd` itself stays read-only.

### 4.2 `AtmosphereRig` changes

| Setting | Noon (clear) | Golden hour (clear) | Current |
|---|---|---|---|
| Sun elevation | 56-62° | 6-14° | 8-66° range |
| Sun colour | `#fff1d0` | `#ffb867` | `#ffe5a6`; golden `#ffab58` at 0.75 |
| Sun energy | 1.85 | 1.55 (× 0.84, not × 0.78) | 1.92; × 0.78 |
| Fill light | `#cfe0ff` 0.22 (cool sky fill against warm sun) | `#9fb4d8` 0.18 | `#e8c894` 0.30 |
| Ambient energy | 0.60 | 0.52 | 0.66 |
| SSAO radius / intensity | 0.50 / 1.0 | 0.50 / 1.1 | 0.85 / 1.35 |
| Fog density | 0.00055 | 0.00070 | 0.00055 |
| Fog colour | `#cfe2f0` | `#f2d2a8` | `#cfe2f0` |
| Fog sun scatter | 0.08 | 0.25 | per state |
| Aerial perspective | 0.45 | 0.50 | 0.45 |
| Bounce colour (4.1 item 5) | `#8a6a3c` | `#b07840` | new |
| Shadow max distance | from GraphicsQuality (150 m on High) | same | rig hard-codes 120 m at :64 |

- The cool fill against a warm sun gives the colour contrast that makes golden hour read as golden rather than
  orange. Overcast stays teal-grey, never flat grey (STYLE_RULES §5 L4).
- Remove the hard-coded shadow distance at `atmosphere_rig.gd:64`; read `shadow_max_distance` from the current
  GraphicsQuality preset.
- Clean distance haze: no height fog on clear days (height fog banding over stepped terrain reads as stripes); fog
  depth only, plus the pre-hazed colours in F and H tiers.
- Emit the new globals (`bounce_color`, `bounce_strength`) the same way the rig already emits `sun_dir`, `sky_sun` and
  `wind`.

### 4.3 What replaces `terrain_splat_organic`

- The macro tiles render with `voxel.gdshader` (vertex colour, AO, surface kind). `terrain_splat_organic.gdshader`,
  the smooth chunk build, `build_mountain_vista_skirt` and the smooth `OrganicFoliageScatter` meshes stay behind the
  switch until the gates pass, then are deleted in one commit.
- **Switch:** host pref `world.terrain_mode` in `host_prefs.cfg` (`game/core/client_prefs_store.gd:269`,
  `set_host_pref`). It is world-level, not per player, so it is a host pref. Values: `organic` (current), `voxel_slice`
  (macro terrain inside the slice rectangle, current terrain elsewhere), `voxel` (whole basin). A command-line flag
  `--terrain-mode=<value>` overrides it for captures. Default stays `organic` until the slice gate passes, then
  becomes `voxel_slice`, then `voxel` after the basin gate.
- While `organic` is selected, the foliage scatter's raw `RandomNumberGenerator` use is still a rule break; switch
  those eleven sites to `RealmRng.draw_f01` keyed by item index in the same change that adds the switch, so the old
  path is deterministic until it is deleted.

---

## 5. World grammar outside towns

### 5.1 Vignette catalogue (27 types)

Footprints are in metres (base voxels in brackets where builders take voxels). "Hooks" are markers the AI spec can
use; this spec defines only their names and positions (5.3). Builder references are existing code to call, not edit.

| # | Vignette | Footprint | Build notes (reuse) | Register | Biome fit | Hooks |
|---|---|---|---|---|---|---|
| 1 | Milestone | 1 × 1 | `caravan_voxel_builder.gd:543` `_build_road_milestone`; imperial lettering facing the road, upright and readable; moss on the shaded side | regal | all lowland | `traveller_rest` (sit on base) |
| 2 | Junction signpost | 2 × 2 | `caravan_voxel_builder.gd:528` `_build_roadside_signpost`, or `region_structures.gd:441` `_signpost`; arms name real destinations from the road graph | whimsical | all | `traveller_pause`, `cart_stop` |
| 3 | Wayside shrine | 3 × 3 | `hamlet_realizer.gd:550` `_shrine` (stepped base, oak post, shingle hood), flower clumps per 3.4 | regal | temperate_meadow, mixed_forest, pine_upland | `pray` ×1, `offering_spot` |
| 4 | Stone bridge | road width + 2 × river half-width | `bridge_voxel_builder.gd` (`plan_for` :268, `build` :294) or `m4_structure_builder.gd:3239` `_build_bridge`; do not call `_fill_river_bed_and_water` (:516), the macro terrain owns the bed | regal | river crossings | `toll_or_guard_post`, `fish_from_parapet`, `patrol_point` |
| 5 | Timber footbridge | 3 × (brook width + 3) | `region_structures.gd:196` `_bridge`, timber variant; plank deck, post handrail | whimsical | brooks | `patrol_point`, `wildlife_drink` downstream |
| 6 | Watermill | 16 × 12 | `m4_structure_builder.gd:2230` `_build_watermill`; wheel set in a leat from the pond, sacks and cart in the yard | regal | river, lakeland | `work_station:miller`, `cart_stop`, `sit` ×2 |
| 7 | Orchard plot | 20 × 16 | apple variants (3.5) in rows of 4-6 m, ladders, baskets (`region_structures.gd` `_barrel`), windfall clumps | whimsical | temperate_meadow, mixed_forest | `work_station:picker` ×2, `wildlife_spawn:crow_murder` (rare) |
| 8 | Field corner with scarecrow | 6 × 6 | `region_structures.gd:250` `_farm`, `:305` `_scarecrow`; hedge gate beside it | whimsical (dark at night: `scarecrow_thing` in `data/monsters/species.json`) | farmland | `work_station:farmhand`, `night_spawn:scarecrow_thing` (dark register only) |
| 9 | Hay rick and wain | 8 × 6 | new rick operation (thatch ramp, stepped dome), `region_structures.gd:353` `_cart` | whimsical | farmland | `work_station:farmhand`, `sit`, `hide_spot` |
| 10 | Beehive garden | 6 × 5 | new skep operation (straw ramp coils on a plank bench), lavender clumps | whimsical | temperate_meadow | `work_station:beekeeper`, `ambient:bees` |
| 11 | Shepherd fold | 12 × 12 | dry-stone ring (3.3) with a hurdle gate, shepherd hut (`shepherd_hut` in `data/biomes/_pois.json`) | serious | upland pasture | `graze_area`, `work_station:shepherd`, `wildlife_threat:wolf` |
| 12 | Travelling cart rest | 10 × 8 | `caravan_voxel_builder.gd` covered trade wagon, `_build_tether_post_and_trough` :1048, `_build_camp_brazier_and_tripod` :1000; suppress its ground painting (`_paint_cobble_highway_x` :470, `_scatter_verge_flora` :501) | whimsical | all roads | `traveller_rest` ×3, `campfire`, `cart_stop`, `trade_spot` |
| 13 | Roadside well and trough | 4 × 4 | `region_structures.gd:327` `_well` or `hamlet_realizer.gd:494` `_well` | regal | all lowland | `drink`, `water_fetch`, `cart_stop` |
| 14 | Woodcutter's camp | 12 × 10 | `backlog_pois_builder.gd:463` `_build_woodcutters_camp` (sawbuck :1231, chopping block :1247, log stack :1259) or `region_structures.gd:377` `_lumber_camp` | serious | wood edges | `work_station:woodcutter` ×2, `sit`, `campfire` |
| 15 | Charcoal clearing | 14 × 14 | `backlog_pois_builder.gd:602` `_build_charcoal_burners_clearing` (smoulder via MatterSim) or `m4_structure_builder.gd:2928` | serious | mixed_forest, deepwood | `work_station:collier`, `campfire`, `smoke_source` |
| 16 | Hunter's lean-to | 6 × 5 | lean-to frame plus `backlog_pois_builder.gd` skinning and antler racks (from `_build_hunting_lodge` :719) | serious | deepwood, pine_upland | `work_station:hunter`, `sit`, `wildlife_spawn:wolf` nearby |
| 17 | Fallen-tree detour | 16 × 6 | `flora.gd:189` `fallen_log` (large) plus `stump` :173, sawn sections, a trodden bypass strip in the terrain colour | serious | all wooded roads | `path_detour`, `ambush_point` (bandit) |
| 18 | Ruined watchtower | 12 × 12 | `m5_structure_builder.gd:1399` `_build_watchtower` stone variant, then decay (`hamlet_realizer.gd` `_decay`); rubble cone, ivy | serious | crags, borders | `lookout`, `patrol_point`, `lair_entry` (AI decides tenants) |
| 19 | Bandit camp (hidden near road) | 18 × 14 | `m5_dark_builders.gd:373` `build_bandit_hideout` or `caravan_voxel_builder.gd:391` laager; screened from the road by shrubs | dark | wooded roads | `campfire`, `guard_post` ×2, `ambush_point`, `loot_cache`, `spawn:bandit` |
| 20 | Barrow approach | 20 × 12 | `m5_structure_builder.gd:1972` `_build_barrow` mouth plus a stone avenue (`region_structures.gd:460` `_stones`), dead grass, cold light inside only (L1) | dark | downs, crags | `lair_entry`, `spawn:barrow_wight` (night), `pray` (offerings at the kerb) |
| 21 | Gallows crossroads | 10 × 10 | `m5_dark_builders.gd:10` `build_gallows`, `:50` `build_gibbet`; gore follows the `gameplay.gore` pref (exported as `content.gore`, `client_prefs_store.gd:499`; with split screen, use the strictest setting among local players) through the existing `_dress_gallows_drop` gore levels; crows | dark | crossroads, `gallows_hill` and `gibbet_cage` in `_pois.json` | `spawn:crow_murder`, `night_ambient`, `guard_post` |
| 22 | Burned croft | 10 × 8 | `cottage_builder.gd` cottage, then `hamlet_realizer.gd` `_burn` and `_decay`; charred frame, cold hearth | dark | farmland edges | `loot_cache`, `rumour_spot`, `spawn:giant_rat` |
| 23 | Standing stones or fairy ring | 10 × 10 | `region_structures.gd:460` `_stones`; fairy ring from `flora.gd:152` `mushrooms` in a closed ring | whimsical (stones: regal) | meadow, deepwood | `pray`, `ambient:wisps` (night) |
| 24 | Fishing jetty | 8 × 4 | `region_structures.gd:75` `_dock`, `_rowboat`, nets on poles | whimsical | river, lakeland | `work_station:fisher`, `sit` ×2 |
| 25 | Toll gate | 8 × 6 | `bridge_voxel_builder.gd` pontage toll gate diorama (:1146 area) | serious | bridges, borders | `guard_post`, `toll_spot`, `cart_stop` |
| 26 | Hanging tree | 8 × 8 | `flora.gd:105` `dead` (large), rope and empty noose, ravens; no body at gore `off` | dark | crossroads, deepwood edges | `spawn:crow_murder`, `night_ambient` |
| 27 | Roadside campfire | 5 × 5 | stone ring and log seats (`backlog_pois_builder.gd` log stack :1259), `caravan_voxel_builder.gd:1000` brazier and tripod; ash patch is a cover clump, not loose voxels | serious | all roads | `campfire`, `sit` ×3, `traveller_rest` |

Linear dressings (dry-stone walls, hedgerows, field banks, retaining walls) are **not** vignettes for the gap rule;
they are continuous and would make the rule meaningless. They count as features for the off-road cell rule (5.2).

Every vignette builder call runs with ground painting disabled. If a builder cannot skip its ground pass, the wrapper
clears ground-group voxels below its floor before meshing and the island check (2.3) runs on the result.

### 5.2 Placement rules

1. **Road gap.** Along every road spline, the largest arc-length gap between consecutive vignettes (counted when the
   vignette footprint is within 25 m of the spline) is 75 m or less, both sides combined. Target spacing 45-75 m in
   open country; 25-45 m within 300 m of a settlement.
2. **No repeat.** No vignette type appears twice within 150 m (Euclidean, measured between footprint centres,
   across roads).
3. **No bare cells.** Every 50 m × 50 m cell (world-aligned grid) whose centre is more than 12 m from a road spline
   holds at least one feature (tree cluster, shrub cluster, rock outcrop, wall or hedge run of at least 6 m, crop plot
   of at least 200 m², water, or a vignette) **and** ground cover on at least 25% of the cell area outside features.
4. **Register mix.** Within any 600 m of road: at least one regal and one serious vignette; at most one dark
   vignette, and none within 200 m of a settlement edge. Host pref `content.dark_places` (`docs/BIOMES.md` §6), when
   off, replaces dark types with serious ones.
5. **Biome fit.** Types are weighted by the biome sheet of the cell (`data/biomes/*.json`); weight 0 types never
   appear.
6. **Determinism.** Placement uses RealmRng only (`game/core/rng.gd`): `entity_id` = integer hash of the road id,
   `stream` = `STREAM_WG_POI`, `key` = slot index, `n` = retry count.

Placement sketch (pseudo-GDScript, for `game/world/grammar/world_grammar.gd`):

```gdscript
func place_along_road(road: Dictionary, seed: int, placed: Array) -> void:
	var rid := road_hash(road.id)
	var s := 6.0                                   # start just outside the gate
	var slot := 0
	while s < road.length:
		var step := 45.0 + RealmRng.draw_f01(seed, rid, RealmRng.STREAM_WG_POI, slot, 0) * 30.0
		if near_settlement(road, s): step *= 0.6
		var p := road.point_at(s + step)
		var side := 1 if RealmRng.draw_chance(seed, rid, RealmRng.STREAM_WG_POI, slot, 1, 0.5) else -1
		var weights := biome_weights(p, register_budget(placed, p))
		for n in 8:                                # retries for repeat and fit
			var t := RealmRng.pick_weighted_index(weights, seed, rid, RealmRng.STREAM_WG_POI, slot, 2 + n)
			var fp := footprint_beside_road(road, s + step, side, CATALOGUE[t])
			if not repeats_within(placed, t, fp.center, 150.0) and fits_terrain(fp):
				placed.append({"type": t, "fp": fp, "road": road.id, "s": s + step})
				break
			weights[t] = 0.0
		s += step
		slot += 1
```

If no type fits after 8 retries, the slot takes a milestone or a well (types 1 and 13 are allowed to fill gaps but
still obey the 150 m rule). A post-pass computes the real gaps and inserts slots until rule 1 holds.

### 5.3 AI spawn hooks (coordination with `docs/AI_BEHAVIOR_AUDIT_SPEC.md`)

- Each vignette mesh scene carries `Marker3D` children named `hook_<kind>_<n>` with metadata
  `{ "kind": String, "slots": int, "tags": PackedStringArray, "register": String }`.
- Hook kinds used above: `traveller_rest`, `traveller_pause`, `cart_stop`, `trade_spot`, `sit`, `pray`,
  `offering_spot`, `drink`, `water_fetch`, `campfire`, `work_station:<role>`, `patrol_point`, `guard_post`,
  `toll_spot`, `lookout`, `ambush_point`, `hide_spot`, `path_detour`, `lair_entry`, `loot_cache`, `rumour_spot`,
  `graze_area`, `smoke_source`, `wildlife_spawn:<species>`, `wildlife_drink`, `wildlife_threat:<species>`,
  `spawn:<species>`, `night_spawn:<species>`, `night_ambient`, `ambient:<kind>`.
- Species named are from `data/monsters/species.json` (`wolf`, `dire_boar`, `crow_murder`, `giant_rat`,
  `barrow_wight`, `scarecrow_thing`, `bandit`). The existing valley content modules map naturally:
  `valley_road_encounters.gd` (salt caravan, road patrol, wandering minstrel) uses `cart_stop`, `traveller_rest`,
  `patrol_point`; `valley_wilderness_sites.gd` (herbalist glade, standing stone shrine, tracking blind, quarry
  outcrop) uses `work_station`, `pray`, `wildlife_spawn`.
- **Contract W-1** (requested in `docs/AI_BEHAVIOR_AUDIT_SPEC.md` §3.6): `world_grammar.gd` exposes exactly that
  schema. `get_vignette_anchors() -> Array[Dictionary]` returns `{id, type, pos, yaw, road_id, s_along_m, seats,
  fire, cart_bay, work_points}`, built from the hook markers above (`sit` → `seats`, `campfire` → `fire`,
  `cart_stop` → `cart_bay`, `work_station:<role>` → `work_points` with `kind` = role). The AI type names map to this
  catalogue as: `shrine` = 3, `cart_rest` = 12, `hunter_leanto` = 16, `charcoal` = 15, `bandit_camp` = 19 (and the
  ruined watchtower, 18, when it hosts the existing `watchtower_bandit_camp` combat anchor at (-42, 172)),
  `campfire` = 27. Other types are returned with their catalogue id as `type`. Road splines:
  `sample(road_id, s_m) -> {pos, tangent}`, `length(road_id) -> float`, `class(road_id)` returning `arterial` for
  kind 1, `lane` for `east_farmland_lane`, `trail` for kind 2 trails. Town anchors come from the town builder
  (stamped Belorgard residents' seats under 6.2b; the PBR village landmarks under 6.2a).
- This spec does not say who uses a hook, when, or how. The AI spec owns behaviour, schedules and spawn rates; the
  grammar guarantees the hooks exist, are reachable from the road on the walk mesh, and are listed per tile in a
  `get_hooks(tile)` query.

---

## 6. The first slice: 150 m × 150 m on the west road

### 6.1 Why this road

The west road (`west_bridge_mill`, points (0, 0), (-24, 2), (-46, 5), (-66, 6), (-88, 9), (-104, 24), (-148, 38),
(-204, 48), (-254, 56)) already crosses the river at the stone bridge (-66, 6), passes the millpond (-80, 28) and
watermill (-102, 26), and runs into the west woods (forest weight rises from x -124 to x -172;
`valley_landscape_builder.gd`, west woods block). It matches brief shot 09 ("outer highroad, stone bridge and
watermill") and needs the fewest new landmarks.

### 6.2 Layout plan

Coordinates are valley world metres relative to Belorgard's centre at (0, 0); +x is east, +z is south (the north
quarry road runs to negative z). Heights come from `sample_height`, quantised by 2.2.

**Slice rectangle:** x ∈ [-200, -50], z ∈ [-45, 105]. The east edge meets the Belorgard boundary (r 54).

**Cells** (50 m grid used by the bare-cell rule; columns A = x [-200, -150], B = [-150, -100], C = [-100, -50]; rows
1 = z [-45, 5], 2 = [5, 55], 3 = [55, 105]):

| Cell | Content |
|---|---|
| A1 | Wood edge (oak south of z -40, layered edge), charcoal clearing at (-182, -22) |
| A2 | Road enters the wood at (-176, 44); woodcutter's camp at (-184, 32), north verge |
| A3 | Wood edge; hunter's lean-to at (-190, 80); west end of the strip fields |
| B1 | Pasture behind dry-stone walls; Millbrook runs through; shepherd fold at (-128, -12) |
| B2 | Watermill yard (-102, 26) at the east edge; timber footbridge over Millbrook at (-126, 31); beehive garden at (-142, 46) |
| B3 | Strip fields (wheat ripe, barley, cabbage rows) in hedged plots x [-112, -170], z [58, 100]; field corner with scarecrow at (-140, 62) |
| C1 | River north reach with stepped banks and reed tiers; alder and willow clusters; one field oak at (-60, -30) |
| C2 | Stone bridge (-66, 6); millpond (-80, 28) with weir; fishing jetty (-66, 29); milestone at (-54, 9) |
| C3 | River south reach; orchard plot on the east bank x [-58, -84], z [62, 96] |

**Road:** existing spline, corridor half-width 3.3 m plus 1.5 m verges, kind 1 (wheel ruts and grass median), cobbles
only on the bridge and the first 30 m from the Belorgard gate. Road length inside the slice is about 160 m.

**River:** existing spline and widths. Reach levels: above the bridge level L0 (quantised design height at the
bridge); the millpond is held by a weir at (-88, 44) and the tailrace drops 3 steps (0.75 m) to the south reach. This
is the slice's biggest water drop, and it sits beside the mill wheel.

**Millbrook (new):** a brook 2.0-3.0 m wide from the wood at (-188, -30) through (-150, -5), (-128, 22), under the
timber footbridge at (-126, 31), then (-112, 50) into the river at (-100, 62). Two 1-step weirs at (-150, -5) and
(-112, 50). Banks stepped per 2.2 rule 7 with 1 m tiers.

**Landmark:** the watermill at (-102, 26), rebuilt as a 1/16 m voxel structure from `_build_watermill`, wheel on the
leat side facing the road so it reads from the bridge.

**Road vignettes in order** (arc length s from the Belorgard gate at (-50, 5)):

| s (m) | Vignette | Position | Gap to previous |
|---|---|---|---|
| 4 | Milestone (type 1) | (-54, 9) north verge | 4 (from gate) |
| 16 | Stone bridge (4) | (-66, 6) | 12 |
| 18 | Fishing jetty (24), 23 m off the spline | (-66, 29) | 2 |
| 60 | Watermill (6) | (-102, 26) | 42 |
| 83 | Timber footbridge (5) | (-126, 31) | 23 |
| 98 | Roadside well and trough (13) | (-140, 30) north verge | 15 |
| 100 | Beehive garden (10) | (-142, 46) south verge | 2 |
| 143 | Woodcutter's camp (14) | (-184, 32) north verge, where the road meets the wood | 43 |

The shepherd fold at (-128, -12) and the charcoal clearing, hunter's lean-to, scarecrow corner and orchard are more
than 25 m from the road, so they fill off-road cells and do not count for the gap rule.

Largest gap 43 m (17 m from the woodcutter to the slice edge); no type repeats. This is denser than open-country spacing on purpose: the slice sits within 300 m
of Belorgard (rule 5.2.1, 25-45 m). The placement engine must reproduce this layout from the seed, or the layout is
pinned as a hand-authored override file for the slice only; the gate checks the rules, not the exact list.

**Belorgard at the east edge:** two options, decided in live play (section 7.4):
- **6.2a (default for the slice):** keep the current valley village, add a gate seam at (-50, 5) with a 1/16 m
  cobble apron and a dry-stone wall end.
- **6.2b:** mount the stamped Belorgard (1664 × 1408 voxels) centred on (0, 0), loaded from a `PrefabCache` entry
  (`get_data`/`set_data`) so the 60-90 s stamp runs once, re-chunked to 16 m render chunks (42 meshes instead of 572),
  with `voxel.gdshader` applied. Its stamped ground (`BASE_H` 52 voxels = 3.25 m) is aligned with the valley knoll
  (about 3.35 m), and the stamp is rotated in 90° steps so a main-road exit faces west. This is what makes shots 07
  and 08 match the hamlet. It is behind its own host pref `world.town_mode` (`valley_pbr` | `stamped`).

### 6.3 Switch, build steps and gates for the slice

Switch: `world.terrain_mode = voxel_slice` (4.3). Outside the slice rectangle the current organic terrain renders as
before, with a 4 m skirt at the seam.

Build steps (each ends with its own check):
1. `macro_terrain_field.gd`: quantise and apply rules 2.2.1-2.2.10 inside the rectangle. Check: island count 0;
   plateau sizes ≥6; road cross-fall 0; river reach levels constant.
2. `macro_terrain_mesher.gd` and `terrain_tile_streamer.gd`: 25 N tiles (5 × 5 of 32 m covering the rectangle),
   F and H tiers as placeholders from the current vista. Check: tile hashes identical across two runs; no seam gaps.
3. `voxel.gdshader` changes (4.1) and AtmosphereRig changes (4.2). Check: noon and golden-hour captures of shot 09.
4. Foliage bank and scatter (3.2-3.5) in the slice. Check: cover and tree island and placement checks.
5. Vignettes (6.2 list) via the grammar wrappers. Check: gap, repeat and bare-cell rules.
6. Belorgard option 6.2a; 6.2b only if chosen in live play.

**Camera path for the perf gate:** start at (-20, ground + 1.7, 2) facing west; move along the road centre at
6.5 m/s to (-200, ground + 1.7, 48) (about 195 m in 30 s); 3P camera at the default offset; noon, clear, 1080p High.
Log p50 frame time, 1% low and max draw calls.

Slice gates: section 7.1 lines W1-W12, evaluated on the 25 slice tiles.

### 6.4 Scale-out

**Wave 2: the 512 m basin** (`world.terrain_mode = voxel`):
1. All 256 N tiles of the playable 512 m square generated lazily around focus points and cached.
2. F tiles (4 × 4 of 128 m) for the basin and out to 1 km; H ring to 2 km replacing `build_mountain_vista_skirt`.
3. Grammar placement on all six roads. Order: `south_watchtower_switchback` first (shot 10: deepwood, wayside shrine,
   ruined watchtower on the crag at (-42, 172), barrow at (-14, 136)), then `east_caravan_highroad` (fills the 166 m
   gap), `north_quarry_road`, `east_farmland_lane`, `deepwood_glade_trail`, and the rest of `west_bridge_mill`.
4. The waterfall at (-82, -170) rebuilt per 2.2 rule 8.
5. PBR landmark boxes replaced by 1/16 m voxel builds: smithy, granary, tavern and market cross from
   `m4_structure_builder.gd`; quarry head; barn.
6. Gates per 128 m tile (16 tiles in the basin), as the handoff requires.

**Wave 3: beyond 512 m** (not scheduled by this spec): move N and F tiers to the native `TerrainStreamer` at macro
scale once four native gaps are closed: render greedy meshing, section merging to cut draws, cover placed as clumps
across the LOD band, and `place_prefab` plus `PrefabCache` consumption. These are `gdx/` changes and need an owner
assigned by the lead.

**Delete after the basin gate passes:** `terrain_splat_organic.gdshader`, the smooth chunk build in
`valley_landscape_builder.gd` (keep `sample_height` and the splines as the design field), `build_mountain_vista_skirt`,
the smooth mesh paths in `organic_foliage_scatter.gd`, and the PBR `_MaterialBatcher` architecture.

---

## 7. Acceptance

### 7.1 World gate lines

All script lines print a single `key=value` line so CI and the capture tool can parse them. Tests live under
`game/tests/world/`. Slice: evaluated on the 25 slice tiles. Basin: evaluated per 128 m tile.

| ID | Line | How it is checked |
|---|---|---|
| W1 | A connected-component check finds 0 single-voxel islands in the terrain and ground-cover layer. Architecture is exempt. Prints `islands_terrain=0 islands_cover=0 floating_cover=0` per tile. | `test_terrain_islands.gd` (2.3) over macro tiles, tile dressing volumes, vignette volumes and all 22 cover variants; plus the per-instance plateau test. |
| W2 | Along road splines the largest gap between vignettes is 75 m or less. Prints `max_gap_m=<n>` with n ≤ 75. | `test_world_grammar.gd` walks each spline in 1 m steps. |
| W3 | No vignette type repeats within 150 m. Prints `min_same_type_m=<n>` with n ≥ 150. | same test |
| W4 | No 50 m × 50 m cell away from roads is bare ground only. Prints `bare_cells=0`. | same test, rule 5.2.3 |
| W5 | Same seed gives the same world. Prints `tile_hash_diffs=0` for two builds of every tile (heights, materials, instance lists, vignette list). | `test_world_determinism.gd` |
| W6 | New world code calls no raw RNG. `grep -rnE "RandomNumberGenerator|randf|randi" game/world/terrain game/world/grammar` returns nothing. | CI grep |
| W7 | Streaming leaves no orphan nodes. Prints `orphan_delta=0` after the camera path out and back. | `Performance.OBJECT_ORPHAN_NODE_COUNT` before and after |
| W8 | No tier seams. Prints `seam_gaps=0` (no border cell where the lower tier is above the upper tier or where a gap opens). | height comparison along tile borders |
| W9 | Walkable. `NavPhysicsWalker` walks the road centre from (-50, 5) to (-200, 48) with `stuck=0 levitation=0`; of 200 seeded off-road points not marked cliff or water, at least 190 are reachable from the road. | walker test, as `docs/HAMLET.md` NAV gates do |
| W10 | Switch works both ways. With `world.terrain_mode=organic` the existing valley tests pass unchanged; with `voxel_slice` the slice loads and W1-W9 pass. | run both |
| W11 | Draw calls on the 30-s path at 1080p High: `max_draw_calls<=350`. | F3 counter logged on the path (3.6) |
| W12 | Frame time on the 30-s path at 1080p High on Aaron's PC: 1% low ≥ 60 FPS. **VERIFY IN LIVE PLAY.** | perf log on the path |
| W13 | Path colour speckle is reported, not gated: share of road and lane top cells whose shade differs from all 4 neighbours, `speckle_pct=<n>`, target ≤2%. | macro field scan |

### 7.2 Screenshot lines (handoff World gate)

"Brief shots 07 to 10 look as whimsical and lived-in as the preset hamlet, at noon and at golden hour." This line is
a screenshot judgement and is **VERIFY IN LIVE PLAY**. Captures come from the real scenes through
`tools/visual_audit/capture_contact_sheet.gd` (not the `capture_*_showcase.gd` scripts), saved to
`docs/visual-audit/world/before/` and `docs/visual-audit/world/after/` with a README listing time, weather, quality
preset and switch values.

| Shot | Scene and camera | Noon 12:00 | Golden hour 17:30 | What must be visible |
|---|---|---|---|---|
| 07 | Belorgard square, over-the-shoulder | yes | yes | Residents on schedules; no kiosk poles or billboard spam; voxel shader sway on thatch and trees (6.2b only). |
| 08 | Cottage and Sunken Flagon close-up | yes | yes | Frame-first craft; zero lone 1/16 m cubes on the ground (W1 covers the stamped ground only if 6.2b is taken; otherwise it is a visual check). |
| 09 | West road at (-52, ground + 1.7, 8), looking west-south-west at the bridge and mill | yes | yes | Stone bridge, watermill wheel, Millbrook footbridge, dry-stone walls, hedgerows, milestone, strip fields, a traveller or cart (AI gate), no bare lawn. |
| 10 | South switchback at (-14, ground + 1.7, 126), looking toward the crag (-42, 172) (Wave 2) | yes | yes | Layered clustered canopies, stepped cliffs and trail, wayside shrine, ruined watchtower, golden light, clean haze. |

Each shot is also captured once with `world.terrain_mode=organic` as the "before" pair.

### 7.3 Verify in live play

1. Whether the current foliage disappears beyond about 80 m from the valley centre (1.3, foliage culling).
2. The F3 draw-call reading in `hamlet_demo` on the green (1.5), and the counter calibration (3.6 step 1).
3. Whether 0.25 m terraces read as deliberate at 3P camera height or as stairs; if stairs, raise the meadow minimum
   plateau depth from 4 to 6 cells (1.5 m) before changing the macro size.
4. Macro mesher time per tile (target ≤12 ms on a worker) and total vertex count (target ≤1.2 M for N tiers).
5. Whether the cover fade at 48 m is visible as a line at golden hour (low sun lengthens shadows and shows the edge).
6. Metal glint strength (1.6 multiplier) on bridge chains and gear: a flash per face, not constant shine.
7. Crevice light affect 0.25: enough diorama depth at noon without muddy shade.
8. Golden-hour sun energy 1.55 with cool fill 0.18: warm, not orange.
9. 1% low ≥ 60 FPS on the 30-s path at 1080p High.
10. Shots 07-10 at noon and golden hour side by side with the hamlet references.

### 7.4 Decisions for the local session in live play

1. Belorgard in the valley: keep the PBR village with a seam (6.2a) or mount the stamped hamlet (6.2b). Shots 07 and
   08 only match the hamlet with 6.2b.
2. Meadow terrace depth (4 vs 6 cells) after seeing item 3 above.
3. Whether the slice vignette list is reproduced by the seeded engine or pinned as a hand-authored slice override.
4. Whether the counter calibration shows a depth-prepass doubling; if yes, apply the cut order in 3.6 before Wave 2.
5. Who owns the native `gdx/` work for Wave 3 (render greedy meshing, section merging, cover across LOD, prefabs).
6. Where the first AI road gate runs. The AI spec probes `east_caravan_highroad` at s = 60 m (its AI-9 gate and
   capture C5 need a cart-rest vignette there); this slice is on the west road. Either the AI probe moves to the west
   road for Wave 1, or the east highroad gets grammar placement (at least a cart rest and a campfire) ahead of the
   rest of Wave 2.

---

## Appendix A: new files planned (World track)

| File | Purpose |
|---|---|
| `game/world/terrain/macro_terrain_field.gd` | Design field sampling, quantisation, smoothing rules 2.2 |
| `game/world/terrain/macro_terrain_mesher.gd` | Greedy heightfield mesher with 4-level AO, N/F/H tiers |
| `game/world/terrain/terrain_tile_streamer.gd` | Focus-point tile manager, worker queue, cache, seams |
| `game/world/foliage/voxel_flora_bank.gd` | 68 variants built with `flora.gd` operations, LOD0 and LOD1 meshes, cached |
| `game/world/foliage/voxel_cover_scatter.gd` | Cover, crop and tree MultiMesh per tile and cell |
| `game/world/grammar/world_grammar.gd` | Road-spline vignette placement, bare-cell fill, hooks query |
| `game/world/grammar/vignette_catalogue.gd` | The 27-type table (footprint, weights, register, biome weights) |
| `game/world/grammar/vignette_builders.gd` | Wrappers calling existing builders with ground painting off |
| `game/tests/world/test_terrain_islands.gd`, `test_world_grammar.gd`, `test_world_determinism.gd` | Gate lines W1-W9 |

New input actions (`world_draw_breakdown`, `world_tile_overlay`) go in `data/input/actions.json`, not in code.

## Appendix B: invariants this spec keeps

- Per player slot: focus points come from every local player; no player singleton.
- Input only through `data/input/actions.json`.
- Deterministic RealmRng and integer hashes; no raw `randf`/`randi`/`RandomNumberGenerator` in new code.
- Upright text: milestone and signpost lettering faces the road and reads left to right from the road side.
- WCAG 4.5:1 applies to any world label or prompt drawn by UI (owned by `docs/UI_STYLE.md`).
- No orphan nodes: every streamed tile is freed with `queue_free()` and W7 checks it.

## 8. Decisions taken by the World track while building (one line each)

1. The first slice is the **east** highroad from the crossroads (the owner's complaint is about 130 to 220 m on it), not the west road of section 6.
2. The 512 m basin is built whole at load as 64 static 64 m tiles; there is **no terrain streaming**, so there is no streaming hitch to measure. Section 2.6's tile manager is not built.
3. Terrain cells are 0.25 m; step height follows slope (0.25 m on flats and road beds, 0.5 m, 1.0 m, 1.5 m on cliffs). Road beds are flat across the carriageway.
4. `world.terrain_mode` is `voxel` (default) or `organic`; `world.town_mode` is `voxel` (default, needs voxel terrain) or `pbr`. Each resolves from `opts`, then `-- terrain_mode=` / `-- town_mode=` on the command line, then `ValleyWorld.default_terrain_mode` / `default_town_mode` (the host pref row sets these).
5. All ground queries (`sample_grid_height`, `ground_y_at`) and the collision heightmap (0.5 m grid) answer from the voxel field, so other tracks' props and NPCs stand on the voxel ground without changes.
6. Trees are the hamlet's `Flora` trees, re-meshed greedy at 1/8 m near and 1/4 m beyond 200 m, instanced per 128 m region; they turn only in quarter turns. Tree shadows are on within 72 m of a local player's camera.
7. Ground cover is 2 m patches of connected tufts (never single columns), instanced per 64 m tile with a 66 m visibility range and no shadows.
8. Buildings, vignette props and landmark craft are merged into one mesh per 64 m tile (one opaque and one glow surface). Every site gets a level terrain pad with a 3 m stepped apron.
9. Vignette yaw is snapped to quarter turns so props share the voxel grid; positions are exactly the planner's.
10. The day clock lives in `AtmosphereRig`: 30 real minutes per day, start 08:30. `data/ai/valley_clock.json` (scale 20, start 08:00) disagrees; see the requests file.
11. The valley's light rig is about 3.6 times brighter on a sunlit flat than the hamlet set, so overworld voxel materials use `albedo_gain = 0.5` (new uniform in `voxel.gdshader`, default 1.0) instead of retuning the rig under the Gear track's characters.
12. Shot 10 is redefined in `tools/visual_audit/shots.json` (Deepwood trail, fallen-tree detour, standing stones beyond): the shrine and the watchtower are 180 m apart, and the 25 m spacing rule leaves no room for a second shrine on that trail.
13. The Deepwood wolf-pack anchor moved 4 m back along the trail, (108, 136) to (105, 133.3), so it is 26 m from both the fallen-tree detour and the standing stones (the `road_vignettes` minimum is 25 m).
14. Water in voxel mode is one stepped mesh on the 0.5 m lattice with its own shader (`game/world/grammar/voxel_water.gdshader`); the falls are a sheet over the terraced cliff with voxel streaks dropping down each riser.
15. The valley's ground-confetti dump is a 64 m window at 1/16 m (`game/tests/world/valley_confetti_probe.gd`), because the whole basin does not fit one volume.

Round two (the smooth path is gone; decision 4 is void):

16. The heightfield terrain, the PBR town, the organic foliage scatter in the valley and the switches `world.terrain_mode` / `world.town_mode` are deleted; the voxel build is the only valley.
17. Belorgard is one planned hamlet (`valley_site_plan.gd`): eleven buildings on rectangular lots round a paved square 41 m by 35 m, each prefab placed by hand; nothing in the town is scattered.
18. Town roads, the square and the highroad are terrain cells with a 2-bit state (plain, wheel line, mossy, soot) drawn by `voxel_terrain.gdshader` at 1/16 m: setts with joints in concentric courses, flag courses, kerbs, puddles; no extra geometry.
19. The whole town is one craft chunk (one opaque mesh, one glow mesh without shadows); other craft stays one chunk per 64 m tile.
20. Seats and tables at the AI anchors stay the AI track's own merged furniture mesh (`AiProps.build_furniture`), which is already voxel-scale; World builds the stalls, forge yard, training yard, well and paving under them and does not draw a second set (it would z-fight).
21. The tavern is the M4 prefab with its own interior and an open door (a 0.28 m by 1.625 m capsule passes it; floor 0.44 m above the forecourt); World adds no furniture inside and the AI evening crowd stays on the forecourt until AI moves its seats.
22. The watermill stands on a stone quay with a race under its wheel and a dam upstream, the falls have a rock spit, the jetty and bridge are craft with deck collision: every landmark approach point is dry.
23. The wayside shrine landmark moved 10 m north of the east highroad, to (88, -16).
24. The east highroad crosses the millpond inlet on a causeway (road bed never below water level + 0.7 m).
25. Day length is 30 real minutes (the rig's `time.day_length_min`); `data/ai/valley_clock.json` `time_scale` is 48 to match. `AtmosphereRig.get_day()` counts midnights.
26. Trees are instanced at 1.36 (the valley hero's stretch), with no leaf under 2.55 m; every tree, rock, thicket and deadfall has box colliders (`VoxelFloraBank.boxes_of`) on shape owners of one body per 128 m region.
27. Grass is five forms and two flower forms, tinted per patch nine tenths of the way to the ground colour under it; a 64 m tile draws three forms and one flower form.
28. Craft collision shapes take `backface_collision`; prefab meshes and collision are centred on their site (the offset `VoxelVolume.build_mesh` takes is in voxels: round one passed metres and every prefab stood half its size off its lot).
29. AI town navigation reads one box per building from `ValleyLandscapeBuilder.build_nav_footprints` (a body on no layer), not the craft trimesh.
30. The valley's rvxd dump is shared code (`game/tests/world/valley_confetti_dump.gd`) used by both the World probe and `terrain_dump_probe.gd::_valley()`; its header carries the 50 m bare-cell census.
31. P4-06 is the voxel scene budget (mesh surfaces, ranged MultiMeshes, lamps, flora, bare cells); per-frame draw calls are gated by `route_perf.gd` only.
32. Terrain tiles with under 10 m of relief are merged four to a 128 m block and cast no shadow; tiles with real relief (crag, quarry, falls) stay single and cast only within 48 m of a local camera.
33. Tree shadows come from five shadow-only MultiMeshes (one per species) refilled with the trees within 44 m of a local camera whenever a camera has moved 6 m; the per-region tree MultiMeshes never cast.
34. Undergrowth and field boundaries are one merged mesh per 128 m block; every lamp pane, ember and lit window in the valley is one glow mesh outside all shadow passes.
35. The near tree mesh is drawn to 150 m (was 200 m); craft cells cast shadows within 60 m (was 90 m).
36. The voxel field is cached in `user://cache/voxel_field_<key>.bin` (zstd), the key being a hash of the four scripts that shape it, the seed, the biome and the pads; `REALM_NO_FIELD_CACHE=1` turns it off; four files are kept.
37. The fall's face is dark river water with white ropes that crowd towards a foam band at the foot, not a pale wall; the plunge pool is darker than the river.
38. Meadow and lush ground are muted two steps towards olive; pale-barked trunks (birch) carry dark dashes; puddles on dirt are rarer and duller.
39. Belorgard's square holds five stalls, three bunting runs, a notice board, a hitching rail, flower tubs at three doors and three ringed trees (hand-planted, outside the flora scatter); plot fences are site-plan boundary runs.
40. `test_landmarks_dry.gd` is the dry-landmark gate: anchors, approach points 14 m towards the square, doors and jetty decks must be on solid ground above water with room for the capsule; the two water bodies themselves are exempt as anchors.
41. `ValleyWorld.build_timings` records the milliseconds of each build stage; the load budget is read from it.
42. The square's middle holds a stepped ashlar fountain (`market_fountain`, 4.4 m basin, lantern on the finial) on a flagged surround, with one nav box; its water is the tunic group's teals because the overworld palette kit has no water group.
43. The square is one floor at 3.25 m out to its flagged rim: its pad is the whole paved ellipse, every pad on the paving takes that height, and the square pad alone is laid over road beds (roads keep their own bed everywhere else).
44. Hedges are 2 x 2 x 2 leaf clumps in the bush shades with clumps knocked out of the faces and a ragged fern top.
45. Flora keeps off the 14 m approach to every landmark more than 20 m from the crossroads (circles of 2 m every 2 m along the line to the crossroads).
46. On the fall's face one band in three carries a white rope; the others are dark sheet with a sparse thin thread; plunge-pool foam rafts are about 2 m across and gather at the foot.
47. Grown building volumes (cottage grammar and M4 builders; M5 is not cached) are kept in `user://cache/craft_<key>.bin`, the key hashing every script under res://world plus the biome, culture and structure data; a hit is byte-identical to a fresh grow (checked for all seven cached town types). Scene ready falls from 36.4 s to 26.5 s on a warm cache.
48. The tree shadow set is written as one MultiMesh buffer per species per refresh instead of one server call per tree.

Round three (paused on the PC, finished headless in the cloud; docs/visual-audit/world/README.md "Round three"):

49. The falls drop in three sheer steps (lip, two ledges, plunge pool) split into three chutes by two rock ribs; ledge and rib jitter uses an integer hash, never sin(), so the field is the same on every C library.
50. Rock round the falls is its own material (WET, id 21): dark spray-soaked slate with moss, kept off by flora; the plunge pool throws one GPUParticles3D of white voxels (one draw call within 140 m).
51. Road beds (and their 1.5 m shoulders, off pads, off the square, off bridges) are drawn as sloped grades where a 0.25 m step falls inside a 3 m window: heights and collision keep their steps, only the drawn top is a ramp. `test_valley_ground` gates `road_ledges=0`.
52. The Sunken Flagon is a walkable 12 x 9 m hall built by a Pen (`VoxelCraft._tavern_hall`, not cached: ~1.2 s on a worker); its floor and forecourt share one level (3.0 m pad) so the door has no step.
53. World's half of the interior hand-off is `ValleyLandscapeBuilder.tavern_entry` (door, outside, inside, out_dir, yaw_out, room bounds) with `at_tavern_door()` and `in_tavern()`; the transition itself (into scenes/inn/inn_evening.tscn) is WS2's.
54. The legacy `tavern_door` anchor at (-14.5, -14.5) ("Rest at the Tavern") is left where it is: wave 7/8 station tests measure clearances from it; WS2 moves the rest interact onto `tavern_entry`.
55. Belorgard's outer ring gets four back-lot cottages (seeds 24 and 25 new, 22 and 23 reused from the craft cache), gardens, a fold, a hay rick, bee skeps and an orchard; `test_valley_ground` gates at least 110 pieces within 62 m and at most 8 bare 8 m cells.
56. The static `road_vignettes` layout reads the world grammar's seeded plan (`docs/world-grammar/valley_plan_seed1.json`), which WG-13 keeps equal to the live planner.
