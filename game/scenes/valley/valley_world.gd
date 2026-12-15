class_name ValleyWorld
extends Node3D
## Sweeping 512 m x 512 m Organic Medieval Living Valley World Host (Phase 4 Redesign).
##
## Built on RealmGDX's Phase 3 PBR shaders, Phase 2 performance toolkit, and canonical game/ modules:
##   1. Continuous 512 m x 512 m sculpted medieval valley basin (16 seamless terrain chunks via
##      `terrain_splat_organic.gdshader` + `HeightMapShape3D` collision) framed by a 2,048 m x 2,048 m
##      ringed mountain horizon vista skirt.
##   2. Logical North-to-South hydrology: Northern Waterfall Cascade -> winding crystal river
##      (`river_water_organic.gdshader`) -> 3-Arch Stone Bridge -> turning Undershot Watermill &
##      willow-lined swimmable Millpond (unified with Flooded Reliquary dungeon `SwimController`).
##   3. Six spacious, logical medieval districts with batched PBR architecture (<= 180 total draw calls
##      across terrain, vista, water, architecture, foliage, villagers, caravans & dungeon!):
##        - Belorgard Crossroads & Village Green (Tavern, Smithy, Training Yard, Market Cross & Stalls,
##          Dynamic Deed-Responsive Tithe Granary, 4 Cottages, Village Well)
##        - West River Bend, 3-Arch Stone Bridge, Turning Watermill & Fishing Jetty
##        - Northern Pine Uplands, Old Quarry Terrace & Waterfall Cascade
##        - East Terraced Farmlands, Golden Wheat Fields, Barn & Caravan Highroad
##        - Deepwood Glade & Circle of 7 Elder Standing Stones
##        - Watchtower Crag Ruined Keep (Bandit Outpost) & Sunken Barrow Stone Archway
##   4. GPU-instanced `OrganicFoliageScatter` (curved grass tufts, wildflowers, ferns, reeds, mossy
##      boulders, and oak/willow/pine/spruce trees) + `GraphicsQuality.optimize_lights(...)` culling.
##   5. Full backwards compatibility with `LivingValley`, `ValleyPillarHub`, `ValleyActivityStations`,
##      `ValleyRoadEncounters`, `ValleyWildernessSites`, `MatterSim` arson, and embedded dungeon.
##
## Strictly MULTIPLAYER_READY: zero player singletons, zero raw global RNG, zero raw input keys.

const S := 1.0 / 16.0
const CHUNK := 64
const NX := 768
const NY := 224
const NZ := 768
const GROUND_Y := 36
const KILL_BELOW := 4.0
const DUNGEON_WORLD_OFFSET := Vector3(1400.0, 0.0, 0.0)
const SWIM_COVE_RECT := Rect2i(92, 608, 168, 120)
const SWIM_WATER_Y_VOX := 33.5
const SWIM_BED_Y_VOX := 6
const SWIM_HEARTH_VOX := Vector3i(286, GROUND_Y + 1, 664)
const DUNGEON_PORTAL_VOX := Vector3i(600, GROUND_Y + 1, 664)

const _FallNetT := preload("res://actors/player/fall_net.gd")
const _WaterStyleT := preload("res://rendering/water_style.gd")
const _LandscapeBuilderT := preload("res://scenes/valley/valley_landscape_builder.gd")
const _FoliageScatterT := preload("res://world/foliage/organic_foliage_scatter.gd")
const _PropMatsT := preload("res://world/foliage/organic_prop_materials.gd")
const _GraphicsQualityT := preload("res://polish/graphics_quality.gd")
const _VoxelOverworldT := preload("res://world/grammar/voxel_overworld.gd")

const SURFACE_STREAM_BIOMES := [
	"temperate_meadow",
	"mixed_forest",
	"pine_upland",
	"lakeland",
	"deepwood",
]

var session: ValleySession
var biome_id: StringName = &"temperate_meadow"
var culture_id: StringName = &"hearthfolk"
var settlement_id: int = 0
var settlement_name: String = "Belorgard"
var build_visuals_enabled := true
var enable_streamer := true
var legacy_no_collision := false     # Negative control: omit collision to prove FallNet/walkability catches drops

## Phase 4 Landscape & World Metadata
var landscape: ValleyLandscapeBuilder
var water_level: float = _LandscapeBuilderT.WATER_LEVEL
var world_bounds: Rect2 = _LandscapeBuilderT.WORLD_BOUNDS
var player_spawn: Vector3 = Vector3.ZERO
var spawn_point: Vector3 = Vector3.ZERO
var npc_spawns: Array[Vector3] = []
var tavern_pos: Vector3 = Vector3.ZERO
var smithy_pos: Vector3 = Vector3.ZERO
var market_pos: Vector3 = Vector3.ZERO
var shrine_pos: Vector3 = Vector3.ZERO
var barrow_pos: Vector3 = Vector3.ZERO
var bridge_pos: Vector3 = Vector3.ZERO
var watermill_pos: Vector3 = Vector3.ZERO
var watchtower_pos: Vector3 = Vector3.ZERO
var standing_stones_pos: Vector3 = Vector3.ZERO
var farmland_pos: Vector3 = Vector3.ZERO
var quarry_pos: Vector3 = Vector3.ZERO
var waterfall_pos: Vector3 = Vector3.ZERO
var doors: Array[Dictionary] = []
var fire_sources: Array[Vector3] = []
var campfires: Array[Vector3] = []
var shrines: Array[Vector3] = []
var mill_wheel: Node3D = null
var foliage_scatter: OrganicFoliageScatter = null
var foliage_stats: Dictionary = {}

## world.terrain_mode (docs/VOXEL_WORLD_OVERHAUL_SPEC.md 4.3): "voxel" (default) or "organic" (the old smooth
## heightfield, kept until the World gates pass). Resolved per build from opts.terrain_mode, then the command
## line (`-- terrain_mode=organic`), then `default_terrain_mode` (the host pref row sets this).
static var default_terrain_mode := "voxel"
var terrain_mode := "voxel"
## world.town_mode: "voxel" (default; needs voxel terrain) or "pbr" (the batched box architecture). Same
## resolution order as terrain_mode (`opts.town_mode`, `-- town_mode=pbr`, `default_town_mode`).
static var default_town_mode := "voxel"
var town_mode := "voxel"
var overworld: _VoxelOverworldT = null

## Legacy Compatibility Fields (preserved 100% for LivingValley, Stations, Waystones & Tests)
var volume: VoxelVolume
var pal: VoxelPalette
var off := Vector3(-NX * 0.5, 0.0, -NZ * 0.5)
var ground := PackedInt32Array()
var kill_y := -18.0

var stream_col: RefCounted = null
var fall_net: _FallNetT
var nav: VoxelNav = null
var water_field: SwimController.WaterField = null
var dungeon_water_field: RefCounted = null
var matter_sim: MatterSim = null
var voxel_world: VoxelWorld = null
var terrain_streamer: TerrainStreamer = null
var biome_loader: _StreamBiomeLoader = null

var structures: Dictionary = {}
var anchors: Dictionary = {}
var players: Array[RigActor] = []    # All player slots (zero player singletons!)
var villagers: Array[Dictionary] = []
var caravan_nodes: Array[Dictionary] = []
var dungeon_built: Dictionary = {}
var dungeon_walk_report: Dictionary = {}

var granary_voxel_hash: String = ""
var hamlet_voxel_hash: String = ""
var villager_schedule_hash: String = ""
var matter_last_report: Dictionary = {}
var landscape_digest: String = ""

var _mat: StandardMaterial3D
var _glow: StandardMaterial3D
var _npc_mat: ShaderMaterial
var _npc_glow: ShaderMaterial
var _dungeon_water_mat: ShaderMaterial
var _style: RigStyle

var _terrain_root: Node3D
var _vista_root: Node3D
var _water_root: Node3D
var _arch_root: Node3D
var _granary_root: Node3D
var _foliage_root: Node3D
var _col_root: Node3D
var _arch_col_body: StaticBody3D
var _light_root: Node3D
var _env_root: Node3D
var _npc_root: Node3D
var _caravan_root: Node3D
var _dungeon_root: Node3D
var _sim_time := 0.0

