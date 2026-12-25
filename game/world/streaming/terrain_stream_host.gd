class_name TerrainStreamHost
extends Node3D
## Reusable `Node3D` host driving native `TerrainStreamer` (`realm_voxel` GDExtension) for any
## open-world RealmGDX scene (Valley, World, Hamlet outskirts, or Travel).
##
## Architecture & MULTIPLAYER_READY guarantees:
##   - Zero player singletons: terrain focus and collision rings are parameterized solely by
##     observer world positions (`update_observers` / `set_observer`) and actor IDs (`set_actor`).
##   - Uses canonical `BiomeLoader` (backed by Step 0 `DataRoot` + canonical `VoxelPalette`) and
##     canonical game shaders (`res://shaders/voxel.gdshader`, `res://shaders/voxel_glow.gdshader`).
##   - Deterministic teardown (`teardown()` + automatic `_exit_tree()`): joins worker pools and
##     frees all RenderingServer / PhysicsServer3D RIDs with zero leaks.

const VOXEL_SCALE := 1.0 / 16.0
const SECTION_VOXELS := 64
const SECTION_METRES := 4.0

const DEFAULT_BIOMES: Array[String] = ["temperate_meadow", "mixed_forest", "pine_upland"]
const DEFAULT_HEIGHT_VOXELS := 512
const DEFAULT_UPLOAD_BUDGET_USEC := 2400
const DEFAULT_COLLISION_BUDGET_USEC := 1000
const DEFAULT_COLLISION_LOOKAHEAD_MS := 1000
const DEFAULT_RID_FREE_BUDGET_USEC := 450
const DEFAULT_UPLOAD_FLUSH_MS := 1.6
const DEFAULT_UPLOAD_MAX_VERTS := 260000
const DEFAULT_WORLD_THREADS := 4
const DEFAULT_LOD_THREADS := 2
const DEFAULT_RADII := {
	"mesh": 10,
	"collision": 2,
	"near_extra": 4,
	"lod_chunks": 8,
	"far_tiles": 8,
}

const VOXEL_SHADER_PATH := "res://shaders/voxel.gdshader"
const GLOW_SHADER_PATH := "res://shaders/voxel_glow.gdshader"

var world: VoxelWorld = null
var streamer: TerrainStreamer = null
var loader: BiomeLoader = null

var upload_budget_usec: int = DEFAULT_UPLOAD_BUDGET_USEC
var auto_process: bool = true

var _configured: bool = false
var _voxel_scale: float = VOXEL_SCALE
var _seed: int = 7
var _height_voxels: int = DEFAULT_HEIGHT_VOXELS
var _loaded_biome_ids: PackedStringArray = PackedStringArray()

var _observer_positions: Array[Vector3] = []
var _slot_observers: Dictionary = {}        # slot_id: int -> Vector3 (world metres)
var _actors: Dictionary = {}                # actor_id: int -> {"pos": Vector3, "vel": Vector3}
var _focus_dirty: bool = false

var _materials: Array[Material] = []        # keeps shader materials alive while RS holds RIDs
var _mat_voxel: ShaderMaterial = null
var _mat_lod: ShaderMaterial = null
var _mat_glow: ShaderMaterial = null


static func world_to_voxel(world_pos: Vector3, voxel_scale: float = VOXEL_SCALE) -> Vector3:
	return world_pos / voxel_scale


static func voxel_to_world(voxel_pos: Vector3, voxel_scale: float = VOXEL_SCALE) -> Vector3:
	return voxel_pos * voxel_scale


static func world_to_section(world_pos: Vector3) -> Vector2i:
	return Vector2i(floori(world_pos.x / SECTION_METRES), floori(world_pos.z / SECTION_METRES))


func is_configured() -> bool:
	return _configured and streamer != null and world != null


func get_voxel_scale() -> float:
	return _voxel_scale


func get_seed() -> int:
	return _seed


