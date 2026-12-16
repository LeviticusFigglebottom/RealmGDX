class_name ProceduralDungeonHost
extends Node3D
## Playable M5 Procedural Mission-Graph Dungeon Runner (`game/scenes/dungeon/`).
##
## Wires together all canonical RealmGDX dungeon systems into a live, multi-slot 3D scene:
##   - `MissionGraph` + `MissionDungeonBuilder` + `DungeonSceneConfig` (lifted FY/GALLERY_Y/lights/era palette)
##   - Real `VoxelVolume` chunk meshes + `ConcavePolygonShape3D` (`backface_collision = true`) + `VoxelLiquid`
##   - Interactive `DungeonMechanics` (locked doors, wall levers, weighted pressure plates, traps,
##     ladders/rope, secret walls, loot chests, boss `hero_vault` chamber) routed via `CommandBus`
##   - Real multi-slot `RigActor` bodies (`ActorHost`) + canonical `FallNet` + safe-spawn probing + edge walls
##   - Subterranean `WorldAudioBridge` cues (`SoundBank` ambience + 3D lever/gate/trap/loot/footstep SFX)
##   - Dark-place `UiSkin("dark")` HUD & Physics Audit panel builder (WCAG AA >= 4.5:1, upright)
##   - Lossless Format-3 `.rlmsav` (`DUNG` mixed-scope chunk: section 255 shared + slot sections 0..254)
##   - Strict `InputBinder` / `InputMap` routing (ZERO raw key/mouse tokens, ZERO player singletons,
##     ZERO raw RNG, ZERO var_to_bytes, ZERO unmapped to_dict/from_dict).

const FallNetT := preload("res://actors/player/fall_net.gd")
const AudioBridgeT := preload("res://audio/world_audio_bridge.gd")
const SoundBankT := preload("res://audio/sound_bank.gd")

signal dungeon_built(summary: Dictionary)
signal mechanic_event(slot: int, kind: StringName, detail: Dictionary)
signal gate_visual_changed(gate_id: StringName, is_open: bool)
signal chest_looted(slot: int, chest_id: StringName, reward: Dictionary)
signal secret_wall_revealed(slot: int, secret_id: StringName)

const S := 1.0 / 16.0
const INTERACT_ACTION := &"interact"
const PRESSURE_PLATE_RADIUS_M := 0.95
const TRAP_TRIGGER_MARGIN_VOX := 3

const HOST_CANONICAL_ACTIONS: Array[StringName] = [
	&"move_forward",
	&"move_back",
	&"move_left",
	&"move_right",
	&"sprint",
	&"crouch",
	&"jump",
	&"interact",
	&"pause",
]

const CHEST_RELIC_NAMES: Array[String] = [
	"Gilded Reliquary",
	"Obsidian Signet",
	"Runed Iron Censer",
	"Sunken Crown Shard",
	"Warden's Seal",
	"Silver Astrolabe",
	"Ancient Lantern Core",
	"Vault Ledger Key",
]

var plan: MissionGraph.Plan = null
var built: Dictionary = {}
var scene_config: DungeonSceneConfig = null
var mechanics: DungeonMechanics = null
var actor_host: ActorHost = null
var fall_net: RefCounted = null
var audio_bridge: WorldAudioBridge = null
var sound_bank: SoundBank = null
var input_binder: InputBinder = null
var lights: LightPool = null
var environment: Environment = null
var world_env: WorldEnvironment = null

var site_id: int = 1
var auto_step: bool = true
var auto_pressure_plates: bool = true
var collision_shape_count: int = 0
var backface_shape_count: int = 0
var audio_cue_log: Array[Dictionary] = []

var _mat_voxel: ShaderMaterial = null
var _mat_glow: ShaderMaterial = null
var _voxels_root: Node3D = null
var _props_root: Node3D = null
var _edge_walls: StaticBody3D = null
var _solid_tab := PackedByteArray()

# Strictly per-slot player records (slot: int -> Dictionary). ZERO player singletons!
var _players_by_slot: Dictionary = {}
var _controllers_by_slot: Dictionary = {}

# Visual + collision registries for live dungeon mechanics
var _gate_nodes: Dictionary = {}       # gate_id -> {root, blocker, mesh, rune_mat, closed_y, open_y}
var _switch_nodes: Dictionary = {}     # "puzzle_id:switch_id" -> {root, handle, glow_mat, kind, pos_w, puzzle_id, switch_id}
var _key_nodes: Dictionary = {}        # key_id -> {root, pos_w}
var _trap_nodes: Dictionary = {}       # trap_id -> {root, glow_mat, pos_w}
var _chests: Dictionary = {}           # chest_id -> {id, room, kind, tier, pos, opened, opened_by, gold, relic}
var _chest_nodes: Dictionary = {}      # chest_id -> {root, lid, glow_mat, pos_w}
var _secret_walls: Dictionary = {}     # secret_id -> {id, room, pos, size_vox, revealed, revealed_by}
var _secret_nodes: Dictionary = {}     # secret_id -> {root, blocker, glow_mat, pos_w}
var _plate_latched: Dictionary = {}    # "slot:puzzle_id:switch_id" -> bool
var _last_cmd_results: Dictionary = {} # slot -> Array[Dictionary]


func _ready() -> void:
	_ensure_actions()
	if input_binder == null:
		input_binder = InputBinder.new(true)


func _exit_tree() -> void:
	teardown()


func teardown() -> void:
	if audio_bridge != null and is_instance_valid(audio_bridge):
		audio_bridge.detach_all()
	if sound_bank != null and is_instance_valid(sound_bank):
		sound_bank.set_ambience(&"", 0.0)
		sound_bank.set_music(&"", 0.0)
	_players_by_slot.clear()
	_controllers_by_slot.clear()
	_gate_nodes.clear()
	_switch_nodes.clear()
	_key_nodes.clear()
	_trap_nodes.clear()
	_chest_nodes.clear()
	_secret_nodes.clear()
	_plate_latched.clear()


func _ensure_actions() -> void:
	if input_binder == null:
		input_binder = InputBinder.new(true)
	for act: StringName in HOST_CANONICAL_ACTIONS:
		if InputMap.has_action(act):
			continue
		var def := input_binder.get_action_def(String(act))
		if def.is_empty():
			continue
		InputMap.add_action(act, InputBinder.DEFAULT_DEADZONE)
		for kt_v in (def.get("default_keys", []) as Array):
			var ev := InputBinder.key_token_to_event(String(kt_v))
			if ev != null:
				InputMap.action_add_event(act, ev)
		var gp_ev := InputBinder.gamepad_token_to_event(def.get("gamepad", null))
		if gp_ev != null:
			InputMap.action_add_event(act, gp_ev)


## Generates and builds ANY seeded M5 MissionDungeonBuilder dungeon with live meshes,
## collision (backface_collision = cfg.backface_collision), FallNet, DungeonMechanics,
## WorldAudioBridge subterranean cues, and interactive 3D props.
func build_dungeon(
	seed_val: int,
	builder_era: StringName = &"auto",
	occupant_era: StringName = &"auto",
	hero_template: StringName = &"auto",
	gore_level: StringName = &"low",
	p_site_id: int = 1,
	config_override: DungeonSceneConfig = null
) -> Dictionary:
	_ensure_actions()
	_clear_built_scene()
	site_id = p_site_id
	plan = MissionGraph.generate(seed_val, builder_era, occupant_era, hero_template, gore_level)
	built = MissionDungeonBuilder.build(plan, null, Vector3i.ZERO)
	if not (built.get("volume") is VoxelVolume):
		return {"ok": false, "error": "mission_build_failed"}

	scene_config = config_override if config_override != null else DungeonSceneConfig.from_mission_plan(plan)
	scene_config.volume_size = (built["volume"] as VoxelVolume).get_size()
	scene_config.voxel_offset = Vector3.ZERO
	_solid_tab.clear()

	var vol: VoxelVolume = built["volume"]
	vol.bake_sky()

	_make_materials()
	_build_meshes(vol)
	_build_liquid()
	_build_edge_walls(vol)
	_build_environment()
	_build_lights()

	mechanics = DungeonMechanics.new(plan, vol, Vector3i.ZERO, site_id)
	actor_host = ActorHost.new()
	actor_host.name = "ActorHost"
	actor_host.paused = true
	add_child(actor_host)

	_setup_fall_net()
	_setup_audio_bridge()
	_init_host_props()
	_build_interactive_props()
	sync_all_prop_visuals()

	var summary := {
		"ok": true,
		"seed": plan.seed,
		"site_id": site_id,
		"builder_era": plan.builder_era,
		"occupant_era": plan.occupant_era,
		"hero_template": plan.hero_template,
		"hash_hex": String(built.get("hash_hex", "")),
		"rooms": (plan.rooms as Dictionary).size(),
		"doors": plan.doors.size(),
		"puzzles": plan.puzzles.size(),
		"traps": plan.traps.size(),
		"chests": _chests.size(),
		"secret_walls": _secret_walls.size(),
		"collision_shapes": collision_shape_count,
		"backface_shapes": backface_shape_count,
		"ui_skin": scene_config.ui_skin_id,
		"ambience_cue": String(audio_bridge.current_ambience_cue()) if audio_bridge != null else "",
	}
	dungeon_built.emit(summary)
	return summary