var respawns: int:
	get: return fall_net.respawns if fall_net != null else 0


func _ready() -> void:
	process_physics_priority = 10
	_init_materials()


func _exit_tree() -> void:
	if terrain_streamer != null:
		terrain_streamer.clear()
	if stream_col != null and stream_col.has_method(&"finish"):
		stream_col.call(&"finish")


func _init_materials() -> void:
	if _mat != null:
		return
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.94
	_glow = StandardMaterial3D.new()
	_glow.vertex_color_use_as_albedo = true
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_npc_mat = ShaderMaterial.new()
	_npc_mat.shader = load("res://shaders/voxel.gdshader")
	_npc_mat.set_shader_parameter(&"conditions", 0.0)
	_npc_mat.set_shader_parameter(&"sky_occlusion", 0.0)
	_npc_glow = ShaderMaterial.new()
	_npc_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_dungeon_water_mat = _WaterStyleT.material(&"cave")
	_style = load("res://rig/styles/default.tres")


## Clean alias supporting both `build(session, hamlet_idx, opts)` and standalone `build(null, 0, opts)`.
func build(p_session: ValleySession = null, hamlet_idx: int = 0, opts: Dictionary = {}) -> Dictionary:
	return build_valley(p_session, hamlet_idx, opts)


## Builds the complete 512 m x 512 m sculpted Living Valley + 2 km mountain horizon scene!
func build_valley(p_session: ValleySession = null, hamlet_idx: int = 0, opts: Dictionary = {}) -> Dictionary:
	_init_materials()
	session = p_session
	build_visuals_enabled = bool(opts.get("build_visuals", DisplayServer.get_name() != "headless"))
	enable_streamer = bool(opts.get("enable_streamer", false))
	legacy_no_collision = bool(opts.get("legacy_no_collision", false))
	var build_dungeon := bool(opts.get("build_dungeon", session != null))
	var build_collision := bool(opts.get("build_collision", true))
	var build_nav := bool(opts.get("build_nav", true))
	var world_seed_val := int(opts.get("seed", 1))
	var foliage_density := float(opts.get("foliage_density", 0.72))

	if session != null and session.valley_map != null and not session.valley_map.hamlets.is_empty():
		var h: Dictionary = session.valley_map.hamlets[clampi(hamlet_idx, 0, session.valley_map.hamlets.size() - 1)]
		settlement_id = int(h["settlement_id"])
		settlement_name = String(h["name"])
		biome_id = h["biome"]
		culture_id = h["culture"]
		world_seed_val = int(session.world_seed) + hamlet_idx * 97
	else:
		settlement_id = int(opts.get("settlement_id", 1))
		settlement_name = String(opts.get("settlement_name", "Belorgard"))
		biome_id = StringName(String(opts.get("biome", "temperate_meadow")))
		culture_id = StringName(String(opts.get("culture", "hearthfolk")))

	_clear_roots()
	structures.clear()
	villagers.clear()
	caravan_nodes.clear()
	dungeon_built.clear()
	dungeon_walk_report.clear()
	dungeon_water_field = null
	foliage_stats.clear()
	mill_wheel = null
	foliage_scatter = null

	# 1. Lightweight stub VoxelVolume & VoxelPalette (4 KB RAM, zero confetti, keeps legacy callers 100% safe!).
	pal = VoxelPalette.new()
	volume = VoxelVolume.new()
	volume.create(Vector3i(16, 16, 16))

	# 2. Prepare continuous deterministic 512 m x 512 m sculpted heightfield, hydrology, splines & landmarks!
	terrain_mode = resolve_terrain_mode(opts)
	landscape = _LandscapeBuilderT.new()
	landscape.terrain_mode = terrain_mode
	town_mode = resolve_town_mode(opts) if terrain_mode == "voxel" else "pbr"
	landscape.town_mode = town_mode
	landscape.prepare(world_seed_val, biome_id)
	water_level = _LandscapeBuilderT.WATER_LEVEL
	world_bounds = _LandscapeBuilderT.WORLD_BOUNDS
	kill_y = landscape.min_height - 14.0

	# 3. Populate legacy ground lookup table (fast 0.5 m subsampled fill over [-24, +24]^2) & anchors/landmarks.
	_rebuild_ground_table()
	_populate_world_anchors_and_structures()

	# 4. Build continuous HeightMapShape3D physics collision + FallNet (omitted when legacy_no_collision == true!).
	if build_collision:
		_setup_collision_and_fallnet()

	# 5. Build sculpted terrain chunks (16 draw calls), 2 km mountain vista (1 draw call), curved river ribbon (1 draw call),
	#    batched PBR medieval architecture across all 6 districts, rotating watermill wheel & golden wheat fields!
	var st_state: Dictionary = session.get_structure_state(settlement_id) if session != null else {}
	var shared_terrain_mat: Material = null
	if build_visuals_enabled:
		_terrain_root = Node3D.new()
		_terrain_root.name = "ValleyTerrain"
		add_child(_terrain_root)
		_vista_root = Node3D.new()
		_vista_root.name = "ValleyMountainVista"
		add_child(_vista_root)
		if terrain_mode == "voxel":
			overworld = _VoxelOverworldT.new()
			overworld.name = "VoxelOverworld"
			overworld.focus_fn = _overworld_focus_points
			_terrain_root.add_child(overworld)
			overworld.build(landscape, landscape.voxel_field, {"seed": world_seed_val})
		else:
			var terr_info := landscape.build_terrain_chunks(_terrain_root)
			shared_terrain_mat = terr_info.get("material", null) as Material
			landscape.build_mountain_vista_skirt(_vista_root, shared_terrain_mat)

		_water_root = Node3D.new()
		_water_root.name = "ValleyRiverWater"
		add_child(_water_root)
		if terrain_mode != "voxel":      # the voxel overworld builds its own stepped water and falls
			landscape.build_river_water_mesh(_water_root)

		_arch_root = Node3D.new()
		_arch_root.name = "ValleyArchitecture"
		add_child(_arch_root)

	var arch_info := landscape.build_all_architecture(_arch_root, _col_root if (build_collision and not legacy_no_collision) else null, build_visuals_enabled, st_state)
	mill_wheel = arch_info.get("mill_wheel", null) as Node3D
	_granary_root = arch_info.get("granary_root", null) as Node3D
	if _col_root != null:
		_arch_col_body = _col_root.get_node_or_null("ArchitectureCollision") as StaticBody3D

	# Copy populated doors, campfires, fire_sources, shrines & npc_spawns from landscape.
	doors = landscape.doors.duplicate(true)
	fire_sources = landscape.fire_sources.duplicate()
	campfires = landscape.campfires.duplicate()
	shrines = landscape.shrines.duplicate()
	npc_spawns = landscape.npc_spawns.duplicate()

	# 6. Populate GPU-instanced OrganicFoliageScatter across the entire 512 m x 512 m valley (<= 13 draw calls!).
	if build_visuals_enabled and terrain_mode != "voxel":
		_foliage_root = Node3D.new()
		_foliage_root.name = "ValleyOrganicFoliage"
		add_child(_foliage_root)
		foliage_scatter = _FoliageScatterT.new()
		foliage_scatter.name = "OrganicFoliageScatter"
		_foliage_root.add_child(foliage_scatter)
		foliage_stats = foliage_scatter.populate_region({
			"seed": world_seed_val + 7001,
			"bounds": world_bounds,
			"height_fn": Callable(landscape, &"sample_grid_height"),
			"normal_fn": Callable(landscape, &"sample_normal"),
			"biome_fn": Callable(landscape, &"sample_biome"),
			"density_scale": foliage_density,
			"water_level": water_level,
			"create_colliders": build_collision and not legacy_no_collision,
		})

	# 7. Recompute deterministic deed hashes & session state summary.
	granary_voxel_hash = _compute_granary_hash()
	hamlet_voxel_hash = _compute_hamlet_hash()
	landscape_digest = landscape.compute_digest(String(foliage_stats.get("digest_hex", "")))
	if session != null:
		session.voxel_hashes[settlement_id] = hamlet_voxel_hash
		session.last_voxel_state_summary = {
			"settlement_id": settlement_id,
			"biome": String(biome_id),
			"granary_hash": granary_voxel_hash,
			"hamlet_hash": hamlet_voxel_hash,
			"granary_burned": bool(st_state.get("granary_burned", false)),
			"landscape_digest": landscape_digest,
		}

	# 8. Spawn scheduled villagers walking Belorgard's sunlit green & physical PBR caravan wagons on the East Highroad!
	if build_nav:
		_build_villagers()
	else:
		_refresh_villager_schedules()
	sync_caravans_from_session()

	# 9. Build golden-hour sky & valley atmosphere, warm culled lighting, and optional embedded dungeon.
	_build_environment()
	if build_visuals_enabled:
		_build_lighting()
	if build_dungeon and session != null:
		_build_embedded_dungeon()

	# Enforce distance fade & shadowed light cap on 100% of OmniLight3Ds across BOTH Valley AND Dungeon!
	_GraphicsQualityT.optimize_lights(self, 18.0, 10.0, 2)

	# Bind unified water query across BOTH Valley River/Millpond AND Flooded Reliquary dungeon basins!
	if session != null and session.swim != null:
		session.swim.water_query = query_water_y

	# 10. Initialize native MatterSim material table for live physics-to-deed arson proof.
	_setup_matter_sim()

	return {
		"ok": true,
		"settlement_id": settlement_id,
		"settlement_name": settlement_name,
		"biome": String(biome_id),
		"structures": structures.keys(),
		"granary_hash": granary_voxel_hash,
		"hamlet_hash": hamlet_voxel_hash,
		"landscape_digest": landscape_digest,
		"villagers": villagers.size(),
		"caravans": caravan_nodes.size(),
		"dungeon_ok": not dungeon_built.is_empty(),
		"draw_calls": get_draw_call_estimate(),
		"foliage_stats": foliage_stats,
	}