func get_height_voxels() -> int:
	return _height_voxels


func loaded_biome_ids() -> PackedStringArray:
	return _loaded_biome_ids.duplicate()


## Initializes `VoxelWorld`, `BiomeLoader`, materials, and native `TerrainStreamer`.
## Re-calling `setup()` safely tears down any previous active stream first.
func setup(cfg: Dictionary = {}) -> bool:
	if _configured or streamer != null or world != null:
		teardown()

	var scenario_rid: RID = _resolve_rid(cfg, "scenario", true)
	var space_rid: RID = _resolve_rid(cfg, "space", false)
	if not scenario_rid.is_valid() or not space_rid.is_valid():
		push_error("TerrainStreamHost.setup: valid scenario and space RIDs required (add host to SceneTree or pass scenario/space in cfg)")
		return false

	_voxel_scale = maxf(0.001, float(cfg.get("voxel_scale", VOXEL_SCALE)))
	_seed = int(cfg.get("seed", 7))
	_height_voxels = maxi(SECTION_VOXELS, int(cfg.get("height_voxels", DEFAULT_HEIGHT_VOXELS)))
	upload_budget_usec = maxi(100, int(cfg.get("upload_budget_usec", DEFAULT_UPLOAD_BUDGET_USEC)))
	auto_process = bool(cfg.get("auto_process", true))

	world = VoxelWorld.new()
	world.set_mesh_params(_voxel_scale, Vector3.ZERO)

	var data_dir := String(cfg.get("data_dir", ""))
	loader = BiomeLoader.new(world, data_dir)

	var biome_dicts: Array = _resolve_biomes(cfg)
	if biome_dicts.is_empty() or biome_dicts.size() > 64:
		push_error("TerrainStreamHost.setup: expected 1..64 biomes, got %d" % biome_dicts.size())
		teardown()
		return false

	_loaded_biome_ids = PackedStringArray()
	for raw_b in biome_dicts:
		if raw_b is Dictionary:
			_loaded_biome_ids.append(String((raw_b as Dictionary).get("id", "")))

	var mat_rids := _build_materials(cfg.get("materials", {}))

	streamer = TerrainStreamer.new()
	streamer.setup(world, scenario_rid, space_rid, mat_rids)

	var map_params: Dictionary = {
		"height": _height_voxels,
		"flora_mult": float(cfg.get("flora_mult", 1.0)),
		"cover_mult": float(cfg.get("cover_mult", 1.0)),
	}
	var extra_map: Variant = cfg.get("map_params", {})
	if extra_map is Dictionary:
		for k in (extra_map as Dictionary):
			map_params[k] = (extra_map as Dictionary)[k]
	map_params["height"] = _height_voxels

	if not streamer.set_map(_seed, biome_dicts, map_params):
		push_error("TerrainStreamHost.setup: TerrainStreamer.set_map failed")
		teardown()
		return false

	# Pre-configure options MUST be set before streamer.configure().
	streamer.set_option("cover_collides", bool(cfg.get("cover_collides", false)))

	var radii: Dictionary = DEFAULT_RADII.duplicate()
	var cfg_radii: Variant = cfg.get("radii", {})
	if cfg_radii is Dictionary:
		for k in (cfg_radii as Dictionary):
			radii[k] = int((cfg_radii as Dictionary)[k])

	var world_threads := maxi(1, int(cfg.get("world_threads", DEFAULT_WORLD_THREADS)))
	var lod_threads := maxi(1, int(cfg.get("lod_threads", DEFAULT_LOD_THREADS)))
	streamer.configure(_height_voxels, radii, world_threads, lod_threads)

	# Post-configure streaming options.
	streamer.set_option("skirts", bool(cfg.get("skirts", true)))
	streamer.set_option("lod", bool(cfg.get("lod", true)))
	streamer.set_option("far", bool(cfg.get("far", true)))
	streamer.set_option("shadows_lod", bool(cfg.get("shadows_lod", true)))
	streamer.set_option("collision_budget_usec", maxi(50, int(cfg.get("collision_budget_usec", DEFAULT_COLLISION_BUDGET_USEC))))
	streamer.set_option("collision_lookahead_ms", maxi(0, int(cfg.get("collision_lookahead_ms", DEFAULT_COLLISION_LOOKAHEAD_MS))))
	streamer.set_option("upload_flush_ms", maxf(0.2, float(cfg.get("upload_flush_ms", DEFAULT_UPLOAD_FLUSH_MS))))
	streamer.set_option("upload_max_verts", maxi(4000, int(cfg.get("upload_max_verts", DEFAULT_UPLOAD_MAX_VERTS))))
	streamer.set_option("rid_free_budget_usec", maxi(50, int(cfg.get("rid_free_budget_usec", DEFAULT_RID_FREE_BUDGET_USEC))))
	streamer.set_option("prewarm", bool(cfg.get("prewarm", true)))

	var fixed_verts := int(cfg.get("upload_vertices", 0))
	if fixed_verts > 0:
		streamer.set_option("upload_vertices", fixed_verts)

	var extra_opts: Variant = cfg.get("options", {})
	if extra_opts is Dictionary:
		for k in (extra_opts as Dictionary):
			var ks := String(k)
			if ks != "cover_collides":
				streamer.set_option(ks, (extra_opts as Dictionary)[k])

	_configured = true

	# Push any observers or actors registered prior to setup().
	if not _observer_positions.is_empty():
		_push_focus_points()
	if not _actors.is_empty():
		var actor_keys: Array = _actors.keys()
		actor_keys.sort()
		for raw_id in actor_keys:
			var aid := int(raw_id)
			var info: Dictionary = _actors[aid]
			var pos: Vector3 = info["pos"]
			var vel: Vector3 = info["vel"]
			streamer.set_actor(aid, pos / _voxel_scale, vel / _voxel_scale)

	return true