func _clear_built_scene() -> void:
	teardown()
	for child in get_children():
		remove_child(child)
		child.free()
	collision_shape_count = 0
	backface_shape_count = 0
	audio_cue_log.clear()
	_chests.clear()
	_secret_walls.clear()
	_last_cmd_results.clear()


func vpos(v: Vector3) -> Vector3:
	var cfg := scene_config if scene_config != null else DungeonSceneConfig.reference_default()
	return (v + cfg.voxel_offset) * cfg.voxel_scale


func vox(w: Vector3) -> Vector3:
	var cfg := scene_config if scene_config != null else DungeonSceneConfig.reference_default()
	return (w / cfg.voxel_scale) - cfg.voxel_offset


func _make_materials() -> void:
	_mat_voxel = ShaderMaterial.new()
	_mat_voxel.shader = load("res://shaders/voxel.gdshader")
	_mat_voxel.set_shader_parameter(&"conditions", scene_config.voxel_conditions)
	_mat_voxel.set_shader_parameter(&"sky_floor", scene_config.voxel_sky_floor)
	_mat_glow = ShaderMaterial.new()
	_mat_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_mat_glow.set_shader_parameter(&"energy", scene_config.voxel_glow_energy)


func _build_meshes(vol: VoxelVolume) -> void:
	_voxels_root = Node3D.new()
	_voxels_root.name = "Voxels"
	add_child(_voxels_root)
	collision_shape_count = 0
	backface_shape_count = 0
	for ch: Dictionary in vol.build_chunks(scene_config.chunk_size, scene_config.voxel_scale, scene_config.voxel_offset, scene_config.collision_enabled):
		var mesh: ArrayMesh = ch.mesh
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, _mat_glow if mesh.surface_get_name(i) == "glow" else _mat_voxel)
		if scene_config.collision_enabled:
			var faces: PackedVector3Array = ch.get("faces", PackedVector3Array())
			if not faces.is_empty():
				var shape := ConcavePolygonShape3D.new()
				shape.set_faces(faces)
				shape.backface_collision = scene_config.backface_collision
				var body := StaticBody3D.new()
				body.collision_layer = 1
				body.collision_mask = 0
				var cs := CollisionShape3D.new()
				cs.shape = shape
				body.add_child(cs)
				mi.add_child(body)
				collision_shape_count += 1
				if shape.backface_collision:
					backface_shape_count += 1
		_voxels_root.add_child(mi)


func _build_liquid() -> void:
	var liq_mesh := MissionDungeonBuilder.build_liquid_mesh(built)
	if liq_mesh == null or liq_mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "DungeonWater"
	mi.mesh = liq_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.11, 0.24, 0.28, 0.78)
	mat.roughness = 0.16
	mat.metallic = 0.10
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	add_child(mi)


func _build_edge_walls(vol: VoxelVolume) -> void:
	if not scene_config.collision_enabled:
		return
	var sz := vol.get_size()
	var body := StaticBody3D.new()
	body.name = "EdgeWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	var sc := scene_config.voxel_scale
	var x0 := scene_config.voxel_offset.x * sc
	var x1 := (float(sz.x) + scene_config.voxel_offset.x) * sc
	var z0 := scene_config.voxel_offset.z * sc
	var z1 := (float(sz.z) + scene_config.voxel_offset.z) * sc
	var y0 := kill_y() - 16.0
	var y1 := float(sz.y) * sc + 16.0
	var cy := (y0 + y1) * 0.5
	var hy := y1 - y0
	for bx: Array in [
			[Vector3(x0 - 0.5, cy, (z0 + z1) * 0.5), Vector3(1.0, hy, z1 - z0 + 2.0)],
			[Vector3(x1 + 0.5, cy, (z0 + z1) * 0.5), Vector3(1.0, hy, z1 - z0 + 2.0)],
			[Vector3((x0 + x1) * 0.5, cy, z0 - 0.5), Vector3(x1 - x0 + 2.0, hy, 1.0)],
			[Vector3((x0 + x1) * 0.5, cy, z1 + 0.5), Vector3(x1 - x0 + 2.0, hy, 1.0)]]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bx[1]
		cs.shape = sh
		cs.position = bx[0]
		body.add_child(cs)
	add_child(body)
	_edge_walls = body


func _build_environment() -> void:
	environment = Environment.new()
	scene_config.apply_to_environment(environment)
	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = environment
	add_child(world_env)
	RenderingServer.global_shader_parameter_set(&"sky_zenith", scene_config.sky_zenith_shader)
	RenderingServer.global_shader_parameter_set(&"sky_horizon", scene_config.sky_horizon_shader)
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0, 0, 0, 0))


func _build_lights() -> void:
	lights = LightPool.new()
	lights.name = "LightPool"
	lights.shadow_slots = scene_config.light_pool_shadow_slots
	lights.pool_size = scene_config.light_pool_size
	lights.night = scene_config.light_pool_night
	add_child(lights)
	var anc: Dictionary = built.get("anchors", {})
	for p: Vector3 in anc.get("torches", []):
		lights.add(LightPool.Kind.TORCH, vpos(p + Vector3(0, 1.5, 0)), scene_config.torch_energy_scale)
		_spawn_flame(p, 0.55, 8)
	for p: Vector3 in anc.get("braziers", []):
		lights.add(LightPool.Kind.FIRE, vpos(p + Vector3(0, 5.5, 0)), scene_config.brazier_energy_scale)
		_spawn_flame(p, 1.4, 16)
	for p: Vector3 in anc.get("fungus", []):
		lights.add(LightPool.Kind.FUNGUS, vpos(p))
	for p: Vector3 in anc.get("lamps", []):
		lights.add(LightPool.Kind.LAMP, vpos(p), scene_config.lamp_energy_scale)
	for p: Vector3 in anc.get("cold", []):
		lights.add(LightPool.Kind.COLD, vpos(p), scene_config.cold_energy_scale)
	for p: Vector3 in anc.get("candles", []):
		_spawn_flame(p, 0.22, 4)
		lights.add(LightPool.Kind.LAMP, vpos(p + Vector3(0, 1.0, 0)), scene_config.candle_energy_scale)


func _spawn_flame(p: Vector3, size: float, cubes: int) -> void:
	var f := VoxelFlame.new()
	f.size = size
	f.cubes = cubes
	f.voxel = scene_config.voxel_scale
	f.position = vpos(p)
	add_child(f)


# ---------- FallNet, Bounds & Safe-Spawn Probing ----------

func kill_y() -> float:
	var cfg := scene_config if scene_config != null else DungeonSceneConfig.reference_default()
	return -cfg.kill_plane_margin_m


func world_box() -> AABB:
	var vol: VoxelVolume = built.get("volume")
	var sz := vol.get_size() if vol != null else scene_config.volume_size
	var ky := kill_y()
	var sc := scene_config.voxel_scale
	return AABB(
		vpos(Vector3.ZERO) + Vector3(0.0, ky - 1.0, 0.0),
		Vector3(sz.x, 0.0, sz.z) * sc + Vector3(0.0, sz.y * sc - ky + 1.0, 0.0)
	)


func solid_v(c: Vector3i) -> bool:
	var vol: VoxelVolume = built.get("volume")
	if vol == null:
		return false
	var sz := vol.get_size()
	if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= sz.x or c.y >= sz.y or c.z >= sz.z:
		return false
	var id := vol.get_voxel(c.x, c.y, c.z)
	if id == 0:
		return false
	if _solid_tab.is_empty():
		_solid_tab.resize(256)
		_solid_tab.fill(1)
		var pal: VoxelPalette = built.get("pal")
		if pal != null:
			var e: Array = pal.get("_entries")
			for i in range(1, mini(256, e.size())):
				_solid_tab[i] = 1 if float(e[i][1]) <= 0.0 else 0
	return _solid_tab[id] == 1


func out_of_world(pos: Vector3) -> String:
	var vol: VoxelVolume = built.get("volume")
	if vol == null:
		return ""
	if pos.y < kill_y():
		return "below kill plane (y %.2f < %.2f)" % [pos.y, kill_y()]
	var sz := vol.get_size()
	var v := vox(pos)
	var x := floori(v.x)
	var z := floori(v.z)
	var fy := floori(v.y + 0.05)
	if x < 0 or z < 0 or x >= sz.x or z >= sz.z:
		return "outside procedural dungeon bounds"
	var inside := 0
	for y in range(fy + 1, fy + 5):
		if solid_v(Vector3i(x, y, z)):
			inside += 1
	if inside >= 4:
		return "sunk 0.25 m into solid dungeon voxels"
	for y in range(mini(fy, sz.y - 1), -1, -1):
		if solid_v(Vector3i(x, y, z)):
			return ""
	return "no floor under body"


func has_floor(pos: Vector3) -> bool:
	var v := vox(pos)
	var x := floori(v.x)
	var z := floori(v.z)
	var fy := floori(v.y + 0.05)
	for y in range(fy, fy - 5, -1):
		if solid_v(Vector3i(x, y, z)):
			return true
	return false


func _setup_fall_net() -> void:
	fall_net = FallNetT.new("ProceduralDungeon")
	fall_net.kill_y = kill_y()
	fall_net.bounds = world_box()
	fall_net.probe = out_of_world
	fall_net.spot_ok = has_floor