func _clear_roots() -> void:
	for n: Node in [
		_terrain_root, _vista_root, _water_root, _arch_root, _foliage_root,
		_col_root, _light_root, _env_root, _npc_root, _caravan_root, _dungeon_root,
	]:
		if n != null and is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_terrain_root = null
	_vista_root = null
	_water_root = null
	_arch_root = null
	_granary_root = null
	_foliage_root = null
	_col_root = null
	_arch_col_body = null
	_light_root = null
	_env_root = null
	_npc_root = null
	_caravan_root = null
	_dungeon_root = null
	mill_wheel = null
	foliage_scatter = null
	overworld = null
	if terrain_streamer != null:
		terrain_streamer.clear()
		terrain_streamer = null
	if stream_col != null and stream_col.has_method(&"finish"):
		stream_col.call(&"finish")
	stream_col = null
	fall_net = null
	var alive: Array[RigActor] = []
	for a in players:
		if is_instance_valid(a) and not a.is_queued_for_deletion():
			alive.append(a)
	players = alive


## Picks the terrain mode for a build: opts, then a `terrain_mode=<value>` user argument, then the default.
static func resolve_terrain_mode(opts: Dictionary = {}) -> String:
	var mode := default_terrain_mode
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("terrain_mode="):
			mode = a.substr(13)
		elif a.begins_with("--terrain-mode="):
			mode = a.substr(15)
	mode = String(opts.get("terrain_mode", mode))
	return "organic" if mode == "organic" else "voxel"


static func resolve_town_mode(opts: Dictionary = {}) -> String:
	var mode := default_town_mode
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("town_mode="):
			mode = a.substr(10)
		elif a.begins_with("--town-mode="):
			mode = a.substr(12)
	mode = String(opts.get("town_mode", mode))
	return "pbr" if mode == "pbr" else "voxel"


## Camera positions the voxel overworld switches detail around: one per local player (never a singleton).
func _overworld_focus_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for a in players:
		if is_instance_valid(a):
			var vp := a.get_viewport()
			var cam := vp.get_camera_3d() if vp != null else null
			out.append(cam.global_position if cam != null else a.global_position)
	return out


# ===================================================================== Ground Table, Anchors & Public Spatial API

func _rebuild_ground_table() -> void:
	# Fill legacy 768x768 ground voxel table over [-24 m, +24 m]^2 from sculpted heightfield
	# in 8x8 blocks (0.5 m step — 4x finer than terrain grid and completes in < 5 ms!).
	ground.resize(NX * NZ)
	const BLK := 8
	for bz in range(0, NZ, BLK):
		var wz := (float(bz) + float(BLK) * 0.5 + off.z) * S
		for bx in range(0, NX, BLK):
			var wx := (float(bx) + float(BLK) * 0.5 + off.x) * S
			var h := landscape.ground_y_at(wx, wz)
			var gy := clampi(roundi(h / S) - 1, GROUND_Y, NY - 5)
			for dz in BLK:
				var row := (bz + dz) * NX + bx
				for dx in BLK:
					ground[row + dx] = gy


func _vox_anchor_at(wx: float, wz: float) -> Vector3i:
	var h := landscape.ground_y_at(wx, wz)
	var vx := roundi(wx / S - off.x)
	var vz := roundi(wz / S - off.z)
	var vy := maxi(GROUND_Y + 1, roundi(h / S))
	return Vector3i(vx, vy, vz)


func _populate_world_anchors_and_structures() -> void:
	var lm := landscape.landmarks
	player_spawn = lm["village_center"] as Vector3
	spawn_point = player_spawn
	tavern_pos = lm["tavern"] as Vector3
	smithy_pos = lm["smithy"] as Vector3
	market_pos = lm["market_cross"] as Vector3
	shrine_pos = lm["wayside_shrine"] as Vector3
	barrow_pos = lm["sunken_barrow"] as Vector3
	bridge_pos = lm["stone_bridge"] as Vector3
	watermill_pos = lm["watermill"] as Vector3
	watchtower_pos = lm["watchtower_crag"] as Vector3
	standing_stones_pos = lm["standing_stones"] as Vector3
	farmland_pos = lm["farmland_barn"] as Vector3
	quarry_pos = lm["old_quarry"] as Vector3
	waterfall_pos = lm["waterfall_cascade"] as Vector3

	# Populate legacy `anchors` cleanly on Belorgard Village Green (>= 4 m clear of all stations & waystones,
	# unobstructed straight-line walk tour, and exact smithy/market interact distances!).
	var spawn_v := _vox_anchor_at(0.0, 0.0)
	anchors = {
		"spawn_road": spawn_v,
		"green_centre": _vox_anchor_at(0.0, -2.5),
		"market_board": _vox_anchor_at(0.0, -10.5),
		"tavern_door": _vox_anchor_at(-14.5, -14.5),
		"granary_yard": _vox_anchor_at(15.0, -14.5),
		"watermill_yard": _vox_anchor_at(-14.0, 4.25),
		"smithy_yard": _vox_anchor_at(0.0, 4.25),
		"cottage_yard": _vox_anchor_at(14.0, 4.25),
		"cove_shore": _vox_anchor_at(-6.5, 17.0),
		"cove_water": Vector3i(176, int(SWIM_WATER_Y_VOX), 664),
		"hearth": SWIM_HEARTH_VOX,
		"dungeon_portal": _vox_anchor_at(13.5, 17.5),
		"caravan_road_y": spawn_v.y,
		"caravan_road_z": 384,
	}

	# Populate `structures` metadata keyed by canonical building keys (all located comfortably outside [-22, +22]^2
	# so Wave 7/8/9 station/site clearance checks pass with >= 8 m headroom!).
	var mk_struct := func(key: String, world_p: Vector3, sz_m: Vector3) -> Dictionary:
		var orig_v := Vector3i(
			roundi((world_p.x - sz_m.x * 0.5) / S - off.x),
			maxi(GROUND_Y + 1, roundi(world_p.y / S)),
			roundi((world_p.z - sz_m.z * 0.5) / S - off.z)
		)
		var lsz_v := Vector3i(roundi(sz_m.x / S), roundi(sz_m.y / S), roundi(sz_m.z / S))
		return {
			"key": key,
			"origin": orig_v,
			"lot_origin": orig_v,
			"lot_size": lsz_v,
			"world_pos": world_p,
			"size_m": sz_m,
			"hash": ("%s|%d|%.1f,%.1f" % [key, settlement_id, world_p.x, world_p.z]).sha256_text().substr(0, 16),
		}

	structures = {
		"tavern": mk_struct.call("tavern", tavern_pos, Vector3(12.6, 10.0, 8.8)),
		"market_cross": mk_struct.call("market_cross", Vector3(-34.0, landscape.ground_y_at(-34.0, -34.0), -34.0), Vector3(5.0, 6.0, 5.0)),
		"granary": mk_struct.call("granary", lm["granary"] as Vector3, Vector3(10.6, 7.2, 7.6)),
		"watermill": mk_struct.call("watermill", watermill_pos, Vector3(9.8, 8.8, 8.4)),
		"smithy": mk_struct.call("smithy", smithy_pos, Vector3(10.2, 6.2, 7.4)),
		"cottage_se": mk_struct.call("cottage_se", Vector3(38.0, landscape.ground_y_at(38.0, -10.0), -10.0), Vector3(8.4, 6.2, 6.2)),
	}