## Cleanly stops streaming, joins worker pools, frees all native RS/PS RIDs, and releases refs.
func teardown() -> void:
	_configured = false
	if streamer != null:
		streamer.clear()
		streamer = null
	loader = null
	world = null
	_mat_voxel = null
	_mat_lod = null
	_mat_glow = null
	_materials.clear()
	_loaded_biome_ids = PackedStringArray()
	_observer_positions.clear()
	_slot_observers.clear()
	_actors.clear()
	_focus_dirty = false


func _exit_tree() -> void:
	teardown()


func _process(_delta: float) -> void:
	if not _configured or not auto_process:
		return
	step_stream(upload_budget_usec)


## Advances one main-thread streaming frame under a bounded upload time budget (microseconds).
func step_stream(budget_usec: int = -1) -> int:
	if not _configured or streamer == null:
		return 0
	if _focus_dirty:
		_push_focus_points()
	var budget := upload_budget_usec if budget_usec < 0 else maxi(1, budget_usec)
	return streamer.update(budget)


## Pumps `step_stream()` until the streamer settles (0 jobs, 0 backlog, 0 holes) or `max_steps` elapses.
## Intended for loading screens, scene warm-up, and deterministic headless tests.
func step_until_settled(max_steps: int = 2000, budget_usec: int = -1, sleep_msec: int = 1, drain_frees: bool = false) -> bool:
	if not _configured or streamer == null:
		return false
	var budget := upload_budget_usec if budget_usec < 0 else maxi(1, budget_usec)
	for step_idx in maxi(1, max_steps):
		step_stream(budget)
		if step_idx >= 1 and streamer.is_settled():
			if not drain_frees:
				return true
			var st := streamer.get_state()
			if int(st.get("rid_free_queue", 0)) == 0 and int(st.get("ps_free_queue", 0)) == 0:
				return true
		if sleep_msec > 0:
			OS.delay_msec(sleep_msec)
	return streamer.is_settled()