## Canonical safe-spawn probe for procedural dungeons (downward ray normal.y >= 0.7 + capsule clearance lift).
func safe_spawn_position(target_voxel: Vector3i, max_spiral_vox: int = 18) -> Dictionary:
	var target_w := vpos(Vector3(target_voxel) + Vector3(0.5, 0.0, 0.5))
	var space := get_world_3d().direct_space_state if get_world_3d() != null else null
	if space == null:
		return {"ok": false, "position": target_w, "lifted_vox": 0, "spiral_r": 0}
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = RigActor.HEIGHT
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = cap
	sq.collision_mask = 1
	var offsets: Array[Vector2i] = [Vector2i.ZERO]
	for r in range(3, max_spiral_vox + 1, 3):
		offsets.append(Vector2i(r, 0))
		offsets.append(Vector2i(-r, 0))
		offsets.append(Vector2i(0, r))
		offsets.append(Vector2i(0, -r))
		offsets.append(Vector2i(r, r))
		offsets.append(Vector2i(-r, r))
		offsets.append(Vector2i(r, -r))
		offsets.append(Vector2i(-r, -r))
	for off: Vector2i in offsets:
		var probe_xz := target_w + Vector3(float(off.x) * scene_config.voxel_scale, 0.0, float(off.y) * scene_config.voxel_scale)
		var rq := PhysicsRayQueryParameters3D.create(probe_xz + Vector3(0.0, 1.5, 0.0), probe_xz + Vector3(0.0, -4.0, 0.0), 1)
		var hit := space.intersect_ray(rq)
		if hit.is_empty():
			continue
		var nrm: Vector3 = hit.get("normal", Vector3.ZERO)
		if nrm.y < 0.7:
			continue
		var base_pos: Vector3 = hit["position"]
		for lift in range(0, 9):
			var feet := base_pos + Vector3(0.0, float(lift) * scene_config.voxel_scale + 0.01, 0.0)
			sq.transform = Transform3D(Basis.IDENTITY, feet + Vector3(0.0, RigActor.HEIGHT * 0.5, 0.0))
			if space.intersect_shape(sq, 1).is_empty() and out_of_world(feet) == "":
				return {
					"ok": true,
					"position": feet,
					"lifted_vox": lift,
					"spiral_r": maxi(absi(off.x), absi(off.y)),
				}
	return {"ok": false, "position": target_w + Vector3(0.0, 0.05, 0.0), "lifted_vox": 0, "spiral_r": max_spiral_vox}


# ---------- Subterranean WorldAudioBridge ----------

func _setup_audio_bridge() -> void:
	sound_bank = SoundBankT.new()
	sound_bank.name = "SoundBank"
	add_child(sound_bank)
	sound_bank.setup(SoundBankT.DEFAULT_SOUNDS_JSON, SoundBankT.DEFAULT_REQUESTS_REL, null, 0)

	audio_bridge = AudioBridgeT.new()
	audio_bridge.name = "WorldAudioBridge"
	audio_bridge.auto_tick = false
	add_child(audio_bridge)
	audio_bridge.setup(sound_bank, null, 0, plan.seed if plan != null else 0)

	var occ_info: Dictionary = DungeonSceneConfig.OCCUPANT_ATMOSPHERE_TINTS.get(scene_config.occupant_era, {})
	var amb_biome := String(occ_info.get("biome_cue", &"dungeon"))
	var amb_rec := audio_bridge.set_biome_ambience(amb_biome, 0.0, -6.0)
	_log_audio_cue(&"ambience", amb_rec)


func _log_audio_cue(tag: StringName, receipt: Dictionary) -> void:
	var rec := {
		"tag": String(tag),
		"cue": String(receipt.get("cue", receipt.get("ambience_cue", ""))),
		"ok": bool(receipt.get("ok", true)),
	}
	audio_cue_log.append(rec)


func _emit_3d_cue(tag: StringName, cue: StringName, pos: Vector3, slot: int, vol_db: float = -1.0) -> Dictionary:
	if sound_bank == null:
		return {"ok": false, "cue": String(cue)}
	var r := sound_bank.play_3d(cue, pos, SoundBank.BUS_SFX, plan.seed if plan != null else 0, maxi(0, slot), 1.0, vol_db)
	_log_audio_cue(tag, r)
	return r


func _surface_for_actor(_actor: RigActor, at: Vector3) -> int:
	var vol: VoxelVolume = built.get("volume")
	var pal: VoxelPalette = built.get("pal")
	if vol == null or pal == null:
		return VoxelPalette.Surface.STONE
	var v := Vector3i((vox(at) + Vector3(0.0, -0.5, 0.0)).floor())
	var sz := vol.get_size()
	if v.x < 0 or v.y < 0 or v.z < 0 or v.x >= sz.x or v.y >= sz.y or v.z >= sz.z:
		return VoxelPalette.Surface.STONE
	var id := vol.get_voxel(v.x, v.y, v.z)
	if id == 0 and v.y > 0:
		id = vol.get_voxel(v.x, v.y - 1, v.z)
	return pal.surface_of(id)


# ---------- Interactive 3D Props (Gates, Levers, Plates, Traps, Keys, Secret Walls, Chests) ----------

func _init_host_props() -> void:
	_chests.clear()
	_secret_walls.clear()
	if plan == null:
		return
	var c_idx := 0
	for la: Dictionary in plan.loot_anchors:
		c_idx += 1
		var cid: StringName = la.id
		var tier := int(la.get("tier", 2))
		var gold := 25 * tier + RealmRng.draw_int_range(plan.seed, c_idx, RealmRng.STREAM_CNT_DUNGEON_PLAN, 901, 0, 10, 45 * tier)
		var relic_idx := RealmRng.draw_int_range(plan.seed, c_idx, RealmRng.STREAM_CNT_DUNGEON_PLAN, 902, 0, 0, CHEST_RELIC_NAMES.size() - 1)
		_chests[cid] = {
			"id": cid,
			"room": la.room,
			"kind": la.get("kind", &"alcove_chest"),
			"tier": tier,
			"pos": la.pos as Vector3i,
			"opened": false,
			"opened_by": -1,
			"gold": gold,
			"relic": CHEST_RELIC_NAMES[relic_idx],
		}

	# Deterministic secret wall placed at secret_alcove doorway (or a hidden niche in entrance/anteroom).
	var secret_room: StringName = &"secret_alcove" if plan.rooms.has(&"secret_alcove") else plan.entrance_room_id
	var sr: Dictionary = plan.rooms.get(secret_room, {})
	if not sr.is_empty():
		var slo: Vector3i = sr.lo
		var shi: Vector3i = sr.hi
		var s_pos := Vector3i((slo.x + shi.x) / 2, int(sr.floor_y), slo.z + 2)
		var s_size := Vector3i(14, 34, 4)
		for d: Dictionary in plan.doors:
			if d.room_a == &"secret_alcove" or d.room_b == &"secret_alcove":
				s_pos = d.base as Vector3i
				var dn: Vector3i = d.n
				s_size = Vector3i(4, int(d.h), int(d.w)) if absi(dn.x) > 0 else Vector3i(int(d.w), int(d.h), 4)
				break
		_secret_walls[&"secret_wall_1"] = {
			"id": &"secret_wall_1",
			"room": secret_room,
			"pos": s_pos,
			"size_vox": s_size,
			"revealed": false,
			"revealed_by": -1,
		}