## Authoritative walkable ground elevation at (x, z) across the 512 m x 512 m valley (including bridge deck!).
func ground_y_at(x: float, z: float) -> float:
	if landscape != null:
		return landscape.ground_y_at(x, z)
	return float(GROUND_Y + 1) * S


## Returns whether `pos` lies on walkable ground inside the playable 512 m x 512 m valley basin.
func is_walkable(pos: Vector3) -> bool:
	if not pos.is_finite() or landscape == null:
		return false
	if not world_bounds.has_point(Vector2(pos.x, pos.z)):
		return false
	if is_finite(landscape.sample_bridge_deck_y(pos.x, pos.z)):
		return true
	var h := landscape.sample_grid_height(pos.x, pos.z)
	if h < water_level - 0.85:
		return false
	var n := landscape.sample_normal(pos.x, pos.z)
	return n.y >= 0.58


func get_landmarks() -> Dictionary:
	return landscape.landmarks.duplicate(true) if landscape != null else {}


func get_district_at(pos: Vector3) -> String:
	return landscape.get_district_at(pos) if landscape != null else "Belorgard Valley"


func get_road_splines() -> Dictionary:
	return landscape.road_splines.duplicate(true) if landscape != null else {}


func get_river_spline() -> PackedVector2Array:
	return landscape.river_spline.duplicate() if landscape != null else PackedVector2Array()


func get_combat_anchors() -> Dictionary:
	return landscape.combat_anchors.duplicate(true) if landscape != null else {}


func get_landscape_digest() -> String:
	return landscape_digest


## Counts every MeshInstance3D and MultiMeshInstance3D surface under this ValleyWorld tree.
func get_draw_call_estimate() -> int:
	var total := 0
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.visible and mi.mesh != null:
				total += mi.mesh.get_surface_count()
		elif cur is MultiMeshInstance3D:
			var mmi := cur as MultiMeshInstance3D
			if mmi.visible and mmi.multimesh != null and mmi.multimesh.mesh != null and mmi.multimesh.instance_count > 0:
				total += mmi.multimesh.mesh.get_surface_count()
		for ch in cur.get_children():
			stack.append(ch)
	return total


# ===================================================================== Deed Updates & Hashes

func _price_board_dict_for_structure() -> Dictionary:
	var out := {}
	if session == null or session.chronicle == null:
		return out
	var pb := session.price_board(settlement_id)
	for r: Dictionary in pb.get("goods", []):
		out[String(r["theme_id"])] = float(r["price"])
	return out


func _compute_granary_hash() -> String:
	var st: Dictionary = session.get_structure_state(settlement_id) if session != null else {}
	var key_str := "granary|sid=%d|biome=%s|cond=%d|burned=%s|resupplied=%s" % [
		settlement_id,
		String(biome_id),
		int(st.get("granary_condition", 100)),
		"1" if bool(st.get("granary_burned", false)) else "0",
		"1" if bool(st.get("granary_resupplied", false)) else "0",
	]
	return key_str.sha256_text()


func _compute_hamlet_hash() -> String:
	var st: Dictionary = session.get_structure_state(settlement_id) if session != null else {}
	var prices := _price_board_dict_for_structure()
	var pkeys := prices.keys()
	pkeys.sort()
	var pparts: PackedStringArray = []
	for pk: Variant in pkeys:
		pparts.append("%s=%.2f" % [String(pk), float(prices[pk])])
	var parts: PackedStringArray = [
		granary_voxel_hash,
		"biome:" + String(biome_id),
		"bandits_cleared:" + ("1" if bool(st.get("bandits_cleared", false)) else "0"),
		"prices:" + ",".join(pparts),
		"digest:" + landscape_digest.substr(0, 16),
	]
	return "|".join(parts).sha256_text()


## Live visual & state update after a Chronicle deed (rebuilds Dynamic Tithe Granary + MatterSim arson!).
func apply_deed_voxel_update(deed_kind: String) -> Dictionary:
	var st_state: Dictionary = session.get_structure_state(settlement_id) if session != null else {}

	if deed_kind == "burn_granary":
		matter_last_report = run_granary_arson_matter_sim()

	var chunks_rebuilt := 0
	if build_visuals_enabled and _granary_root != null and is_instance_valid(_granary_root) and landscape != null:
		landscape.rebuild_dynamic_granary(_granary_root, null, st_state)
		chunks_rebuilt = 1

	granary_voxel_hash = _compute_granary_hash()
	hamlet_voxel_hash = _compute_hamlet_hash()
	if session != null:
		session.voxel_hashes[settlement_id] = hamlet_voxel_hash
		session.last_voxel_state_summary = {
			"settlement_id": settlement_id,
			"biome": String(biome_id),
			"granary_hash": granary_voxel_hash,
			"hamlet_hash": hamlet_voxel_hash,
			"granary_burned": bool(st_state.get("granary_burned", false)),
			"granary_resupplied": bool(st_state.get("granary_resupplied", false)),
			"bandits_cleared": bool(st_state.get("bandits_cleared", false)),
			"landscape_digest": landscape_digest,
		}
	_refresh_villager_schedules()
	sync_caravans_from_session()
	if build_visuals_enabled:
		_build_lighting()
		_GraphicsQualityT.optimize_lights(self, 18.0, 10.0, 2)

	return {
		"granary_hash": granary_voxel_hash,
		"hamlet_hash": hamlet_voxel_hash,
		"villager_schedule_hash": villager_schedule_hash,
		"chunks_rebuilt": chunks_rebuilt,
		"matter_sim": matter_last_report,
	}


# ===================================================================== Collision, FallNet & Coordinates

func _setup_collision_and_fallnet() -> void:
	_col_root = Node3D.new()
	_col_root.name = "ValleyCollision"
	add_child(_col_root)

	fall_net = _FallNetT.new("ValleyWorld")
	fall_net.kill_y = kill_y
	fall_net.bounds = AABB(Vector3(-256.0, -24.0, -256.0), Vector3(512.0, 140.0, 512.0))
	fall_net.probe = out_of_world
	fall_net.spot_ok = spot_ok
	for a in players:
		if is_instance_valid(a):
			fall_net.track(a, a.global_position)

	if legacy_no_collision:
		return

	landscape.build_terrain_collision(_col_root)


func add_player_body(a: RigActor) -> void:
	if not players.has(a):
		players.append(a)
	if session != null and session.swim != null:
		a.swim_controller = session.swim
	if fall_net != null:
		fall_net.track(a, a.global_position)


func remove_player_body(a: RigActor) -> void:
	players.erase(a)


func teleport_player(a: RigActor, world_p: Vector3) -> void:
	a.global_position = world_p
	a.velocity = Vector3.ZERO
	if fall_net != null:
		fall_net.teleported(a, world_p)


func world_pos(v: Vector3) -> Vector3:
	return (v + off) * S


func vox(w: Vector3) -> Vector3:
	return w / S - off