# ---- Multi-observer & multi-actor streaming interface (ZERO player singletons) ----

## Sets the complete observer focus set in world metres (supports any number of player slots/cameras).
func update_observers(positions: Array[Vector3]) -> void:
	_slot_observers.clear()
	_observer_positions.clear()
	for pos: Vector3 in positions:
		_observer_positions.append(pos)
	_focus_dirty = true
	if _configured and streamer != null:
		_push_focus_points()


## Updates a single slot-keyed observer anchor in world metres (deterministic sorted slot order).
func set_observer(slot_id: int, world_pos: Vector3) -> void:
	_slot_observers[slot_id] = world_pos
	_rebuild_observers_from_slots()


## Removes a single slot-keyed observer anchor.
func remove_observer(slot_id: int) -> void:
	if _slot_observers.erase(slot_id):
		_rebuild_observers_from_slots()


## Clears all registered observers.
func clear_observers() -> void:
	_slot_observers.clear()
	_observer_positions.clear()
	_focus_dirty = true
	if _configured and streamer != null:
		_push_focus_points()


func get_observer_positions() -> Array[Vector3]:
	return _observer_positions.duplicate()


## Registers or updates a physics collision actor by stable actor/slot ID (world metres & m/s).
func set_actor(actor_id: int, world_pos: Vector3, world_vel: Vector3 = Vector3.ZERO) -> void:
	_actors[actor_id] = {"pos": world_pos, "vel": world_vel}
	if _configured and streamer != null:
		streamer.set_actor(actor_id, world_pos / _voxel_scale, world_vel / _voxel_scale)


## Removes a physics collision actor by ID.
func remove_actor(actor_id: int) -> void:
	_actors.erase(actor_id)
	if _configured and streamer != null:
		streamer.remove_actor(actor_id)


## Synchronizes a map of `{actor_id: Vector3}` or `{actor_id: {"pos": Vector3, "vel": Vector3}}`
## in deterministic sorted ID order, removing any departed IDs automatically.
func update_actor_slots(slots: Dictionary) -> void:
	var keep: Dictionary = {}
	var ids: Array = slots.keys()
	ids.sort()
	for raw_id in ids:
		var aid := int(raw_id)
		keep[aid] = true
		var entry: Variant = slots[raw_id]
		if entry is Vector3:
			set_actor(aid, entry as Vector3, Vector3.ZERO)
		elif entry is Dictionary:
			var ed: Dictionary = entry
			var p: Vector3 = ed.get("pos", Vector3.ZERO)
			var v: Vector3 = ed.get("vel", Vector3.ZERO)
			set_actor(aid, p, v)
	var existing_ids: Array = _actors.keys()
	existing_ids.sort()
	for raw_id in existing_ids:
		var aid := int(raw_id)
		if not keep.has(aid):
			remove_actor(aid)


func get_actor_ids() -> PackedInt32Array:
	var keys: Array = _actors.keys()
	keys.sort()
	var out := PackedInt32Array()
	for raw_id in keys:
		out.append(int(raw_id))
	return out


# ---- Terrain, collision, seam, and telemetry queries ----

func ground_height_voxel(gx: int, gz: int) -> int:
	return streamer.ground_height(gx, gz) if streamer != null else 0


## Ground top Y in world metres (top solid voxel surface = (ground_height + 1) * voxel_scale).
func ground_height_m(x_m: float, z_m: float) -> float:
	if streamer == null:
		return 0.0
	var gx := floori(x_m / _voxel_scale)
	var gz := floori(z_m / _voxel_scale)
	return float(streamer.ground_height(gx, gz) + 1) * _voxel_scale


func biome_at_voxel(gx: int, gz: int) -> String:
	return streamer.biome_at(gx, gz) if streamer != null else ""