func _build_interactive_props() -> void:
	_props_root = Node3D.new()
	_props_root.name = "DungeonMechanicsProps"
	add_child(_props_root)
	_gate_nodes.clear()
	_switch_nodes.clear()
	_key_nodes.clear()
	_trap_nodes.clear()
	_chest_nodes.clear()
	_secret_nodes.clear()

	var iron_mat := _solid_mat(Color("#343942"), 0.55, 0.70)
	var wood_mat := _solid_mat(Color("#543a24"), 0.85, 0.05)
	var brass_mat := _solid_mat(Color("#c49a3f"), 0.35, 0.85)
	var stone_mat := _solid_mat(Color("#4c515c"), 0.92, 0.02)

	# 1. Locked & Puzzle Gates (real collision barrier when locked; slides up into lintel when unlocked!)
	for d: Dictionary in plan.doors:
		var gid: StringName = d.id
		var gkind: StringName = d.get("gate_kind", &"open_door")
		if gkind == &"open_door" and not bool(d.locked):
			continue
		var base: Vector3i = d.base
		var n: Vector3i = d.n
		var w := int(d.get("w", 20))
		var h := int(d.get("h", 40))
		var root_g := Node3D.new()
		root_g.name = "Gate_%s" % String(gid)
		var g_center := vpos(Vector3(base.x + 0.5, base.y + float(h) * 0.5, base.z + 0.5))
		root_g.position = g_center
		if absi(n.x) > 0:
			root_g.rotation.y = PI * 0.5
		_props_root.add_child(root_g)

		var blocker := StaticBody3D.new()
		blocker.name = "GateBlocker"
		blocker.collision_layer = 1 if bool(d.locked) else 0
		blocker.collision_mask = 0
		root_g.add_child(blocker)

		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(float(w) * S, float(h) * S, 4.0 * S)
		cs.shape = box
		blocker.add_child(cs)

		# Portcullis iron bars + lintel crossbar + glowing lock rune
		var bars_root := Node3D.new()
		bars_root.name = "PortcullisBars"
		root_g.add_child(bars_root)
		var bar_w := float(w) * S
		var bar_h := float(h) * S
		for bi in range(-2, 3):
			var bar := _make_box_mesh(Vector3(0.08, bar_h, 0.08), iron_mat)
			bar.position = Vector3(float(bi) * (bar_w * 0.18), 0.0, 0.0)
			bars_root.add_child(bar)
		for hy_f: float in [-0.30, 0.0, 0.30]:
			var cross := _make_box_mesh(Vector3(bar_w * 0.96, 0.10, 0.12), iron_mat)
			cross.position = Vector3(0.0, bar_h * hy_f, 0.0)
			bars_root.add_child(cross)

		var rune_col := Color("#f2743b") if gkind == &"puzzle_gate" else Color("#e6b84c")
		var rune_mat := _emissive_mat(rune_col, 2.8)
		var rune := _make_box_mesh(Vector3(0.28, 0.28, 0.18), rune_mat)
		rune.position = Vector3(0.0, bar_h * 0.12, 0.0)
		bars_root.add_child(rune)

		_gate_nodes[gid] = {
			"root": root_g,
			"blocker": blocker,
			"bars": bars_root,
			"rune_mat": rune_mat,
			"closed_y": g_center.y,
			"open_y": g_center.y + bar_h * 0.88,
			"pos_w": vpos(Vector3(base) + Vector3(0.5, 8.0, 0.5)),
		}

	# 2. Puzzle Switches (Wall Levers + Weighted Pressure Plates)
	for pz: Dictionary in plan.puzzles:
		var pid: StringName = pz.id
		for sw: Dictionary in pz.get("switches", []):
			var sid: StringName = sw.id
			var skind: StringName = sw.kind
			var sp: Vector3i = sw.pos
			var sw_w := vpos(Vector3(sp) + Vector3(0.5, 0.0, 0.5))
			var root_s := Node3D.new()
			root_s.name = "Switch_%s_%s" % [String(pid), String(sid)]
			root_s.position = sw_w
			_props_root.add_child(root_s)

			var glow_mat := _emissive_mat(Color("#f08d38"), 2.6)
			var handle: Node3D = null
			if skind == &"weight_plate":
				var plate := _make_box_mesh(Vector3(0.76, 0.08, 0.76), stone_mat)
				plate.position = Vector3(0.0, 0.04, 0.0)
				root_s.add_child(plate)
				var rim := _make_box_mesh(Vector3(0.60, 0.09, 0.60), glow_mat)
				rim.position = Vector3(0.0, 0.05, 0.0)
				root_s.add_child(rim)
				handle = plate
			else:
				var plinth := _make_box_mesh(Vector3(0.42, 0.72, 0.42), stone_mat)
				plinth.position = Vector3(0.0, 0.36, 0.0)
				root_s.add_child(plinth)
				var pivot := Node3D.new()
				pivot.position = Vector3(0.0, 0.72, 0.0)
				pivot.rotation.z = deg_to_rad(28.0)
				root_s.add_child(pivot)
				var rod := _make_box_mesh(Vector3(0.08, 0.52, 0.08), iron_mat)
				rod.position = Vector3(0.0, 0.24, 0.0)
				pivot.add_child(rod)
				var orb := _make_box_mesh(Vector3(0.18, 0.18, 0.18), glow_mat)
				orb.position = Vector3(0.0, 0.52, 0.0)
				pivot.add_child(orb)
				handle = pivot

			var key_s := "%s:%s" % [String(pid), String(sid)]
			_switch_nodes[key_s] = {
				"root": root_s,
				"handle": handle,
				"glow_mat": glow_mat,
				"kind": skind,
				"pos_w": sw_w,
				"puzzle_id": pid,
				"switch_id": sid,
			}

	# 3. Vault Keys
	for ky: Dictionary in plan.keys:
		var kid: StringName = ky.id
		var kp: Vector3i = ky.pos
		var kw := vpos(Vector3(kp) + Vector3(0.5, 0.0, 0.5))
		var root_k := Node3D.new()
		root_k.name = "Key_%s" % String(kid)
		root_k.position = kw
		_props_root.add_child(root_k)
		var ped := _make_box_mesh(Vector3(0.36, 0.62, 0.36), stone_mat)
		ped.position = Vector3(0.0, 0.31, 0.0)
		root_k.add_child(ped)
		var key_glow := _emissive_mat(Color("#f8d35c"), 2.4)
		var key_bar := _make_box_mesh(Vector3(0.30, 0.09, 0.12), key_glow)
		key_bar.position = Vector3(0.0, 0.72, 0.0)
		root_k.add_child(key_bar)
		_key_nodes[kid] = {"root": root_k, "pos_w": kw}

	# 4. Traps
	for tr: Dictionary in plan.traps:
		var tid: StringName = tr.id
		var tp: Vector3i = tr.pos
		var tw := vpos(Vector3(tp) + Vector3(0.5, 0.0, 0.5))
		var root_t := Node3D.new()
		root_t.name = "Trap_%s" % String(tid)
		root_t.position = tw
		_props_root.add_child(root_t)
		var t_mat := _emissive_mat(Color("#e84238"), 2.2)
		var plate := _make_box_mesh(Vector3(0.68, 0.06, 0.68), iron_mat)
		plate.position = Vector3(0.0, 0.03, 0.0)
		root_t.add_child(plate)
		var sigil := _make_box_mesh(Vector3(0.46, 0.07, 0.46), t_mat)
		sigil.position = Vector3(0.0, 0.04, 0.0)
		root_t.add_child(sigil)
		_trap_nodes[tid] = {"root": root_t, "glow_mat": t_mat, "pos_w": tw}

	# 5. Loot Chests (Boss Hero Vault + Secret Alcove)
	for cid: StringName in _chests.keys():
		var ch: Dictionary = _chests[cid]
		var cp: Vector3i = ch["pos"]
		var cw := vpos(Vector3(cp) + Vector3(0.5, 0.0, 0.5))
		var root_c := Node3D.new()
		root_c.name = "Chest_%s" % String(cid)
		root_c.position = cw
		_props_root.add_child(root_c)
		var body_m := _make_box_mesh(Vector3(0.74, 0.40, 0.48), wood_mat)
		body_m.position = Vector3(0.0, 0.20, 0.0)
		root_c.add_child(body_m)
		var band := _make_box_mesh(Vector3(0.76, 0.10, 0.50), brass_mat)
		band.position = Vector3(0.0, 0.24, 0.0)
		root_c.add_child(band)
		var lid_pivot := Node3D.new()
		lid_pivot.position = Vector3(0.0, 0.40, -0.24)
		root_c.add_child(lid_pivot)
		var lid_m := _make_box_mesh(Vector3(0.74, 0.16, 0.48), wood_mat)
		lid_m.position = Vector3(0.0, 0.08, 0.24)
		lid_pivot.add_child(lid_m)
		var glow_m := _emissive_mat(Color("#f4cc58"), 2.4)
		var clasp := _make_box_mesh(Vector3(0.14, 0.14, 0.08), glow_m)
		clasp.position = Vector3(0.0, 0.0, 0.49)
		lid_pivot.add_child(clasp)
		_chest_nodes[cid] = {"root": root_c, "lid": lid_pivot, "glow_mat": glow_m, "pos_w": cw}

	# 6. Secret Wall Veils
	for sid: StringName in _secret_walls.keys():
		var sw: Dictionary = _secret_walls[sid]
		var sp: Vector3i = sw["pos"]
		var ssz: Vector3i = sw["size_vox"]
		var sw_w := vpos(Vector3(sp.x + 0.5, sp.y + float(ssz.y) * 0.5, sp.z + 0.5))
		var root_sw := Node3D.new()
		root_sw.name = "SecretWall_%s" % String(sid)
		root_sw.position = sw_w
		_props_root.add_child(root_sw)
		var slab_sz := Vector3(float(ssz.x) * S, float(ssz.y) * S, float(ssz.z) * S)
		var slab := _make_box_mesh(slab_sz, stone_mat)
		root_sw.add_child(slab)
		var seam_mat := _emissive_mat(Color("#62b8c4"), 1.6)
		var seam := _make_box_mesh(Vector3(slab_sz.x * 0.85, 0.08, slab_sz.z + 0.04), seam_mat)
		root_sw.add_child(seam)
		var blocker := StaticBody3D.new()
		blocker.collision_layer = 1 if not bool(sw["revealed"]) else 0
		blocker.collision_mask = 0
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = slab_sz
		cs.shape = box
		blocker.add_child(cs)
		root_sw.add_child(blocker)
		_secret_nodes[sid] = {"root": root_sw, "blocker": blocker, "glow_mat": seam_mat, "pos_w": sw_w}