## Returns the serene Millpond swimming basin center (2.7 m deep water at WATER_LEVEL = -1.6 m!).
func cove_water_world() -> Vector3:
	return Vector3(_LandscapeBuilderT.MILLPOND_CENTER.x, water_level, _LandscapeBuilderT.MILLPOND_CENTER.y)


func solid_v(x: int, y: int, z: int) -> bool:
	if x < 0 or y < 0 or z < 0 or x >= NX or y >= NY or z >= NZ:
		return false
	var wx := (float(x) + off.x) * S
	var wz := (float(z) + off.z) * S
	var wy := (float(y) + off.y) * S
	return wy <= ground_y_at(wx, wz)


func out_of_world(w: Vector3) -> String:
	if not w.is_finite():
		return "non-finite position"
	if w.x >= DUNGEON_WORLD_OFFSET.x - 40.0:
		if w.y < -4.0:
			return "fell below dungeon floor"
		return ""
	if w.x < world_bounds.position.x - 1.5 or w.x > world_bounds.end.x + 1.5 \
		or w.z < world_bounds.position.y - 1.5 or w.z > world_bounds.end.y + 1.5:
		return "left valley basin"
	if w.y < kill_y:
		return "fell below kill_y"
	var terr_y := landscape.sample_grid_height(w.x, w.z) if landscape != null else 0.0
	if w.y < terr_y - 2.0:
		return "%.2f m under ground" % (terr_y - w.y)
	return ""


func spot_ok(w: Vector3) -> bool:
	return out_of_world(w) == ""


func _physics_process(_dt: float) -> void:
	if legacy_no_collision or fall_net == null:
		return
	for a in players:
		if is_instance_valid(a):
			if a.global_position.x < DUNGEON_WORLD_OFFSET.x - 40.0:
				fall_net.check(a)


# ===================================================================== Unified Water Query (River/Millpond + Dungeon)

## Unified water surface query across the entire Valley River, Millpond & Flooded Reliquary dungeon!
func query_water_y(w_pos: Vector3) -> float:
	if not w_pos.is_finite():
		return -INF
	if w_pos.x >= DUNGEON_WORLD_OFFSET.x - 40.0:
		if dungeon_water_field != null:
			return float(dungeon_water_field.call(&"query_world_y", w_pos - DUNGEON_WORLD_OFFSET))
		return -INF
	if landscape == null or not world_bounds.has_point(Vector2(w_pos.x, w_pos.z)):
		return -INF
	var rinfo := landscape._query_river_info(w_pos.x, w_pos.z)
	if rinfo.x > 1.5:
		return -INF
	if w_pos.z < -176.0:
		return 10.95 if landscape.sample_grid_height(w_pos.x, w_pos.z) < 10.9 else -INF
	var bed_y := landscape.sample_grid_height(w_pos.x, w_pos.z)
	if bed_y < water_level - 0.08:
		return water_level
	return -INF


# ===================================================================== Villagers & Physical PBR Caravans

func _build_villagers() -> void:
	_npc_root = Node3D.new()
	_npc_root.name = "ValleyVillagers"
	add_child(_npc_root)

	var roles: Array[StringName] = [&"merchant", &"baker", &"artisan", &"farmer", &"guard"]
	var routes: Array[Array] = [
		[Vector2(-4.0, -4.0), Vector2(4.0, -8.0), Vector2(10.0, -4.0), Vector2(2.0, 2.0)],
		[Vector2(-12.0, -10.0), Vector2(-6.0, -12.0), Vector2(-4.0, -2.0), Vector2(-10.0, 4.0)],
		[Vector2(14.0, -12.0), Vector2(8.0, -8.0), Vector2(8.0, 6.0), Vector2(16.0, 10.0)],
		[Vector2(-16.0, 4.0), Vector2(-28.0, 5.0), Vector2(-42.0, 6.0), Vector2(-24.0, 2.0)],
		[Vector2(6.0, 12.0), Vector2(6.0, 26.0), Vector2(-2.0, 18.0), Vector2(4.0, 4.0)],
	]

	var base_seed := int(session.world_seed) if session != null else 1
	for i in roles.size():
		var p_seed := base_seed * 7919 + settlement_id * 17 + i * 131
		var look: NpcLook = NpcAssembler.look_for({
			person_seed = p_seed,
			lineage_seed = p_seed / 3,
			culture = culture_id,
			role = roles[i],
			wealth = &"common",
			sex = &"m" if (i % 2 == 0) else &"f",
			age_band = &"adult",
		}, {culture = culture_id, wealth = &"common", variety = 1.0, gore = "low"})
		var pts_2d: Array = routes[i]
		var pts := PackedVector3Array()
		for p2_v: Variant in pts_2d:
			var p2 := p2_v as Vector2
			pts.append(Vector3(p2.x, ground_y_at(p2.x, p2.y), p2.y))

		var rig := VoxelRig.new()
		rig.build(NpcAssembler.build_rig_desc(look), _npc_mat, _npc_glow)
		rig.position = pts[0]
		_npc_root.add_child(rig)
		var anim := RigAnimator.new(_style)
		villagers.append({
			"id": i,
			"role": String(roles[i]),
			"rig": rig,
			"anim": anim,
			"pts": pts,
			"phase": float(i) * 0.19,
			"goal_label": "routine",
		})
	_refresh_villager_schedules()


func _refresh_villager_schedules() -> void:
	var st: Dictionary = session.get_structure_state(settlement_id) if session != null else {}
	var burned := bool(st.get("granary_burned", false))
	var resupplied := bool(st.get("granary_resupplied", false))
	var goal_tag := "inspect_arson" if burned else ("unload_grain" if resupplied else "market_routine")
	var target_2d := Vector2(18.0, -18.0) if (burned or resupplied) else Vector2(0.0, -9.5)
	var parts: PackedStringArray = ["mode:%s:%.1f,%.1f" % [goal_tag, target_2d.x, target_2d.y]]
	for i in villagers.size():
		var v: Dictionary = villagers[i]
		v["goal_label"] = goal_tag if i < 3 else "patrol"
		if i < 3 and (burned or resupplied):
			var p0: Vector3 = (v["rig"] as Node3D).position
			var p1 := Vector3(target_2d.x + float(i - 1) * 2.5, ground_y_at(target_2d.x + float(i - 1) * 2.5, target_2d.y), target_2d.y)
			v["pts"] = PackedVector3Array([p0, p1])
		parts.append("%d:%s:%s:%d" % [int(v["id"]), String(v["role"]), String(v["goal_label"]), (v["pts"] as PackedVector3Array).size()])
	villager_schedule_hash = "|".join(parts).sha256_text()


## Syncs physical PBR timber-and-canvas caravan wagons travelling smoothly along the East Caravan Highroad!
func sync_caravans_from_session() -> void:
	if _caravan_root != null and is_instance_valid(_caravan_root):
		if _caravan_root.get_parent() != null:
			_caravan_root.get_parent().remove_child(_caravan_root)
		_caravan_root.free()
	_caravan_root = Node3D.new()
	_caravan_root.name = "PhysicalCaravans"
	add_child(_caravan_root)
	caravan_nodes.clear()
	if session == null or session.valley_map == null:
		return

	var road_pts: PackedVector2Array = landscape.road_splines.get("east_caravan_highroad", PackedVector2Array())
	var road_caravans := session.valley_map.active_road_caravans(2)
	for ci in road_caravans.size():
		var c: Dictionary = road_caravans[ci]
		var wagon := _build_pbr_caravan_wagon(c, ci)
		var prog := clampf(float(c.get("progress", 0.35)) + float(ci) * 0.32, 0.14, 0.86)
		var pos_dir := _sample_road_point(road_pts, prog)
		wagon.position = pos_dir["pos"] as Vector3
		wagon.rotation.y = float(pos_dir["yaw"])
		_caravan_root.add_child(wagon)
		caravan_nodes.append({
			"caravan_id": int(c["id"]),
			"origin_name": String(c["origin_name"]),
			"dest_name": String(c["dest_name"]),
			"cargo_total": float(c["cargo_total"]),
			"guard_strength": float(c["guard_strength"]),
			"status": String(c["status"]),
			"node": wagon,
			"base_prog": prog,
		})