func biome_at_world(x_m: float, z_m: float) -> String:
	if streamer == null:
		return ""
	return streamer.biome_at(floori(x_m / _voxel_scale), floori(z_m / _voxel_scale))


func biome_index_at_world(x_m: float, z_m: float) -> int:
	if streamer == null:
		return -1
	return streamer.biome_index_at(floori(x_m / _voxel_scale), floori(z_m / _voxel_scale))


func biome_counts(from_voxel: Vector3i, to_voxel: Vector3i, step: int = 16) -> PackedInt32Array:
	return streamer.biome_counts(from_voxel, to_voxel, maxi(1, step)) if streamer != null else PackedInt32Array()


func collision_ready_world(world_pos: Vector3, radius_sections: int = 1) -> bool:
	if not _configured or streamer == null:
		return false
	return streamer.collision_ready(world_pos / _voxel_scale, radius_sections)


func collision_reach_world(world_pos: Vector3, world_dir: Vector3, max_metres: float, radius_sections: int = 1) -> float:
	if not _configured or streamer == null:
		return -1.0
	var reach_vox := streamer.collision_reach(world_pos / _voxel_scale, world_dir / _voxel_scale, max_metres / _voxel_scale, radius_sections)
	return -1.0 if reach_vox < 0.0 else reach_vox * _voxel_scale


func is_settled() -> bool:
	return _configured and streamer != null and streamer.is_settled()


func map_hash() -> String:
	return streamer.map_hash() if streamer != null else ""


func get_state() -> Dictionary:
	return streamer.get_state() if streamer != null else {}


func get_metrics(reset: bool = false) -> Dictionary:
	return streamer.get_metrics(reset) if streamer != null else {}


func get_last_frame_profile() -> Dictionary:
	return streamer.get_last_frame_profile() if streamer != null else {}


func check_seams() -> Dictionary:
	return streamer.check_seams() if streamer != null else {}


func start_seam_audit() -> bool:
	return streamer.start_seam_audit() if streamer != null else false


func poll_seam_audit() -> Dictionary:
	return streamer.poll_seam_audit() if streamer != null else {"done": false, "active": false}


func place_prefab_volume(key: String, vol: VoxelVolume, origin_voxel: Vector3i, id_map: PackedInt32Array = PackedInt32Array()) -> bool:
	if streamer == null:
		return false
	return streamer.place_prefab_volume(key, vol, origin_voxel, id_map)


func prefab_count() -> int:
	return streamer.prefab_count() if streamer != null else 0


func set_option(key: String, value: Variant) -> void:
	if streamer != null:
		streamer.set_option(key, value)


func set_conditions_enabled(enabled: bool) -> void:
	if _mat_voxel != null:
		_mat_voxel.set_shader_parameter(&"conditions", 1.0 if enabled else 0.0)


func set_wetness_grid(tex: Texture3D, origin: Vector3, extent: Vector3) -> void:
	if _mat_voxel == null:
		return
	_mat_voxel.set_shader_parameter(&"wetness_grid", tex)
	_mat_voxel.set_shader_parameter(&"grid_origin", origin)
	_mat_voxel.set_shader_parameter(&"grid_extent", extent)
	_mat_voxel.set_shader_parameter(&"conditions", 1.0 if tex != null else 0.0)


# ---- Internals ----

func _resolve_rid(cfg: Dictionary, key: String, is_scenario: bool) -> RID:
	if cfg.has(key) and cfg[key] is RID:
		var r: RID = cfg[key]
		if r.is_valid():
			return r
	if cfg.has("world_3d") and cfg["world_3d"] is World3D:
		var cw: World3D = cfg["world_3d"]
		return cw.scenario if is_scenario else cw.space
	if is_inside_tree():
		var w3d := get_world_3d()
		if w3d != null:
			return w3d.scenario if is_scenario else w3d.space
	return RID()