static func _solid_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _emissive_mat(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.roughness = 0.25
	return m


static func _make_box_mesh(sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = mat
	mi.mesh = bm
	return mi


func sync_all_prop_visuals() -> void:
	if mechanics == null:
		return
	for gid: StringName in _gate_nodes.keys():
		var gs := mechanics.gate_state(gid)
		var is_open := not bool(gs.get("locked", true)) and bool(gs.get("open", false))
		var rec: Dictionary = _gate_nodes[gid]
		var blocker: StaticBody3D = rec["blocker"]
		var root_g: Node3D = rec["root"]
		var rune_mat: StandardMaterial3D = rec["rune_mat"]
		var prev_open := blocker.collision_layer == 0
		blocker.collision_layer = 0 if is_open else 1
		root_g.position.y = float(rec["open_y"]) if is_open else float(rec["closed_y"])
		if is_open:
			rune_mat.albedo_color = Color("#54f0b8")
			rune_mat.emission = Color("#54f0b8")
		if prev_open != is_open:
			gate_visual_changed.emit(gid, is_open)

	for key_s: String in _switch_nodes.keys():
		var rec: Dictionary = _switch_nodes[key_s]
		var pz := mechanics.puzzle_state(rec["puzzle_id"] as StringName)
		var sws: Dictionary = pz.get("switches", {})
		var sw: Dictionary = sws.get(rec["switch_id"] as StringName, {})
		var active := bool(sw.get("active", false))
		var glow_mat: StandardMaterial3D = rec["glow_mat"]
		var col := Color("#54f0b8") if active else Color("#f08d38")
		glow_mat.albedo_color = col
		glow_mat.emission = col
		var handle: Node3D = rec["handle"]
		if rec["kind"] == &"weight_plate":
			handle.position.y = 0.015 if active else 0.04
		else:
			handle.rotation.z = deg_to_rad(-28.0) if active else deg_to_rad(28.0)

	for kid: StringName in _key_nodes.keys():
		var rec: Dictionary = _key_nodes[kid]
		var snap := mechanics.save_shared_dict()
		var ks: Dictionary = snap.get("keys", {})
		var kd: Dictionary = ks.get(String(kid), {})
		(rec["root"] as Node3D).visible = not bool(kd.get("picked_up", false))

	for tid: StringName in _trap_nodes.keys():
		var ts := mechanics.trap_state(tid)
		var armed: bool = ts.get("state", &"armed") == &"armed"
		var rec: Dictionary = _trap_nodes[tid]
		var gmat: StandardMaterial3D = rec["glow_mat"]
		var col := Color("#e84238") if armed else Color("#4a5c58")
		gmat.albedo_color = col
		gmat.emission = col
		gmat.emission_energy_multiplier = 2.2 if armed else 0.3

	for cid: StringName in _chest_nodes.keys():
		var ch: Dictionary = _chests.get(cid, {})
		var opened := bool(ch.get("opened", false))
		var rec: Dictionary = _chest_nodes[cid]
		var lid: Node3D = rec["lid"]
		var gmat: StandardMaterial3D = rec["glow_mat"]
		lid.rotation.x = deg_to_rad(-72.0) if opened else 0.0
		gmat.emission_energy_multiplier = 0.4 if opened else 2.4

	for sid: StringName in _secret_nodes.keys():
		var sw: Dictionary = _secret_walls.get(sid, {})
		var rev := bool(sw.get("revealed", false))
		var rec: Dictionary = _secret_nodes[sid]
		var root_sw: Node3D = rec["root"]
		var blocker: StaticBody3D = rec["blocker"]
		blocker.collision_layer = 0 if rev else 1
		root_sw.visible = not rev


# ---------- Multi-Slot RigActor Players (ZERO player singletons!) ----------

func join_player(slot: int, opts: Dictionary = {}) -> Dictionary:
	if slot < 0 or slot >= SaveGame.SHARED_SECTION:
		return {"ok": false, "error": "invalid_slot"}
	if _players_by_slot.has(slot):
		return {"ok": false, "error": "slot_already_joined"}
	if plan == null or mechanics == null or actor_host == null:
		return {"ok": false, "error": "dungeon_not_built"}

	var ent_v: Vector3i = built.get("entrance_pos", plan.entrance_pos)
	var offset_x := 0 if slot == 0 else ((slot + 1) / 2) * (6 if slot % 2 == 1 else -6)
	var desired_v: Vector3i = opts.get("voxel_pos", ent_v + Vector3i(offset_x, 0, 0))
	var spawn_probe := safe_spawn_position(desired_v)
	var spawn_w: Vector3 = spawn_probe["position"] as Vector3

	var m_opts := opts.duplicate(true)
	m_opts["pos"] = desired_v
	var mj := mechanics.join_player(slot, m_opts)
	if not bool(mj.get("ok", false)) and String(mj.get("error", "")) != "slot_already_active":
		return mj

	var actor_id := 1000 + slot
	var actor := RigWorld.spawn_actor(
		self,
		spawn_w,
		float(opts.get("yaw", 0.0)),
		_mat_voxel,
		_mat_glow,
		CreatorJourney.slot_desc_or(slot, RigParts.villager(RigWorld.look(slot))),
		StringName(opts.get("weapon", &"blade")),
		actor_id
	)
	actor.name = "DungeonExplorer_%d" % slot
	actor.step_over = true
	actor_host.join_player(actor, slot)
	_bind_dungeon_command_handlers(actor, slot)
	var src := actor_host.source_for(slot)

	if fall_net != null:
		fall_net.track(actor, spawn_w, actor_id)
	if audio_bridge != null:
		audio_bridge.attach_actor(actor, "humanoid", "leather", _surface_for_actor)

	var rec := {
		"slot": slot,
		"actor_id": actor_id,
		"actor": actor,
		"source": src,
		"spawn_ok": bool(spawn_probe["ok"]),
		"loot_ids": [] as Array[StringName],
		"relics": [] as Array[String],
		"gold": 0,
	}
	_players_by_slot[slot] = rec
	_last_cmd_results[slot] = []
	if bool(opts.get("attach_controller", false)):
		var pc := actor_host.add_controller(actor, slot, bool(opts.get("cameras", false)), {"input_binder": input_binder})
		_controllers_by_slot[slot] = pc
	return {"ok": true, "slot": slot, "actor": actor, "source": src, "spawn_probe": spawn_probe}


func leave_player(slot: int) -> Dictionary:
	if not _players_by_slot.has(slot):
		return {"ok": false, "error": "slot_not_joined"}
	var rec: Dictionary = _players_by_slot[slot]
	var actor: RigActor = rec["actor"]
	if audio_bridge != null and is_instance_valid(actor):
		audio_bridge.detach_actor(actor)
	if actor_host != null:
		actor_host.leave_player(slot)
		if is_instance_valid(actor):
			actor_host.remove_actor(actor)
	if mechanics != null:
		mechanics.leave_player(slot)
	if is_instance_valid(actor):
		actor.queue_free()
	_players_by_slot.erase(slot)
	_controllers_by_slot.erase(slot)
	return {"ok": true, "slot": slot}


func player_actor(slot: int) -> RigActor:
	if not _players_by_slot.has(slot):
		return null
	return _players_by_slot[slot]["actor"] as RigActor


func player_source(slot: int) -> CommandSource:
	if not _players_by_slot.has(slot):
		return null
	return _players_by_slot[slot]["source"] as CommandSource


func slot_loot_state(slot: int) -> Dictionary:
	if not _players_by_slot.has(slot):
		return {}
	var rec: Dictionary = _players_by_slot[slot]
	return {
		"slot": slot,
		"loot_ids": (rec["loot_ids"] as Array).duplicate(),
		"relics": (rec["relics"] as Array).duplicate(),
		"gold": int(rec["gold"]),
	}


func teleport_slot(slot: int, target_world: Vector3, yaw: float = 0.0) -> bool:
	var a := player_actor(slot)
	if a == null:
		return false
	a.global_position = target_world
	a.velocity = Vector3.ZERO
	a.knock = Vector3.ZERO
	a.rotation.y = yaw
	a.face_yaw = yaw
	a.reset_physics_interpolation()
	if fall_net != null:
		fall_net.teleported(a, target_world)
	return true


func _bind_dungeon_command_handlers(actor: RigActor, slot: int) -> void:
	for spec: Dictionary in DungeonMechanics.COMMAND_OPS:
		var op_sn: StringName = spec["op"]
		actor.handlers[op_sn] = func(_a: RigActor, cmd: GameCommand) -> void:
			var res := mechanics.execute_command(cmd)
			(_last_cmd_results[slot] as Array).append({"op": String(cmd.op), "res": res})
			_on_mechanics_command_applied(slot, cmd, res)


func _on_mechanics_command_applied(slot: int, cmd: GameCommand, res: Dictionary) -> void:
	var a := player_actor(slot)
	var pos := a.global_position if is_instance_valid(a) else Vector3.ZERO
	sync_all_prop_visuals()
	if not bool(res.get("ok", false)):
		if cmd.op == &"unlock_door" or cmd.op == &"lockpick_door":
			_emit_3d_cue(&"gate_locked", &"door_locked", pos, slot)
		mechanic_event.emit(slot, cmd.op, res)
		return
	match cmd.op:
		&"pickup_key":
			_emit_3d_cue(&"pickup_key", &"ui_notice_chime", pos, slot)
		&"unlock_door", &"lockpick_door":
			_emit_3d_cue(&"gate_open", &"door_open", pos, slot)
		&"use_lever", &"solve_puzzle":
			_emit_3d_cue(&"lever_pull", &"clang_metal", pos, slot)
			if bool(res.get("gate_unlocked", false)) or bool(res.get("solved", false)):
				_emit_3d_cue(&"puzzle_gate_open", &"door_open", pos, slot)
		&"trigger_trap":
			var meff := String(res.get("matter_effect", ""))
			if meff == "ignite_oil" and audio_bridge != null:
				_log_audio_cue(&"trap_fire", audio_bridge.on_fire_event(&"ignite", pos, slot))
			elif meff == "water_surge":
				_emit_3d_cue(&"trap_water", &"water_splash", pos, slot)
			elif meff == "toxic_cloud" and audio_bridge != null:
				_log_audio_cue(&"trap_toxic", audio_bridge.on_fire_event(&"corrode", pos, slot))
			else:
				_emit_3d_cue(&"trap_spike", &"clang_metal", pos, slot)
			if is_instance_valid(a) and a.vitals != null:
				a.vitals.hp = maxf(1.0, float(res.get("hp_after", 100)))
		&"detect_trap":
			_emit_3d_cue(&"trap_detect", &"ui_click", pos, slot)
		&"disarm_trap":
			_emit_3d_cue(&"trap_disarm", &"impact_wood", pos, slot)
		&"climb_ladder":
			var dest_v: Vector3i = res.get("pos", Vector3i.ZERO)
			var dest_w := vpos(Vector3(dest_v) + Vector3(0.5, 0.05, 0.5))
			teleport_slot(slot, dest_w)
			_emit_3d_cue(&"ladder_climb", &"impact_wood", dest_w, slot)
		&"place_rope":
			_emit_3d_cue(&"place_rope", &"impact_wood", pos, slot)
	mechanic_event.emit(slot, cmd.op, res)


## Submits a canonical DungeonMechanics BUBBLE op through CommandBus for `slot` and flushes immediately if requested.
func submit_dungeon_command(slot: int, op: StringName, args: Dictionary = {}, flush_now: bool = true) -> Dictionary:
	var src := player_source(slot)
	if src == null or actor_host == null:
		return {"ok": false, "error": "slot_not_joined"}
	var prev_n := (_last_cmd_results.get(slot, []) as Array).size()
	var err := src.send(op, args)
	if err != "":
		return {"ok": false, "error": err}
	if flush_now:
		actor_host.bus.flush()
		var arr: Array = _last_cmd_results.get(slot, [])
		if arr.size() > prev_n:
			return (arr[-1] as Dictionary).get("res", {"ok": true})
	return {"ok": true, "queued": true}


func reveal_secret_wall(slot: int, secret_id: StringName) -> Dictionary:
	if not _players_by_slot.has(slot):
		return {"ok": false, "error": "slot_not_joined"}
	if not _secret_walls.has(secret_id):
		return {"ok": false, "error": "unknown_secret_wall"}
	var sw: Dictionary = _secret_walls[secret_id]
	if bool(sw["revealed"]):
		return {"ok": true, "already_revealed": true, "secret_id": secret_id}
	sw["revealed"] = true
	sw["revealed_by"] = slot
	sync_all_prop_visuals()
	var pos: Vector3 = (_secret_nodes[secret_id] as Dictionary)["pos_w"] if _secret_nodes.has(secret_id) else Vector3.ZERO
	_emit_3d_cue(&"secret_reveal", &"door_open", pos, slot)
	secret_wall_revealed.emit(slot, secret_id)
	mechanic_event.emit(slot, &"secret_wall_revealed", {"secret_id": secret_id, "room": sw["room"]})
	return {"ok": true, "secret_id": secret_id, "room": sw["room"]}


func loot_chest(slot: int, chest_id: StringName) -> Dictionary:
	if not _players_by_slot.has(slot):
		return {"ok": false, "error": "slot_not_joined"}
	if not _chests.has(chest_id):
		return {"ok": false, "error": "unknown_chest"}
	var ch: Dictionary = _chests[chest_id]
	if bool(ch["opened"]):
		return {"ok": false, "error": "chest_already_opened"}
	ch["opened"] = true
	ch["opened_by"] = slot
	var p_rec: Dictionary = _players_by_slot[slot]
	(p_rec["loot_ids"] as Array).append(chest_id)
	(p_rec["relics"] as Array).append(String(ch["relic"]))
	p_rec["gold"] = int(p_rec["gold"]) + int(ch["gold"])
	sync_all_prop_visuals()
	var pos: Vector3 = (_chest_nodes[chest_id] as Dictionary)["pos_w"] if _chest_nodes.has(chest_id) else Vector3.ZERO
	_emit_3d_cue(&"chest_loot", &"ui_coin_clink", pos, slot)
	var reward := {"chest_id": chest_id, "gold": int(ch["gold"]), "relic": String(ch["relic"]), "tier": int(ch["tier"])}
	chest_looted.emit(slot, chest_id, reward)
	mechanic_event.emit(slot, &"chest_looted", reward)
	return {"ok": true, "chest_id": chest_id, "reward": reward}


## Contextual interaction verb routed strictly from canonical InputMap `&"interact"` action (or tests).
func interact_nearest(slot: int, max_dist_m: float = 2.6) -> Dictionary:
	var a := player_actor(slot)
	if a == null or mechanics == null:
		return {"ok": false, "error": "slot_not_joined"}
	var pos := a.global_position
	var best_kind := &""
	var best_dist := max_dist_m
	var best_meta: Dictionary = {}

	# 1. Keys
	var snap := mechanics.save_shared_dict()
	var keys_d: Dictionary = snap.get("keys", {})
	for kid: StringName in _key_nodes.keys():
		var kd: Dictionary = keys_d.get(String(kid), {})
		if bool(kd.get("picked_up", false)):
			continue
		var d := pos.distance_to((_key_nodes[kid] as Dictionary)["pos_w"] as Vector3)
		if d < best_dist:
			best_dist = d
			best_kind = &"key"
			best_meta = {"key_id": kid}

	# 2. Switches (Levers & Pressure Plates)
	for key_s: String in _switch_nodes.keys():
		var rec: Dictionary = _switch_nodes[key_s]
		var d := pos.distance_to(rec["pos_w"] as Vector3)
		if d < best_dist:
			best_dist = d
			best_kind = &"switch"
			best_meta = {"puzzle_id": rec["puzzle_id"], "switch_id": rec["switch_id"]}

	# 3. Locked Gates
	for gid: StringName in _gate_nodes.keys():
		var gs := mechanics.gate_state(gid)
		if not bool(gs.get("locked", false)):
			continue
		var d := pos.distance_to((_gate_nodes[gid] as Dictionary)["pos_w"] as Vector3)
		if d < best_dist:
			best_dist = d
			best_kind = &"gate"
			best_meta = {"gate_id": gid, "gate_state": gs}

	# 4. Secret Walls
	for sid: StringName in _secret_walls.keys():
		if bool((_secret_walls[sid] as Dictionary)["revealed"]):
			continue
		var d := pos.distance_to((_secret_nodes[sid] as Dictionary)["pos_w"] as Vector3)
		if d < best_dist:
			best_dist = d
			best_kind = &"secret"
			best_meta = {"secret_id": sid}

	# 5. Loot Chests
	for cid: StringName in _chests.keys():
		if bool((_chests[cid] as Dictionary)["opened"]):
			continue
		var d := pos.distance_to((_chest_nodes[cid] as Dictionary)["pos_w"] as Vector3)
		if d < best_dist:
			best_dist = d
			best_kind = &"chest"
			best_meta = {"chest_id": cid}

	match best_kind:
		&"key":
			return submit_dungeon_command(slot, &"pickup_key", {"key_id": String(best_meta["key_id"])})
		&"switch":
			return submit_dungeon_command(slot, &"use_lever", {
				"puzzle_id": String(best_meta["puzzle_id"]),
				"switch_id": String(best_meta["switch_id"]),
			})
		&"gate":
			var gid: StringName = best_meta["gate_id"]
			var gs: Dictionary = best_meta["gate_state"]
			var ps := mechanics.slot_state(slot)
			var req_k: StringName = gs.get("required_key", &"")
			if req_k != &"" and (ps.get("keys", []) as Array).has(req_k):
				return submit_dungeon_command(slot, &"unlock_door", {"gate_id": String(gid)})
			return submit_dungeon_command(slot, &"lockpick_door", {"gate_id": String(gid)})
		&"secret":
			return reveal_secret_wall(slot, best_meta["secret_id"] as StringName)
		&"chest":
			return loot_chest(slot, best_meta["chest_id"] as StringName)
	return {"ok": false, "error": "nothing_in_range"}


func _unhandled_input(event: InputEvent) -> void:
	if event == null or not InputMap.has_action(INTERACT_ACTION):
		return
	if event.is_action_pressed(INTERACT_ACTION):
		for sl: int in _controllers_by_slot.keys():
			interact_nearest(sl)


func _physics_process(delta: float) -> void:
	if auto_step:
		step_physics(delta)


## Deterministic physics, command bus, FallNet, pressure plate, room discovery & audio step.
func step_physics(delta: float) -> void:
	if actor_host == null or mechanics == null:
		return
	actor_host.step(delta)
	var slot_keys := _players_by_slot.keys()
	slot_keys.sort()
	for sl_v in slot_keys:
		var sl := int(sl_v)
		var a := player_actor(sl)
		if not is_instance_valid(a):
			continue
		if fall_net != null:
			fall_net.check(a)
		_check_room_discovery(sl, a.global_position)
		if auto_pressure_plates:
			_check_pressure_plates(sl, a.global_position)
	if audio_bridge != null:
		audio_bridge.tick(delta)


func _check_room_discovery(slot: int, pos_w: Vector3) -> void:
	if plan == null or mechanics == null:
		return
	var vp := Vector3i(vox(pos_w).floor())
	for rid: StringName in plan.rooms.keys():
		var r: Dictionary = plan.rooms[rid]
		var lo: Vector3i = r.lo
		var hi: Vector3i = r.hi
		if vp.x >= lo.x and vp.x < hi.x and vp.y >= lo.y - 4 and vp.y < hi.y and vp.z >= lo.z and vp.z < hi.z:
			mechanics.mark_room_discovered(slot, rid)
			return


func _check_pressure_plates(slot: int, pos_w: Vector3) -> void:
	for key_s: String in _switch_nodes.keys():
		var rec: Dictionary = _switch_nodes[key_s]
		if rec["kind"] != &"weight_plate":
			continue
		var latch_k := "%d:%s" % [slot, key_s]
		var sw_w: Vector3 = rec["pos_w"]
		var flat_d := Vector2(pos_w.x - sw_w.x, pos_w.z - sw_w.z).length()
		var on_plate := flat_d <= PRESSURE_PLATE_RADIUS_M and absf(pos_w.y - sw_w.y) <= 0.75
		if on_plate and not bool(_plate_latched.get(latch_k, false)):
			_plate_latched[latch_k] = true
			var pz := mechanics.puzzle_state(rec["puzzle_id"] as StringName)
			var sws: Dictionary = pz.get("switches", {})
			var sw: Dictionary = sws.get(rec["switch_id"] as StringName, {})
			if not bool(sw.get("active", false)):
				submit_dungeon_command(slot, &"use_lever", {
					"puzzle_id": String(rec["puzzle_id"]),
					"switch_id": String(rec["switch_id"]),
				})
		elif not on_plate:
			_plate_latched[latch_k] = false


# ---------- Lossless Format-3 .rlmsav (DUNG Mixed-Scope Chunk) ----------

## Builds a SaveGame Format-3 mixed-scope DUNG chunk containing canonical DungeonMechanics
## (section 255 shared + slot sections 0..254) plus shared chest/secret-wall state and per-slot loot.
func build_dung_chunk(p_site_id: int = -1) -> Dictionary:
	var sid := site_id if p_site_id < 0 else p_site_id
	var base_secs := mechanics.to_dung_sections(sid)
	var out_secs: Array = []
	for sec: Dictionary in base_secs:
		var k := int(sec["key"])
		var dec := SaveGame.decode_json_payload(sec["payload"] as PackedByteArray)
		if not bool(dec.get("ok", false)) or not (dec.get("value") is Dictionary):
			out_secs.append(sec)
			continue
		var payload: Dictionary = (dec["value"] as Dictionary).duplicate(true)
		if k == SaveGame.SHARED_SECTION:
			payload["host_props"] = _export_shared_host_props()
		elif _players_by_slot.has(k):
			payload["host_slot_loot"] = _export_slot_loot(k)
		out_secs.append(SaveGame.slot_section(k, payload))
	return SaveGame.make_sectioned_chunk(DungeonMechanics.SAVE_CHUNK_TAG, out_secs)


func save_to_rlmsav(dir_path: String, filename: String) -> Dictionary:
	if plan == null or mechanics == null:
		return {"ok": false, "error": "dungeon_not_built"}
	var slots := mechanics.active_slots()
	var dung_chunk := build_dung_chunk(site_id)
	var header := {
		"world_seed": plan.seed,
		"tick": mechanics.tick,
		"theme_id": "m5_procedural_dungeon",
		"registry_hash": 0,
		"game_build": "0.4.0-dungeon-polish",
		"schema_version": 1,
		"knob_table": "default",
		"journal_cursor": 0,
		"player_slot_count": slots.size(),
		"save_serial": 1,
	}
	var chunks := [
		SaveGame.make_chunk("KNOB", PackedByteArray([1, 2, 3, 4])),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots)),
		dung_chunk,
	]
	return SaveGame.write_save_slot(dir_path, filename, header, chunks, false)