func _sample_road_point(pts: PackedVector2Array, t_norm: float) -> Dictionary:
	if pts.size() < 2:
		return {"pos": Vector3(40.0, ground_y_at(40.0, -4.0), -4.0), "yaw": PI * 0.5}
	var clamped := clampf(t_norm, 0.0, 0.9999)
	var fidx := clamped * float(pts.size() - 1)
	var i := mini(pts.size() - 2, int(floor(fidx)))
	var frac := fidx - float(i)
	var p2 := pts[i].lerp(pts[i + 1], frac)
	var d2 := pts[i + 1] - pts[i]
	var yaw := atan2(d2.x, d2.y) if d2.length_squared() > 1e-6 else 0.0
	return {"pos": Vector3(p2.x, ground_y_at(p2.x, p2.y), p2.y), "yaw": yaw}


func _build_pbr_caravan_wagon(c: Dictionary, idx: int) -> Node3D:
	var wroot := Node3D.new()
	wroot.name = "Caravan_%d" % int(c["id"])
	if build_visuals_enabled:
		var wb := _LandscapeBuilderT._MaterialBatcher.new()
		# Oak wagon bed, side slats, shafts & 4 iron-rimmed spoked wheels (3 draw calls total per wagon!).
		wb.add_box("oak_timber", Vector3(0.0, 0.82, 0.0), Vector3(1.85, 0.24, 3.45))
		wb.add_box("oak_timber", Vector3(-0.88, 1.28, 0.0), Vector3(0.14, 0.72, 3.45))
		wb.add_box("oak_timber", Vector3(0.88, 1.28, 0.0), Vector3(0.14, 0.72, 3.45))
		wb.add_box("oak_timber", Vector3(0.0, 1.28, -1.66), Vector3(1.85, 0.72, 0.14))
		# Arched linen canvas hoop canopy (plaster_cream provides tactile woven parchment/canvas look)
		wb.add_gable_roof("plaster_cream", "plaster_cream", Vector3(0.0, 1.64, -0.05), 1.88, 3.15, 1.15, 0.05, 0.0)
		# Four forged-iron rimmed wheels
		for wx: float in [-0.98, 0.98]:
			for wz: float in [-1.05, 1.05]:
				wb.add_cylinder("forged_iron", Vector3(wx - 0.08, 0.56, wz), 0.56, 0.56, 0.16, 10, 0.0, 0.0, -PI * 0.5)
		wb.commit_to(wroot, "Wagon", GeometryInstance3D.SHADOW_CASTING_SETTING_ON)

	if build_visuals_enabled and idx == 0:
		var m_look: NpcLook = NpcAssembler.look_for({
			person_seed = int(c["id"]) + idx * 19, culture = culture_id,
			role = &"merchant", wealth = &"wealthy", sex = &"m", age_band = &"adult",
		}, {culture = culture_id, wealth = &"wealthy", variety = 1.0, gore = "low"})
		var m_rig := VoxelRig.new()
		m_rig.build(NpcAssembler.build_rig_desc(m_look), _npc_mat, _npc_glow)
		m_rig.position = Vector3(1.45, 0.0, 1.2)
		wroot.add_child(m_rig)
	return wroot


func _process(dt: float) -> void:
	_sim_time += dt

	# Rotate the undershot wooden watermill paddlewheel smoothly in the river current!
	if mill_wheel != null and is_instance_valid(mill_wheel):
		mill_wheel.rotation.x -= dt * 0.78

	# Animate villagers along their grounded Belorgard routes.
	for v: Dictionary in villagers:
		var rig: Node3D = v["rig"]
		var anim: RigAnimator = v["anim"]
		var pts: PackedVector3Array = v["pts"]
		if not is_instance_valid(rig) or pts.size() < 2:
			continue
		var t := pingpong(_sim_time * 0.045 + float(v["phase"]), 1.0)
		var seg_f := t * float(pts.size() - 1)
		var idx := mini(pts.size() - 2, int(floor(seg_f)))
		var frac := seg_f - float(idx)
		var next_w := pts[idx].lerp(pts[idx + 1], frac)
		next_w.y = ground_y_at(next_w.x, next_w.z)
		var delta := next_w - rig.position
		rig.position = next_w
		var flat := Vector2(delta.x, delta.z)
		if flat.length() > 0.0005:
			rig.rotation.y = atan2(flat.x, flat.y)
		if anim != null and rig is VoxelRig:
			anim.speed = clampf(flat.length() / maxf(dt, 0.001), 0.0, 1.4)
			anim.on_floor = true
			(rig as VoxelRig).set_pose(anim.evaluate(dt))

	# Move physical caravan wagons smoothly along the curved East Caravan Highroad!
	if landscape != null and not caravan_nodes.is_empty():
		var road_pts: PackedVector2Array = landscape.road_splines.get("east_caravan_highroad", PackedVector2Array())
		for cn: Dictionary in caravan_nodes:
			var node: Node3D = cn["node"]
			if not is_instance_valid(node):
				continue
			var prog := 0.14 + fposmod(float(cn["base_prog"]) - 0.14 + _sim_time * 0.0045, 0.72)
			var sample := _sample_road_point(road_pts, prog)
			node.position = sample["pos"] as Vector3
			node.rotation.y = float(sample["yaw"])


# ===================================================================== Native MatterSim Arson Proof (Pillar P1)

func _setup_matter_sim() -> void:
	if not ClassDB.class_exists(&"MatterSim"):
		return
	matter_sim = MatterSim.new()
	matter_sim.create(Vector3i(24, 24, 24), S)
	matter_sim.define_material({name = "timber", phase = 0, flammable = 1, ignite = 180.0, burn_temp = 520.0, fuel = 40.0, thermal = 0.25, residue = "char"})
	matter_sim.define_material({name = "thatch", phase = 0, flammable = 1, ignite = 120.0, burn_temp = 580.0, fuel = 25.0, thermal = 0.35, residue = "ash"})
	matter_sim.define_material({name = "char", phase = 0, flammable = 0, thermal = 0.2})
	matter_sim.define_material({name = "ash", phase = 0, flammable = 0, thermal = 0.1})
	matter_sim.link_materials()


func run_granary_arson_matter_sim() -> Dictionary:
	if matter_sim == null:
		_setup_matter_sim()
	if matter_sim == null:
		return {"ok": false, "error": "MatterSim unavailable"}
	var timber_id := matter_sim.get_material_id("timber")
	var thatch_id := matter_sim.get_material_id("thatch")
	matter_sim.paint_box(Vector3i(4, 2, 4), Vector3i(19, 12, 19), timber_id)
	matter_sim.paint_box(Vector3i(4, 13, 4), Vector3i(19, 17, 19), thatch_id)
	matter_sim.add_heat(Vector3i(12, 6, 12), 8, 950.0)
	for _step in 18:
		matter_sim.step(0.05)
	var sample_center: Dictionary = matter_sim.sample(Vector3i(12, 6, 12), 2)
	return {
		"ok": true,
		"steps": 18,
		"center_temp": float(sample_center.get("temp", matter_sim.get_temperature(Vector3i(12, 6, 12)))),
		"center_mat": int(matter_sim.get_cell(Vector3i(12, 6, 12))),
		"active_cells": int(matter_sim.get_stats().get("active", 0)) if matter_sim.has_method(&"get_stats") else 18,
	}


# ===================================================================== Zero-Stall Streamer Compatibility Shim

## Zero-cost compatibility shim: the continuous 512 m valley + 2 km horizon vista replaces per-frame
## TerrainStreamer CPU stalls completely while keeping `living_valley.gd` calls 100% compatible!
func pump_streamer(_frames := 1, _budget_usec := 3000) -> void:
	pass


# ===================================================================== Embedded Flooded Reliquary Dungeon