func _resolve_biomes(cfg: Dictionary) -> Array:
	if cfg.has("biome_dicts") and cfg["biome_dicts"] is Array:
		var custom: Array = cfg["biome_dicts"]
		if not custom.is_empty():
			return custom
	if not cfg.has("biomes"):
		return loader.load_biomes(PackedStringArray(DEFAULT_BIOMES))
	var spec: Variant = cfg["biomes"]
	if spec is String or spec is StringName:
		var mode := String(spec).strip_edges().to_lower()
		match mode:
			"all", "*":
				return loader.load_all_biomes(true, true)
			"surface":
				return loader.load_surface_biomes(true)
			"surface_base":
				return loader.load_surface_biomes(false)
			_:
				return loader.load_biomes(PackedStringArray([mode]))
	if spec is PackedStringArray:
		var psa := spec as PackedStringArray
		return loader.load_all_biomes(true, true) if psa.is_empty() else loader.load_biomes(psa)
	if spec is Array:
		var ids := PackedStringArray()
		for item in (spec as Array):
			var s := String(item).strip_edges()
			if s != "":
				ids.append(s)
		return loader.load_all_biomes(true, true) if ids.is_empty() else loader.load_biomes(ids)
	return loader.load_biomes(PackedStringArray(DEFAULT_BIOMES))


func _build_materials(overrides: Variant) -> Dictionary:
	_materials.clear()
	_mat_voxel = null
	_mat_lod = null
	_mat_glow = null

	var ov: Dictionary = overrides if overrides is Dictionary else {}
	var rids: Dictionary = {}

	var vshader: Shader = load(VOXEL_SHADER_PATH) as Shader
	var gshader: Shader = load(GLOW_SHADER_PATH) as Shader

	if vshader != null:
		_mat_voxel = ShaderMaterial.new()
		_mat_voxel.shader = vshader
		_mat_voxel.set_shader_parameter(&"conditions", 0.0)
		_materials.append(_mat_voxel)

		_mat_lod = ShaderMaterial.new()
		_mat_lod.shader = vshader
		_mat_lod.set_shader_parameter(&"sway_scale", 0.0)
		_mat_lod.set_shader_parameter(&"conditions", 0.0)
		_materials.append(_mat_lod)

	if gshader != null:
		_mat_glow = ShaderMaterial.new()
		_mat_glow.shader = gshader
		_mat_glow.set_shader_parameter(&"energy", 2.0)
		_materials.append(_mat_glow)

	var defaults := {
		"voxel": _mat_voxel.get_rid() if _mat_voxel != null else RID(),
		"sway": _mat_voxel.get_rid() if _mat_voxel != null else RID(),
		"glow": _mat_glow.get_rid() if _mat_glow != null else RID(),
		"lod": _mat_lod.get_rid() if _mat_lod != null else RID(),
		"far": _mat_lod.get_rid() if _mat_lod != null else RID(),
	}

	for slot: String in ["voxel", "sway", "glow", "lod", "far"]:
		if ov.has(slot):
			var entry: Variant = ov[slot]
			if entry is Material:
				var m: Material = entry
				_materials.append(m)
				rids[slot] = m.get_rid()
			elif entry is RID:
				rids[slot] = entry
			else:
				rids[slot] = defaults[slot]
		else:
			rids[slot] = defaults[slot]

	return rids


func _rebuild_observers_from_slots() -> void:
	_observer_positions.clear()
	var slot_ids: Array = _slot_observers.keys()
	slot_ids.sort()
	for raw_id in slot_ids:
		_observer_positions.append(_slot_observers[int(raw_id)] as Vector3)
	_focus_dirty = true
	if _configured and streamer != null:
		_push_focus_points()


func _push_focus_points() -> void:
	_focus_dirty = false
	if streamer == null:
		return
	var pts := PackedVector3Array()
	for pos: Vector3 in _observer_positions:
		pts.append(pos / _voxel_scale)
	streamer.set_focus_points(pts)