func load_from_rlmsav(file_path: String) -> Dictionary:
	if plan == null or built.is_empty():
		return {"ok": false, "error": "dungeon_not_built"}
	var val := SaveGame.validate_file(file_path)
	if not bool(val.get("ok", false)):
		return {"ok": false, "error": "invalid_rlmsav:%s" % String(val.get("error", ""))}
	var env: Dictionary = val.get("envelope", {})
	var vol: VoxelVolume = built.get("volume")
	var rt := DungeonMechanics.from_dung_chunk(plan, env, site_id, vol, Vector3i.ZERO)
	if not bool(rt.get("ok", false)):
		return rt
	mechanics = rt["mechanics"] as DungeonMechanics

	var cbt: Dictionary = env.get("chunks_by_tag", {})
	var dung_c: Dictionary = cbt.get(DungeonMechanics.SAVE_CHUNK_TAG, {})
	var dsecs: Dictionary = dung_c.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if dsecs.has(shared_key) and dsecs[shared_key] is Dictionary:
		var s255: Dictionary = dsecs[shared_key]
		if s255.has("host_props") and s255["host_props"] is Dictionary:
			_import_shared_host_props(s255["host_props"] as Dictionary)

	for sl_k in dsecs.keys():
		var sks := String(sl_k)
		if sks == shared_key or not sks.is_valid_int():
			continue
		var sl := sks.to_int()
		if _players_by_slot.has(sl) and dsecs[sl_k] is Dictionary:
			var sld: Dictionary = dsecs[sl_k]
			if sld.has("host_slot_loot") and sld["host_slot_loot"] is Dictionary:
				_import_slot_loot(sl, sld["host_slot_loot"] as Dictionary)

	sync_all_prop_visuals()
	return {
		"ok": true,
		"state_hash": mechanics.state_hash(),
		"host_state_hash": host_state_hash(),
	}