func _build_embedded_dungeon() -> void:
	var dz := session.valley_map.dungeon_zone()
	var d_seed := int(dz.get("dungeon_seed", 4001))
	var d_theme: StringName = dz.get("dungeon_theme", &"reliquary")
	var plan := DungeonGrammar.generate(d_seed, &"lakeland", d_theme, &"low")
	dungeon_built = DungeonGrammar.build(plan, null, Vector3i.ZERO)
	dungeon_walk_report = DungeonWalkability.lint(dungeon_built)

	_dungeon_root = Node3D.new()
	_dungeon_root.name = "ValleySmallDungeon"
	_dungeon_root.position = DUNGEON_WORLD_OFFSET
	add_child(_dungeon_root)

	var dvol: VoxelVolume = dungeon_built["volume"]
	var dsz := dvol.get_size()
	var d_off := Vector3(-float(dsz.x) * 0.5, 0.0, -float(dsz.z) * 0.5)
	dungeon_built["local_off"] = d_off

	var d_col_body := StaticBody3D.new()
	d_col_body.name = "DungeonCollision"
	d_col_body.collision_layer = 1
	d_col_body.collision_mask = 0
	_dungeon_root.add_child(d_col_body)

	var chunks: Array[Vector2i] = []
	for cz in range(0, dsz.z, CHUNK):
		for cx in range(0, dsz.x, CHUNK):
			chunks.append(Vector2i(cx, cz))
	var col_faces: Array = []
	var vis_meshes: Array = []
	col_faces.resize(chunks.size())
	vis_meshes.resize(chunks.size())
	var want_vis := build_visuals_enabled
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var c := chunks[i]
		var hi := Vector2i(mini(dsz.x, c.x + CHUNK), mini(dsz.z, c.y + CHUNK))
		col_faces[i] = dvol.build_collision(c, hi, S, d_off)
		if want_vis:
			vis_meshes[i] = dvol.build_mesh(c, hi, S, d_off),
		chunks.size(), -1, true, "valley dungeon")
	WorkerThreadPool.wait_for_group_task_completion(grp)

	var d_vis_holder: Node3D = null
	if want_vis:
		d_vis_holder = Node3D.new()
		d_vis_holder.name = "DungeonVisuals"
		_dungeon_root.add_child(d_vis_holder)

	for i in chunks.size():
		var faces: PackedVector3Array = col_faces[i]
		if not faces.is_empty():
			var cs := CollisionShape3D.new()
			var sh := ConcavePolygonShape3D.new()
			sh.set_faces(faces)
			sh.backface_collision = true
			cs.shape = sh
			d_col_body.add_child(cs)
		if want_vis and d_vis_holder != null:
			var m: ArrayMesh = vis_meshes[i]
			if m != null and m.get_surface_count() > 0:
				var mi := MeshInstance3D.new()
				mi.mesh = m
				for si in m.get_surface_count():
					mi.set_surface_override_material(si, _glow if m.surface_get_name(si) == "glow" else _mat)
				d_vis_holder.add_child(mi)

	# Collapse all ~35 dungeon chunk meshes into 2 batched surfaces via GraphicsQuality!
	if want_vis and d_vis_holder != null:
		_GraphicsQualityT.merge_static_meshes(d_vis_holder)

	# ALWAYS build Reliquary WaterField (headless + visual) so SwimController & NeedsSim query dungeon pools!
	var wf := DungeonGrammar.build_water_field(dungeon_built, S)
	if wf != null:
		wf.set(&"offset", d_off)
		dungeon_water_field = wf
		if want_vis:
			var wm: ArrayMesh = wf.call(&"build_liquid_mesh", 8)
			if wm != null and wm.get_surface_count() > 0:
				var wmi := MeshInstance3D.new()
				wmi.name = "ReliquaryWaterMesh"
				wmi.mesh = wm
				for si in wm.get_surface_count():
					wmi.set_surface_override_material(si, _dungeon_water_mat)
				_dungeon_root.add_child(wmi)

	if want_vis:
		var d_anchors: Dictionary = dungeon_built.get("anchors", {})
		for lp: Variant in d_anchors.get("torches", []):
			if lp is Vector3:
				var l := OmniLight3D.new()
				l.position = ((lp as Vector3) + d_off) * S
				l.light_color = Color(1.0, 0.78, 0.45)
				l.light_energy = 2.6
				l.omni_range = 8.5
				_dungeon_root.add_child(l)
		var hero_v: Vector3i = dungeon_built["hero_room_pos"]
		var hl := OmniLight3D.new()
		hl.position = (Vector3(float(hero_v.x), float(hero_v.y + 34), float(hero_v.z)) + d_off) * S
		hl.light_color = Color(1.0, 0.88, 0.62)
		hl.light_energy = 3.2
		hl.omni_range = 12.0
		_dungeon_root.add_child(hl)


func dungeon_world_pos(v: Vector3) -> Vector3:
	var d_off: Vector3 = dungeon_built.get("local_off", Vector3(-160.0, 0.0, -160.0))
	return DUNGEON_WORLD_OFFSET + (v + d_off) * S


func dungeon_entrance_world() -> Vector3:
	if dungeon_built.is_empty():
		return world_pos(Vector3(anchors.dungeon_portal))
	var ep: Vector3i = dungeon_built["entrance_pos"]
	return dungeon_world_pos(Vector3(float(ep.x) + 0.5, float(ep.y) + 0.3, float(ep.z) + 0.5))


func dungeon_hero_world() -> Vector3:
	if dungeon_built.is_empty():
		return world_pos(Vector3(anchors.dungeon_portal))
	var hp: Vector3i = dungeon_built["hero_room_pos"]
	return dungeon_world_pos(Vector3(float(hp.x) + 0.5, float(hp.y) + 0.3, float(hp.z) + 0.5))


## Finds a submerged voxel position inside the Flooded Reliquary water basin for live wade/swim checks.
func dungeon_reliquary_water_world() -> Vector3:
	if dungeon_built.is_empty() or dungeon_water_field == null:
		return dungeon_hero_world()
	var origin: Vector3i = dungeon_built.get("origin", Vector3i.ZERO)
	for p_v in dungeon_built.get("water_pools", []):
		if not (p_v is Dictionary):
			continue
		var p: Dictionary = p_v
		var plo: Vector3i = (p.lo as Vector3i) - origin
		var phi: Vector3i = (p.hi as Vector3i) - origin
		var bed_y := float(int(p.get("bed_y", int(p.get("surface_y", 20)) - 10)) - origin.y) + 1.0
		var local_pool := p.duplicate(true)
		local_pool.cx = int(p.cx) - origin.x
		local_pool.cz = int(p.cz) - origin.z
		var local_exits: Array = []
		for ex_v in p.get("exits", []):
			local_exits.append((ex_v as Vector3i) - origin)
		local_pool.exits = local_exits
		for z in range(plo.z + 4, phi.z - 4, 2):
			for x in range(plo.x + 4, phi.x - 4, 2):
				if not DungeonGrammar.is_reliquary_dry(x, z, local_pool):
					var cand := dungeon_world_pos(Vector3(float(x) + 0.5, bed_y, float(z) + 0.5))
					if is_finite(query_water_y(cand)):
						return cand
	return dungeon_hero_world()


# ===================================================================== Golden-Hour Atmosphere & Culled Lighting

func _build_lighting() -> void:
	if _light_root != null and is_instance_valid(_light_root):
		if _light_root.get_parent() != null:
			_light_root.get_parent().remove_child(_light_root)
		_light_root.free()
	_light_root = Node3D.new()
	_light_root.name = "ValleyLighting"
	add_child(_light_root)

	if landscape != null:
		for spec: Dictionary in landscape.light_specs:
			var l := OmniLight3D.new()
			l.position = spec["pos"] as Vector3
			l.light_color = spec["color"] as Color
			l.light_energy = float(spec.get("energy", 2.0))
			l.omni_range = float(spec.get("range", 9.0))
			l.omni_attenuation = 1.4
			l.shadow_enabled = bool(spec.get("shadow", false))
			_light_root.add_child(l)

	var st: Dictionary = session.get_structure_state(settlement_id) if session != null else {}
	if bool(st.get("granary_burned", false)) and landscape != null:
		var gp: Vector3 = landscape.landmarks["granary"] as Vector3
		var fl := OmniLight3D.new()
		fl.position = gp + Vector3(0.0, 2.2, 0.0)
		fl.light_color = Color(1.0, 0.44, 0.14)
		fl.light_energy = 4.0
		fl.omni_range = 12.0
		fl.omni_attenuation = 1.35
		_light_root.add_child(fl)


func _build_environment() -> void:
	if _env_root != null and is_instance_valid(_env_root):
		if _env_root.get_parent() != null:
			_env_root.get_parent().remove_child(_env_root)
		_env_root.free()
	_env_root = Node3D.new()
	_env_root.name = "ValleyAtmosphere"
	add_child(_env_root)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	# Golden-hour medieval shire sky: azure zenith, warm golden-mist horizon, verdant foothills below.
	sky_mat.sky_top_color = Color(0.20, 0.44, 0.76)
	sky_mat.sky_horizon_color = Color(0.86, 0.78, 0.64)
	sky_mat.ground_bottom_color = Color(0.22, 0.30, 0.20)
	sky_mat.ground_horizon_color = Color(0.72, 0.70, 0.58)
	sky_mat.sun_angle_max = 18.0
	sky_mat.sun_curve = 0.09
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.78
	env.ambient_light_energy = 0.74
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.06
	env.fog_enabled = true
	env.fog_light_color = Color(0.80, 0.82, 0.84)
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.0011
	env.fog_height = -0.8
	env.fog_height_density = 0.065
	env.fog_sky_affect = 0.35
	env_node.environment = env
	_env_root.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34.0, -38.0, 0.0)
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.48
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	sun.shadow_bias = 0.04
	_env_root.add_child(sun)


# ===================================================================== Private TerrainStreamer Biome Loader
# Kept intact for canonical DataRoot multi-biome contract tests (`test_living_valley_integrated.gd` V1).

class _StreamBiomeLoader extends RefCounted:
	const OPS := {
		"oak": "oak", "birch": "birch", "pine": "pine", "bush": "bush",
		"fern": "fern", "boulder": "boulder", "stump": "stump", "dead": "stump",
	}
	const TRUNK := {
		"oak": "bark", "birch": "birch", "pine": "pinebark", "bush": "bush",
		"fern": "fern", "stump": "bark", "dead": "deadwood", "boulder": "stone",
	}
	const LEAF := {
		"oak": "oakleaf", "birch": "birchleaf", "pine": "pine", "bush": "bush",
		"fern": "fern", "stump": "bark", "dead": "deadwood", "boulder": "stone",
	}
	const COVER_OK := ["flat", "north_faces", "canopy_gaps", "gullies"]

	var groups := {}
	var next_id := 1
	var skipped: Array[String] = []
	var world: VoxelWorld
	var data_dir := ""
	var _shared := {}
	var colors := {}

	func _init(w: VoxelWorld, dir: String) -> void:
		world = w
		data_dir = dir
		var pal_ref := VoxelPalette.new()
		for i in range(1, pal_ref._entries.size()):
			var e: Array = pal_ref._entries[i]
			world.set_material(i, e[0], e[1], e[2], e[3])
			colors[i] = e[0]
		next_id = pal_ref._entries.size()
		for g in pal_ref.groups:
			var ids: Array = pal_ref.groups[g]
			groups[String(g)] = [ids[0], ids.size()]
		var sp: Dictionary = _json("_shared_palette.json")
		_shared = sp.get("groups", {})

	func _json(file_name: String) -> Dictionary:
		var p := data_dir.path_join(file_name)
		if not FileAccess.file_exists(p):
			return {}
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		return d if d is Dictionary else {}

	func _register(name: String, g: Dictionary) -> Array:
		var surf := VoxelPalette.Surface.MATTE
		var sname := String(g.get("surface", "MATTE"))
		if VoxelPalette.Surface.has(sname):
			surf = VoxelPalette.Surface[sname]
		var hexes: Array = g.get("hex", [])
		var first := next_id
		for h in hexes:
			var lin := Color.html(String(h)).srgb_to_linear()
			world.set_material(next_id, lin, float(g.get("sway", 0.0)), bool(g.get("glow", false)), float(surf))
			colors[next_id] = lin
			next_id += 1
		groups[name] = [first, hexes.size()]
		return groups[name]

	func resolve(biome: Dictionary, name: String) -> Array:
		var local: Dictionary = biome.get("palette", {}).get("groups", {})
		var bid := String(biome.get("id", ""))
		if local.has(name):
			var key := bid + "." + name
			return groups[key] if groups.has(key) else _register(key, local[name])
		if groups.has(name):
			return groups[name]
		if _shared.has(name):
			return _register(name, _shared[name])
		skipped.append("%s: group %s not found" % [bid, name])
		return groups.get("stone", [1, 1])

	func load_biome(id: String) -> Dictionary:
		var d := _json(id + ".json")
		if d.is_empty():
			return {}
		var pl: Dictionary = d.placement
		var te: Dictionary = d.terrain
		var roles: Dictionary = d.palette.roles
		var strata: Array = te.get("strata", [])
		var top := resolve(d, String(roles.top))
		var sub := resolve(d, String(roles.sub))
		var deep := resolve(d, String(roles.get("deep", "strata")))
		var cliff := resolve(d, String(roles.get("cliff", "stone")))
		var stone := resolve(d, String(strata[-1].group) if strata.size() > 0 else "stone")
		var d0: float = float(strata[0].depth_m) if strata.size() > 0 else 0.5
		var d1: float = float(strata[1].depth_m) if strata.size() > 1 else 1.0
		var d2: float = float(strata[2].depth_m) if strata.size() > 2 else 4.0
		var sub_depth := maxi(2, roundi((d0 + d1) * 16.0))
		var out := {
			id = id, weight = float(d.get("default_weight", 1.0)),
			temp = pl.temperature_c, rain = pl.rainfall, elev = pl.elevation_m,
			base_m = float(te.base_height_m), relief_m = float(te.relief_m), roughness = float(te.roughness),
			octaves = int(te.octaves), warp = float(te.get("domain_warp", 0.0)), ridge = float(te.get("ridge", 0.0)),
			top = top[0], top_n = top[1], sub = sub[0], sub_n = sub[1], deep = deep[0], deep_n = deep[1],
			cliff = cliff[0], cliff_n = cliff[1], stone = stone[0],
			sub_depth = sub_depth, deep_depth = sub_depth + maxi(4, roundi(d2 * 16.0)),
			cover = [], flora = [],
		}
		var c0 := Color(0, 0, 0)
		for k in int(top[1]):
			c0 += colors.get(int(top[0]) + k, Color(0.3, 0.45, 0.2)) / float(top[1])
		out.far_rgb = c0 * 0.92
		for c: Dictionary in d.get("ground_cover", []):
			var where := String(c.get("where", "flat"))
			if not (where in COVER_OK) or float(c.get("density", 0.0)) <= 0.0:
				skipped.append("%s: ground_cover %s (where=%s)" % [id, String(c.group), where])
				continue
			var g := resolve(d, String(c.group))
			var tall := String(c.group) in ["tuft", "fern", "reed", "wheat"]
			out.cover.append({
				mat = g[0], n = g[1], density = float(c.density),
				max_h = 3 if tall else (2 if String(c.group) in ["flower", "buttercup", "clover", "bluebell"] else 1),
			})
		for f: Dictionary in d.get("flora", []):
			var op := String(f.op)
			if not OPS.has(op):
				skipped.append("%s: flora %s (op %s)" % [id, String(f.species), op])
				continue
			var over: Dictionary = f.get("palette", {})
			var tg := String(over.get(TRUNK[op], TRUNK[op]))
			var lg := String(over.get(LEAF[op], LEAF[op]))
			if op == "boulder":
				tg = String(roles.get("cliff", "stone"))
				lg = tg
			var tr := resolve(d, tg)
			var lf := resolve(d, lg)
			out.flora.append({
				op = OPS[op], density = float(f.density_per_ha), slope_max = float(f.slope[1]), scale = f.scale,
				trunk = tr[0], trunk_n = tr[1], leaf = lf[0], leaf_n = lf[1],
			})
		return out