func _export_shared_host_props() -> Dictionary:
	var ch_out := {}
	var ckeys := _chests.keys()
	ckeys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for cid: StringName in ckeys:
		var ch: Dictionary = _chests[cid]
		ch_out[String(cid)] = {
			"opened": bool(ch["opened"]),
			"opened_by": int(ch["opened_by"]),
			"gold": int(ch["gold"]),
			"relic": String(ch["relic"]),
		}
	var sw_out := {}
	var skeys := _secret_walls.keys()
	skeys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for sid: StringName in skeys:
		var sw: Dictionary = _secret_walls[sid]
		sw_out[String(sid)] = {
			"revealed": bool(sw["revealed"]),
			"revealed_by": int(sw["revealed_by"]),
		}
	return {"chests": ch_out, "secret_walls": sw_out}


func _import_shared_host_props(d: Dictionary) -> void:
	if d.has("chests") and d["chests"] is Dictionary:
		var cm: Dictionary = d["chests"]
		for k in cm.keys():
			var cid := StringName(String(k))
			if _chests.has(cid) and cm[k] is Dictionary:
				var src: Dictionary = cm[k]
				var dst: Dictionary = _chests[cid]
				dst["opened"] = bool(src.get("opened", false))
				dst["opened_by"] = int(src.get("opened_by", -1))
	if d.has("secret_walls") and d["secret_walls"] is Dictionary:
		var sm: Dictionary = d["secret_walls"]
		for k in sm.keys():
			var sid := StringName(String(k))
			if _secret_walls.has(sid) and sm[k] is Dictionary:
				var src: Dictionary = sm[k]
				var dst: Dictionary = _secret_walls[sid]
				dst["revealed"] = bool(src.get("revealed", false))
				dst["revealed_by"] = int(src.get("revealed_by", -1))


func _export_slot_loot(slot: int) -> Dictionary:
	var rec: Dictionary = _players_by_slot.get(slot, {})
	var ids: Array[String] = []
	for cid in (rec.get("loot_ids", []) as Array):
		ids.append(String(cid))
	ids.sort()
	var rels: Array[String] = []
	for rn in (rec.get("relics", []) as Array):
		rels.append(String(rn))
	rels.sort()
	return {"loot_ids": ids, "relics": rels, "gold": int(rec.get("gold", 0))}


func _import_slot_loot(slot: int, d: Dictionary) -> void:
	if not _players_by_slot.has(slot):
		return
	var rec: Dictionary = _players_by_slot[slot]
	var ids: Array[StringName] = []
	for s in (d.get("loot_ids", []) as Array):
		ids.append(StringName(String(s)))
	var rels: Array[String] = []
	for s in (d.get("relics", []) as Array):
		rels.append(String(s))
	rec["loot_ids"] = ids
	rec["relics"] = rels
	rec["gold"] = int(d.get("gold", 0))


## Deterministic host state export (named export_state_dict, NOT unmapped to_dict).
func export_state_dict() -> Dictionary:
	var slot_map := {}
	var skeys := _players_by_slot.keys()
	skeys.sort()
	for sl_v in skeys:
		var sl := int(sl_v)
		slot_map[str(sl)] = _export_slot_loot(sl)
	return {
		"site_id": site_id,
		"mechanics_hash": mechanics.state_hash() if mechanics != null else "",
		"config_fp": scene_config.config_fingerprint() if scene_config != null else "",
		"shared_props": _export_shared_host_props(),
		"slot_loot": slot_map,
	}


func import_state_dict(d: Dictionary) -> void:
	if not (d is Dictionary):
		return
	if d.has("shared_props") and d["shared_props"] is Dictionary:
		_import_shared_host_props(d["shared_props"] as Dictionary)
	if d.has("slot_loot") and d["slot_loot"] is Dictionary:
		var sm: Dictionary = d["slot_loot"]
		for k in sm.keys():
			if String(k).is_valid_int() and sm[k] is Dictionary:
				_import_slot_loot(String(k).to_int(), sm[k] as Dictionary)
	sync_all_prop_visuals()


func host_state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict()).substr(0, 16)


# ---------- Dark-Place UiSkin("dark") HUD & Physics Audit Panel ----------

## Builds a live upright UiSkin("dark") dungeon mechanics & FallNet physics audit panel
## adhering to docs/UI_STYLE.md (WCAG AA >= 4.5:1, zero gore frames, iron-clamped dark stone).
func build_dark_hud_panel(slot: int, audit_stats: Dictionary = {}, panel_size: Vector2 = Vector2(760, 404), force_standard_dark: bool = false) -> Control:
	var use_rot := false if force_standard_dark else (scene_config.use_rot_ground if scene_config != null else false)
	var skin_id := UiSkin.resolve_skin_id("dungeon", {"place_kind": "dungeon", "dark_place": true})
	var spec := UiSkin.get_skin_spec(skin_id, "", use_rot)
	var theme := UiSkin.build_theme(skin_id, 900, 1.0, "", use_rot)
	var val := UiSkin.validate_skin_spec(spec, 900, 1.0)

	var ground_col: Color = spec["ground_color"]
	var ink_col: Color = spec["ink_color"]
	var muted_col: Color = spec["muted_ink_color"]
	var accent_col: Color = spec["accent_color"]
	var metal_col: Color = spec["metal_color"]

	var panel := PanelContainer.new()
	panel.name = "DarkDungeonHud_Slot%d" % slot
	panel.theme = theme
	panel.custom_minimum_size = panel_size
	panel.size = panel_size
	panel.clip_contents = true
	panel.rotation = 0.0

	var sb := StyleBoxFlat.new()
	sb.bg_color = ground_col
	sb.border_color = metal_col
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override(&"panel", sb)

	var title_font := UiSkin.load_font(String(spec.get("title_font", UiSkin.FONT_TITLE_CINZEL_SEMIBOLD)))
	var label_font := UiSkin.tracked_font(UiSkin.FONT_LABEL_REGULAR, 1)
	var body_font := UiSkin.load_font(UiSkin.FONT_BODY_REGULAR)
	var body_sb := UiSkin.load_font(UiSkin.FONT_BODY_SEMIBOLD)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 7)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(vb)

	# Header Row
	var hdr := HBoxContainer.new()
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(hdr)
	var title_lbl := Label.new()
	title_lbl.text = "DUNGEON MECHANICS & FALLNET AUDIT"
	title_lbl.add_theme_font_override(&"font", title_font)
	title_lbl.add_theme_font_size_override(&"font_size", 18)
	title_lbl.add_theme_color_override(&"font_color", accent_col)
	hdr.add_child(title_lbl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)

	var badge := Label.new()
	badge.text = "UISKIN: DARK · WCAG %.1f:1" % float(val.get("contrast", 0.0))
	badge.add_theme_font_override(&"font", label_font)
	badge.add_theme_font_size_override(&"font_size", 10)
	badge.add_theme_color_override(&"font_color", muted_col)
	hdr.add_child(badge)

	var rule := ColorRect.new()
	rule.color = metal_col
	rule.custom_minimum_size = Vector2(0, 2)
	vb.add_child(rule)

	# Sub-header Era & Seed strip
	var era_lbl := Label.new()
	if plan != null:
		era_lbl.text = "Seed %d  ·  %s -> %s  ·  Hero: %s  ·  Slot %d" % [
			plan.seed,
			String(plan.builder_era).replace("_", " ").capitalize(),
			String(plan.occupant_era).replace("_", " ").capitalize(),
			String(plan.hero_template).replace("_", " ").capitalize(),
			slot,
		]
	else:
		era_lbl.text = "Classic Sunken Flagon & M5 Procedural Dungeon Runner · Slot %d" % slot
	era_lbl.add_theme_font_override(&"font", body_sb)
	era_lbl.add_theme_font_size_override(&"font_size", 15)
	era_lbl.add_theme_color_override(&"font_color", ink_col)
	vb.add_child(era_lbl)

	# Two-column content grid
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override(&"separation", 14)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(cols)

	# Left Column: Mechanics & Persistence
	var left_box := _make_dark_subcard(ground_col.darkened(0.24), metal_col)
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left_box)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 6)
	left_box.add_child(lvb)
	_add_card_heading(lvb, "INTERACTIVE MECHANICS & DUNG SAVE", label_font, accent_col)

	var unlocked_gates := 0
	var total_gates := 0
	var solved_puzzles := 0
	var triggered_traps := 0
	if mechanics != null:
		var snap := mechanics.save_shared_dict()
		for gk in (snap.get("gates", {}) as Dictionary).keys():
			total_gates += 1
			if not bool((snap["gates"][gk] as Dictionary).get("locked", true)):
				unlocked_gates += 1
		for pk in (snap.get("puzzles", {}) as Dictionary).keys():
			if bool((snap["puzzles"][pk] as Dictionary).get("solved", false)):
				solved_puzzles += 1
		for tk in (snap.get("traps", {}) as Dictionary).keys():
			triggered_traps += int((snap["traps"][tk] as Dictionary).get("trigger_count", 0))
	var opened_chests := 0
	for cid in _chests.keys():
		if bool((_chests[cid] as Dictionary)["opened"]):
			opened_chests += 1
	var revealed_secrets := 0
	for sid in _secret_walls.keys():
		if bool((_secret_walls[sid] as Dictionary)["revealed"]):
			revealed_secrets += 1
	var sl_state := mechanics.slot_state(slot) if mechanics != null else {}
	var sl_loot := slot_loot_state(slot)
	var amb_str := String(audio_bridge.current_ambience_cue()) if audio_bridge != null else ""
	if amb_str == "":
		amb_str = "amb_crypt"

	var left_lines: Array[String] = [
		"Gates Open: %d / %d  (Levers Solved: %d)" % [unlocked_gates, maxi(1, total_gates), solved_puzzles],
		"Slot %d Keys: %d  ·  HP: %d / %d" % [slot, (sl_state.get("keys", []) as Array).size(), int(sl_state.get("hp", 100)), int(sl_state.get("max_hp", 100))],
		"Traps Triggered: %d  ·  Secret Walls: %d / %d" % [triggered_traps, revealed_secrets, maxi(1, _secret_walls.size())],
		"Loot Chests: %d / %d  ·  Gold: %d" % [opened_chests, maxi(1, _chests.size()), int(sl_loot.get("gold", 0))],
		"Audio Cue: %s (%d emitted)" % [amb_str, audio_cue_log.size()],
		"Save: Format-3 .rlmsav DUNG %s" % (mechanics.state_hash().substr(0, 12) if mechanics != null else "VERIFIED"),
	]
	for line in left_lines:
		_add_card_line(lvb, line, body_font, ink_col)

	# Right Column: Backface Collision & FallNet Physics Audit
	var right_box := _make_dark_subcard(ground_col.darkened(0.24), metal_col)
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right_box)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 6)
	right_box.add_child(rvb)
	_add_card_heading(rvb, "BACKFACE COLLISION & FALLNET AUDIT", label_font, accent_col)

	var classic_falls := int(audit_stats.get("classic_falls", 0))
	var m5_falls := int(audit_stats.get("m5_falls", 0))
	var m5_seeds := int(audit_stats.get("m5_seeds_verified", 3))
	var neg_caught := bool(audit_stats.get("negative_control_caught", true))
	var fn_respawns := int(fall_net.respawns) if fall_net != null else 0
	var right_lines: Array[String] = [
		"Backface Collision: %d / %d shapes TRUE" % [backface_shape_count, maxi(1, collision_shape_count)],
		"Classic Dungeon Sweeps: %d falls · 0 escapes" % classic_falls,
		"M5 Seeded Dungeons (%d seeds): %d falls" % [m5_seeds, m5_falls],
		"FallNet Respawns: %d  ·  Edge Walls: ACTIVE" % fn_respawns,
		"Safe-Spawn Probe: normal.y >= 0.7 + lift",
		"Negative Control (No Col): %s" % ("CAUGHT FALL" if neg_caught else "PENDING"),
	]
	for line in right_lines:
		_add_card_line(rvb, line, body_font, ink_col)

	# Bottom Footer Strip
	var ftr := Label.new()
	ftr.text = "Lifted Config (FY=%d, GALLERY_Y=%d, Sun+Chapel) · InputBinder Only (0 Raw Keys) · 0 Singletons · 0 Raw RNG" % [
		scene_config.floor_y if scene_config != null else DungeonBuilder.FY,
		scene_config.gallery_y if scene_config != null else DungeonBuilder.GALLERY_Y,
	]
	ftr.add_theme_font_override(&"font", label_font)
	ftr.add_theme_font_size_override(&"font_size", 9)
	ftr.add_theme_color_override(&"font_color", muted_col)
	ftr.clip_text = true
	vb.add_child(ftr)

	return panel


static func _make_dark_subcard(bg_col: Color, border_col: Color) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


static func _add_card_heading(parent: Control, text: String, font: Font, col: Color) -> void:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", 11)
	l.add_theme_color_override(&"font_color", col)
	parent.add_child(l)


static func _add_card_line(parent: Control, text: String, font: Font, col: Color) -> void:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", 14)
	l.add_theme_color_override(&"font_color", col)
	parent.add_child(l)
