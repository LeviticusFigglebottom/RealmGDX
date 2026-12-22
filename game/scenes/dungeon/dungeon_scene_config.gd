class_name DungeonSceneConfig
extends RefCounted
## Deterministic configuration struct lifting all hardcoded dungeon scene geometry,
## floor-Y (FY), gallery-Y (GALLERY_Y), sun/chapel light angles & intensities,
## physics/collision controls, and dark-place biome/era atmosphere knobs
## (docs/BACKLOG.md line 9, lines 12 & 16).
##
## Works identically for both:
##   1. The classic Sunken Flagon dungeon scene (`game/scenes/dungeon/dungeon.gd`)
##   2. Procedural M5 Mission-Graph dungeons (`ProceduralDungeonHost` + `MissionDungeonBuilder`)
##
## Strictly MULTIPLAYER_READY & deterministic:
##   - ZERO player singletons, ZERO raw RNG, ZERO var_to_bytes, ZERO unmapped to_dict/from_dict.

const SCHEMA_VERSION := 1
const DEFAULT_VOXEL_SCALE := 1.0 / 16.0
const DEFAULT_CHUNK_SIZE := 64

# ---- Geometry & Layout Scalars (lifted from DungeonBuilder / dungeon.gd) ----
var config_id: StringName = &"reference_dungeon"
var voxel_scale: float = DEFAULT_VOXEL_SCALE
var chunk_size: int = DEFAULT_CHUNK_SIZE
var volume_size: Vector3i = Vector3i(DungeonBuilder.NX, DungeonBuilder.NY, DungeonBuilder.NZ)
var voxel_offset: Vector3 = Vector3(-DungeonBuilder.NX / 2.0, 0.0, -DungeonBuilder.NZ / 2.0)
var floor_y: int = DungeonBuilder.FY
var upper_floor_y: int = DungeonBuilder.FY + 16
var gallery_y: int = DungeonBuilder.GALLERY_Y
var gallery_depth: int = DungeonBuilder.GALLERY_D
var bay_size: int = DungeonBuilder.BAY
var hall_lo: Vector3i = DungeonBuilder.HALL.lo
var hall_hi: Vector3i = DungeonBuilder.HALL.hi
var shaft_target: Vector2i = DungeonBuilder.SHAFT
var chapel_altar_voxel: Vector2i = Vector2i(375, 53)
var chapel_nave_top_y: int = DungeonBuilder.FY + 140
var include_set_pieces: bool = true

# ---- Physics, Collision & FallNet Safety Knobs (docs/BACKLOG.md lines 12 & 16) ----
var collision_enabled: bool = true
var backface_collision: bool = true
var kill_plane_margin_m: float = 4.0
var eye_height_vox: float = 24.0
var eye_crouch_vox: float = 12.0
var walker_radius_vox: float = 5.0
var walker_height_vox: float = 26.0
var walker_crouch_height_vox: float = 14.0
var jump_speed: float = 3.6
var walk_speed: float = 3.0
var sprint_speed: float = 5.5
var crouch_speed: float = 1.6
var camera_fov: float = 70.0
var camera_near: float = 0.03

# ---- Swinging Door Physics Knobs (lifted from dungeon_door.gd / dungeon.gd) ----
var door_open_angle_deg: float = 92.0
var door_reach_m: float = 2.6
var door_spring_stiffness: float = 38.0
var door_spring_damping: float = 9.0

# ---- Daylight Shaft & Chapel Light Lean Angles & Intensities ----
var sun_light_dir: Vector3 = DungeonBuilder.LIGHT_DIR
var sun_color: Color = Color("#ffe6c4")
var sun_energy: float = 8.0
var sun_volumetric_fog_energy: float = 5.0
var sun_spot_range: float = 18.0
var sun_spot_angle: float = 9.0
var sun_spot_angle_attenuation: float = 0.6
var sun_spot_attenuation: float = 0.0
var sun_distance: float = 16.0
var sun_shadow_enabled: bool = true
var sun_shadow_bias: float = 0.02
var sun_shadow_normal_bias: float = 0.8
var sky_patch_color: Color = Color(0.78, 0.88, 1.0) * 4.0
var sky_patch_size: Vector2 = Vector2(6.0, 6.0)

var chapel_light_enabled: bool = true
var chapel_light_dir: Vector3 = DungeonBuilder.LIGHT_DIR
var chapel_light_color: Color = Color("#e8dcff")
var chapel_light_energy: float = 5.2
var chapel_light_fog_energy: float = 3.6
var chapel_light_spot_range: float = 16.0
var chapel_light_spot_angle: float = 7.5
var chapel_light_distance: float = 14.0

# ---- Dark-Place Biome / Era Atmosphere & Palette Knobs ----
var biome_id: StringName = &"subterranean"
var builder_era: StringName = &"reference"
var occupant_era: StringName = &"reference"
var ui_skin_id: String = "dark"
var use_rot_ground: bool = false
var background_color: Color = Color("#040509")
var ambient_light_color: Color = Color("#2c3a56")
var ambient_light_energy: float = 0.4
var ssao_enabled: bool = true
var ssao_radius: float = 0.6
var ssao_intensity: float = 1.6
var ssil_enabled: bool = true
var ssil_radius: float = 3.0
var ssil_intensity: float = 0.8
var volumetric_fog_enabled: bool = true
var volumetric_fog_density: float = 0.008
var volumetric_fog_albedo: Color = Color(0.62, 0.66, 0.72)
var volumetric_fog_anisotropy: float = 0.55
var volumetric_fog_length: float = 48.0
var volumetric_fog_ambient_inject: float = 0.12
var glow_enabled: bool = true
var glow_mix: float = 0.06
var glow_hdr_threshold: float = 0.0
var glow_levels: Array[float] = [0.0, 0.55, 0.8, 1.0, 1.0, 0.9, 0.75]
var voxel_conditions: float = 0.0
var voxel_sky_floor: float = 0.5
var voxel_glow_energy: float = 2.4
var sky_zenith_shader: Vector3 = Vector3(0.006, 0.007, 0.009)
var sky_horizon_shader: Vector3 = Vector3(0.012, 0.012, 0.014)

# ---- LightPool & Atmosphere Particles ----
var light_pool_shadow_slots: int = 4
var light_pool_size: int = 72
var light_pool_night: float = 1.0
var torch_energy_scale: float = 1.0
var brazier_energy_scale: float = 1.3
var hearth_energy_scale: float = 1.15
var lamp_energy_scale: float = 0.9
var cold_energy_scale: float = 1.0
var candle_energy_scale: float = 0.22
var dust_enabled: bool = true
var dust_amount: int = 500
var dust_color: Color = Color(0.9, 0.85, 0.75, 0.8)


## Era-specific subterranean atmosphere overrides (applied cleanly over dark-place base).
const ERA_ATMOSPHERE_PRESETS: Dictionary = {
	&"imperial_vault": {
		"background": "#05060b",
		"ambient": "#2f3d5a",
		"ambient_energy": 0.42,
		"fog_density": 0.007,
		"fog_albedo": Color(0.64, 0.67, 0.74),
		"sun_color": "#ffe8c8",
		"chapel_color": "#ece0ff",
		"glow_energy": 2.4,
	},
	&"clan_crypt": {
		"background": "#04070a",
		"ambient": "#243b4a",
		"ambient_energy": 0.36,
		"fog_density": 0.011,
		"fog_albedo": Color(0.54, 0.68, 0.72),
		"sun_color": "#d8ecff",
		"chapel_color": "#c8f0dc",
		"glow_energy": 2.6,
	},
	&"forgefolk_mine": {
		"background": "#090605",
		"ambient": "#423228",
		"ambient_energy": 0.40,
		"fog_density": 0.009,
		"fog_albedo": Color(0.72, 0.62, 0.52),
		"sun_color": "#ffd9a8",
		"chapel_color": "#ffc98c",
		"glow_energy": 2.5,
	},
	&"hearthfolk_cellar": {
		"background": "#070606",
		"ambient": "#3b3530",
		"ambient_energy": 0.44,
		"fog_density": 0.006,
		"fog_albedo": Color(0.68, 0.64, 0.58),
		"sun_color": "#ffe6be",
		"chapel_color": "#f4e6cc",
		"glow_energy": 2.2,
	},
}

const OCCUPANT_ATMOSPHERE_TINTS: Dictionary = {
	&"goblin_warren": {
		"ambient_shift": Color("#483324"),
		"fog_add": 0.002,
		"rot_ground": false,
		"biome_cue": &"dungeon",
	},
	&"spider_nest": {
		"ambient_shift": Color("#203a34"),
		"fog_add": 0.004,
		"rot_ground": true,
		"biome_cue": &"crypt",
	},
	&"cult_sanctum": {
		"ambient_shift": Color("#342040"),
		"fog_add": 0.003,
		"rot_ground": true,
		"biome_cue": &"crypt",
	},
	&"bandit_hold": {
		"ambient_shift": Color("#3e3226"),
		"fog_add": 0.001,
		"rot_ground": false,
		"biome_cue": &"dungeon",
	},
	&"flooded_ruin": {
		"ambient_shift": Color("#1c3844"),
		"fog_add": 0.005,
		"rot_ground": false,
		"biome_cue": &"crypt",
	},
}


static func reference_default() -> DungeonSceneConfig:
	return DungeonSceneConfig.new()


static func from_dungeon_plan(plan: DungeonPlan) -> DungeonSceneConfig:
	var cfg := DungeonSceneConfig.new()
	if plan == null:
		return cfg
	cfg.config_id = plan.origin_story if plan.origin_story != &"" else &"dungeon_plan"
	cfg.volume_size = plan.size
	cfg.voxel_offset = Vector3(-float(plan.size.x) / 2.0, 0.0, -float(plan.size.z) / 2.0)
	cfg.floor_y = plan.floor_y
	cfg.gallery_y = plan.gallery_y
	cfg.gallery_depth = plan.gallery_d
	cfg.bay_size = plan.bay
	cfg.shaft_target = plan.shaft
	cfg.sun_light_dir = plan.light_dir
	cfg.chapel_light_dir = plan.light_dir
	if plan.rooms is Dictionary and plan.rooms.has(&"HALL"):
		var h: Dictionary = plan.rooms[&"HALL"]
		cfg.hall_lo = h.lo
		cfg.hall_hi = h.hi
	return cfg


static func from_mission_plan(plan: MissionGraph.Plan) -> DungeonSceneConfig:
	var cfg := DungeonSceneConfig.new()
	if plan == null:
		return cfg
	cfg.config_id = StringName("m5_%s_%s_%d" % [plan.builder_era, plan.occupant_era, plan.seed])
	cfg.volume_size = plan.size
	cfg.voxel_offset = Vector3.ZERO
	cfg.floor_y = plan.floor_y
	cfg.upper_floor_y = plan.upper_floor_y
	cfg.gallery_y = plan.gallery_y
	cfg.gallery_depth = plan.gallery_d
	cfg.bay_size = plan.bay
	cfg.shaft_target = plan.shaft
	cfg.sun_light_dir = plan.light_dir
	cfg.chapel_light_dir = plan.light_dir
	cfg.include_set_pieces = false
	cfg.builder_era = plan.builder_era
	cfg.occupant_era = plan.occupant_era
	cfg.biome_id = plan.biome
	cfg.ui_skin_id = UiSkin.resolve_skin_id("dungeon", {"place_kind": "dungeon", "dark_place": true})
	if plan.rooms is Dictionary and plan.rooms.has(plan.hero_room_id):
		var hr: Dictionary = plan.rooms[plan.hero_room_id]
		cfg.hall_lo = hr.lo
		cfg.hall_hi = hr.hi
	cfg.apply_era_palette(plan.builder_era, plan.occupant_era)
	return cfg


func apply_era_palette(p_builder_era: StringName, p_occupant_era: StringName) -> void:
	builder_era = p_builder_era
	occupant_era = p_occupant_era
	var bp: Dictionary = ERA_ATMOSPHERE_PRESETS.get(p_builder_era, {})
	if not bp.is_empty():
		background_color = Color.html(String(bp["background"]))
		ambient_light_color = Color.html(String(bp["ambient"]))
		ambient_light_energy = float(bp["ambient_energy"])
		volumetric_fog_density = float(bp["fog_density"])
		volumetric_fog_albedo = bp["fog_albedo"] as Color
		sun_color = Color.html(String(bp["sun_color"]))
		chapel_light_color = Color.html(String(bp["chapel_color"]))
		voxel_glow_energy = float(bp["glow_energy"])
	var op: Dictionary = OCCUPANT_ATMOSPHERE_TINTS.get(p_occupant_era, {})
	if not op.is_empty():
		var tint: Color = op["ambient_shift"] as Color
		ambient_light_color = ambient_light_color.lerp(tint, 0.45)
		volumetric_fog_density = clampf(volumetric_fog_density + float(op["fog_add"]), 0.002, 0.03)
		use_rot_ground = bool(op["rot_ground"])


## Normalized sun direction (always points downward with y <= -0.15 so daylight shaft never goes horizontal).
func resolved_sun_dir() -> Vector3:
	var d := sun_light_dir
	if d.length_squared() < 0.0001:
		d = DungeonBuilder.LIGHT_DIR
	if d.y > -0.15:
		d.y = -0.15
	return d.normalized()


## Normalized chapel light direction (lifted from dungeon_chapel.gd:211).
func resolved_chapel_light_dir() -> Vector3:
	var d := chapel_light_dir
	if d.length_squared() < 0.0001:
		d = resolved_sun_dir()
	if d.y > -0.15:
		d.y = -0.15
	return d.normalized()


## Horizontal lean vector per vertical voxel along the chapel daylight crack.
func chapel_light_lean() -> Vector2:
	var d := resolved_chapel_light_dir()
	return Vector2(-d.x, -d.z) / maxf(0.15, -d.y)


## Horizontal lean vector per vertical voxel along the hall daylight shaft.
func sun_light_lean() -> Vector2:
	var d := resolved_sun_dir()
	return Vector2(-d.x, -d.z) / maxf(0.15, -d.y)


func vpos(v: Vector3) -> Vector3:
	return (v + voxel_offset) * voxel_scale


func vox(w: Vector3) -> Vector3:
	return (w / voxel_scale) - voxel_offset


func hall_bounds() -> Dictionary:
	return {lo = hall_lo, hi = hall_hi}


func eye_height_m() -> float:
	return eye_height_vox * voxel_scale


func eye_crouch_m() -> float:
	return eye_crouch_vox * voxel_scale


func door_open_angle_rad() -> float:
	return deg_to_rad(door_open_angle_deg)


## Applies all atmosphere, fog, ambient, SSAO, SSIL, and glow knobs cleanly to a Godot Environment.
func apply_to_environment(env: Environment) -> void:
	if env == null:
		return
	env.background_mode = Environment.BG_COLOR
	env.background_color = background_color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient_light_color
	env.ambient_light_energy = ambient_light_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ssao_enabled = ssao_enabled
	env.ssao_radius = ssao_radius
	env.ssao_intensity = ssao_intensity
	env.ssil_enabled = ssil_enabled
	env.ssil_radius = ssil_radius
	env.ssil_intensity = ssil_intensity
	env.volumetric_fog_enabled = volumetric_fog_enabled
	env.volumetric_fog_density = volumetric_fog_density
	env.volumetric_fog_albedo = volumetric_fog_albedo
	env.volumetric_fog_anisotropy = volumetric_fog_anisotropy
	env.volumetric_fog_length = volumetric_fog_length
	env.volumetric_fog_ambient_inject = volumetric_fog_ambient_inject
	env.volumetric_fog_sky_affect = 0.0
	env.glow_enabled = glow_enabled
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_MIX
	env.glow_mix = glow_mix
	env.glow_hdr_threshold = glow_hdr_threshold
	for i in mini(7, glow_levels.size()):
		env.set_glow_level(i, float(glow_levels[i]))


## Builds a DungeonPlan parameterized by this config's floor_y, gallery_y, gallery_depth,
## bay_size, shaft_target, and sun_light_dir. When all scalars match reference defaults,
## returns the exact Sunken Flagon plan byte-for-byte.
func build_dungeon_plan() -> DungeonPlan:
	var p := DungeonPlan.from_reference()
	var dy := floor_y - DungeonBuilder.FY
	var use_sets := include_set_pieces and dy == 0
	p.size = volume_size
	p.floor_y = floor_y
	p.bay = bay_size
	p.gallery_y = gallery_y
	p.gallery_d = gallery_depth
	p.shaft = shaft_target
	p.light_dir = resolved_sun_dir()

	if dy != 0 or not use_sets:
		for rk: StringName in p.rooms.keys():
			var box: Dictionary = p.rooms[rk]
			var lo: Vector3i = box.lo
			var hi: Vector3i = box.hi
			box.lo = Vector3i(lo.x, clampi(lo.y + dy, 4, volume_size.y - 24), lo.z)
			box.hi = Vector3i(hi.x, clampi(hi.y + dy, (box.lo as Vector3i).y + 12, volume_size.y - 6), hi.z)
		hall_lo = p.rooms[&"HALL"].lo
		hall_hi = p.rooms[&"HALL"].hi
		var filtered_ops: Array = []
		for raw_o: Dictionary in p.ops:
			var o: Dictionary = raw_o.duplicate(true)
			if not use_sets and (str(o.op) == "set_piece" or str(o.op) == "prison_grates" or str(o.op) == "life"):
				continue
			if dy != 0:
				_shift_op_y(o, dy)
			filtered_ops.append(o)
		p.ops = filtered_ops
	return p


static func _shift_op_y(o: Dictionary, dy: int) -> void:
	if str(o.op) == "hall_dressing":
		var new_t: Array = []
		for t: Array in o.get("torches", []):
			var tp: Vector3i = t[0]
			new_t.append([Vector3i(tp.x, tp.y + dy, tp.z), t[1]])
		o["torches"] = new_t
		var new_r: Array = []
		for r: Array in o.get("rubble", []):
			var rc: Vector3 = r[0]
			new_r.append([Vector3(rc.x, rc.y + dy, rc.z), r[1], r[2], r[3]])
		o["rubble"] = new_r
		var new_f: Array = []
		for f: Array in o.get("fungus", []):
			new_f.append([f[0], f[1], int(f[2]) + dy, f[3]])
		o["fungus"] = new_f
	elif str(o.op) == "feature":
		var fname: StringName = o.get("name", &"")
		if fname == &"cave_in":
			var new_h: Array = []
			for h: Array in o.get("heap", []):
				var hc: Vector3 = h[0]
				var copy := h.duplicate()
				copy[0] = Vector3(hc.x, hc.y + dy, hc.z)
				new_h.append(copy)
			o["heap"] = new_h
			if o.has("burrow") and o["burrow"] is Dictionary:
				var bp: Array = []
				for pt: Vector3 in o["burrow"]["path"]:
					bp.append(Vector3(pt.x, pt.y + dy, pt.z))
				o["burrow"]["path"] = bp
			if o.has("finish"):
				var f0: Vector3i = o["finish"][0]
				var f1: Vector3i = o["finish"][1]
				o["finish"] = [Vector3i(f0.x, f0.y + dy, f0.z), Vector3i(f1.x, f1.y + dy, f1.z)]
			if o.has("candle"):
				var cp: Vector3i = o["candle"][0]
				o["candle"] = [Vector3i(cp.x, cp.y + dy, cp.z), o["candle"][1]]
		elif fname == &"crawl":
			if o.has("burrow") and o["burrow"] is Dictionary:
				var bp: Array = []
				for pt: Vector3 in o["burrow"]["path"]:
					bp.append(Vector3(pt.x, pt.y + dy, pt.z))
				o["burrow"]["path"] = bp
			var nb: Array = []
			for bl: Array in o.get("blobs", []):
				var bc: Vector3 = bl[0]
				var copy := bl.duplicate()
				copy[0] = Vector3(bc.x, bc.y + dy, bc.z)
				nb.append(copy)
			o["blobs"] = nb
			if o.has("finish"):
				var f0: Vector3i = o["finish"][0]
				var f1: Vector3i = o["finish"][1]
				o["finish"] = [Vector3i(f0.x, f0.y + dy, f0.z), Vector3i(f1.x, f1.y + dy, f1.z)]
			if o.has("candle"):
				var cp: Vector3i = o["candle"][0]
				o["candle"] = [Vector3i(cp.x, cp.y + dy, cp.z), o["candle"][1]]
			var nf: Array = []
			for f: Array in o.get("fungus", []):
				nf.append([f[0], f[1], int(f[2]) + dy, f[3]])
			o["fungus"] = nf
		elif fname == &"high_route":
			var nh: Array = []
			for hp: Array in o.get("hops", []):
				var copy := hp.duplicate()
				var p1: Vector3i = copy[1]
				copy[1] = Vector3i(p1.x, p1.y + dy, p1.z)
				if copy[2] is Vector3i:
					var p2: Vector3i = copy[2]
					copy[2] = Vector3i(p2.x, p2.y + dy, p2.z)
				nh.append(copy)
			o["hops"] = nh
			var nt: Array = []
			for t: Array in o.get("torches", []):
				var tp: Vector3i = t[0]
				nt.append([Vector3i(tp.x, tp.y + dy, tp.z), t[1]])
			o["torches"] = nt
			var nm: Array = []
			for m: Array in o.get("mouth", []):
				var mc: Vector3 = m[0]
				var copy := m.duplicate()
				copy[0] = Vector3(mc.x, mc.y + dy, mc.z)
				nm.append(copy)
			o["mouth"] = nm


## Deterministic configuration state export (intentionally named export_config_dict, NOT unmapped to_dict).
func export_config_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"config_id": String(config_id),
		"voxel_scale": snappedf(voxel_scale, 0.00001),
		"chunk_size": chunk_size,
		"volume_size": [volume_size.x, volume_size.y, volume_size.z],
		"voxel_offset": [snappedf(voxel_offset.x, 0.001), snappedf(voxel_offset.y, 0.001), snappedf(voxel_offset.z, 0.001)],
		"floor_y": floor_y,
		"upper_floor_y": upper_floor_y,
		"gallery_y": gallery_y,
		"gallery_depth": gallery_depth,
		"bay_size": bay_size,
		"hall_lo": [hall_lo.x, hall_lo.y, hall_lo.z],
		"hall_hi": [hall_hi.x, hall_hi.y, hall_hi.z],
		"shaft_target": [shaft_target.x, shaft_target.y],
		"chapel_altar_voxel": [chapel_altar_voxel.x, chapel_altar_voxel.y],
		"include_set_pieces": include_set_pieces,
		"collision_enabled": collision_enabled,
		"backface_collision": backface_collision,
		"kill_plane_margin_m": snappedf(kill_plane_margin_m, 0.01),
		"sun_light_dir": [snappedf(sun_light_dir.x, 0.0001), snappedf(sun_light_dir.y, 0.0001), snappedf(sun_light_dir.z, 0.0001)],
		"sun_color": "#" + sun_color.to_html(false),
		"sun_energy": snappedf(sun_energy, 0.01),
		"sun_spot_angle": snappedf(sun_spot_angle, 0.01),
		"chapel_light_enabled": chapel_light_enabled,
		"chapel_light_dir": [snappedf(chapel_light_dir.x, 0.0001), snappedf(chapel_light_dir.y, 0.0001), snappedf(chapel_light_dir.z, 0.0001)],
		"chapel_light_color": "#" + chapel_light_color.to_html(false),
		"chapel_light_energy": snappedf(chapel_light_energy, 0.01),
		"biome_id": String(biome_id),
		"builder_era": String(builder_era),
		"occupant_era": String(occupant_era),
		"ui_skin_id": ui_skin_id,
		"use_rot_ground": use_rot_ground,
		"background_color": "#" + background_color.to_html(false),
		"ambient_light_color": "#" + ambient_light_color.to_html(false),
		"ambient_light_energy": snappedf(ambient_light_energy, 0.001),
		"volumetric_fog_density": snappedf(volumetric_fog_density, 0.0001),
		"voxel_glow_energy": snappedf(voxel_glow_energy, 0.01),
		"door_open_angle_deg": snappedf(door_open_angle_deg, 0.01),
	}


static func import_config_dict(d: Dictionary) -> DungeonSceneConfig:
	var cfg := DungeonSceneConfig.new()
	if not (d is Dictionary):
		return cfg
	if d.has("config_id"):
		cfg.config_id = StringName(String(d["config_id"]))
	if d.has("voxel_scale"):
		cfg.voxel_scale = maxf(0.001, float(d["voxel_scale"]))
	if d.has("chunk_size"):
		cfg.chunk_size = maxi(16, int(d["chunk_size"]))
	if d.has("volume_size") and d["volume_size"] is Array and (d["volume_size"] as Array).size() >= 3:
		var a: Array = d["volume_size"]
		cfg.volume_size = Vector3i(int(a[0]), int(a[1]), int(a[2]))
	if d.has("voxel_offset") and d["voxel_offset"] is Array and (d["voxel_offset"] as Array).size() >= 3:
		var o: Array = d["voxel_offset"]
		cfg.voxel_offset = Vector3(float(o[0]), float(o[1]), float(o[2]))
	if d.has("floor_y"):
		cfg.floor_y = int(d["floor_y"])
	if d.has("upper_floor_y"):
		cfg.upper_floor_y = int(d["upper_floor_y"])
	if d.has("gallery_y"):
		cfg.gallery_y = int(d["gallery_y"])
	if d.has("gallery_depth"):
		cfg.gallery_depth = int(d["gallery_depth"])
	if d.has("bay_size"):
		cfg.bay_size = int(d["bay_size"])
	if d.has("hall_lo") and d["hall_lo"] is Array and (d["hall_lo"] as Array).size() >= 3:
		var hl: Array = d["hall_lo"]
		cfg.hall_lo = Vector3i(int(hl[0]), int(hl[1]), int(hl[2]))
	if d.has("hall_hi") and d["hall_hi"] is Array and (d["hall_hi"] as Array).size() >= 3:
		var hh: Array = d["hall_hi"]
		cfg.hall_hi = Vector3i(int(hh[0]), int(hh[1]), int(hh[2]))
	if d.has("shaft_target") and d["shaft_target"] is Array and (d["shaft_target"] as Array).size() >= 2:
		var st: Array = d["shaft_target"]
		cfg.shaft_target = Vector2i(int(st[0]), int(st[1]))
	if d.has("chapel_altar_voxel") and d["chapel_altar_voxel"] is Array and (d["chapel_altar_voxel"] as Array).size() >= 2:
		var ca: Array = d["chapel_altar_voxel"]
		cfg.chapel_altar_voxel = Vector2i(int(ca[0]), int(ca[1]))
	if d.has("include_set_pieces"):
		cfg.include_set_pieces = bool(d["include_set_pieces"])
	if d.has("collision_enabled"):
		cfg.collision_enabled = bool(d["collision_enabled"])
	if d.has("backface_collision"):
		cfg.backface_collision = bool(d["backface_collision"])
	if d.has("kill_plane_margin_m"):
		cfg.kill_plane_margin_m = maxf(0.5, float(d["kill_plane_margin_m"]))
	if d.has("sun_light_dir") and d["sun_light_dir"] is Array and (d["sun_light_dir"] as Array).size() >= 3:
		var sd: Array = d["sun_light_dir"]
		cfg.sun_light_dir = Vector3(float(sd[0]), float(sd[1]), float(sd[2]))
	if d.has("sun_color"):
		cfg.sun_color = Color.html(String(d["sun_color"]))
	if d.has("sun_energy"):
		cfg.sun_energy = maxf(0.0, float(d["sun_energy"]))
	if d.has("sun_spot_angle"):
		cfg.sun_spot_angle = clampf(float(d["sun_spot_angle"]), 1.0, 89.0)
	if d.has("chapel_light_enabled"):
		cfg.chapel_light_enabled = bool(d["chapel_light_enabled"])
	if d.has("chapel_light_dir") and d["chapel_light_dir"] is Array and (d["chapel_light_dir"] as Array).size() >= 3:
		var cd: Array = d["chapel_light_dir"]
		cfg.chapel_light_dir = Vector3(float(cd[0]), float(cd[1]), float(cd[2]))
	if d.has("chapel_light_color"):
		cfg.chapel_light_color = Color.html(String(d["chapel_light_color"]))
	if d.has("chapel_light_energy"):
		cfg.chapel_light_energy = maxf(0.0, float(d["chapel_light_energy"]))
	if d.has("biome_id"):
		cfg.biome_id = StringName(String(d["biome_id"]))
	if d.has("builder_era"):
		cfg.builder_era = StringName(String(d["builder_era"]))
	if d.has("occupant_era"):
		cfg.occupant_era = StringName(String(d["occupant_era"]))
	if d.has("ui_skin_id"):
		cfg.ui_skin_id = String(d["ui_skin_id"])
	if d.has("use_rot_ground"):
		cfg.use_rot_ground = bool(d["use_rot_ground"])
	if d.has("background_color"):
		cfg.background_color = Color.html(String(d["background_color"]))
	if d.has("ambient_light_color"):
		cfg.ambient_light_color = Color.html(String(d["ambient_light_color"]))
	if d.has("ambient_light_energy"):
		cfg.ambient_light_energy = maxf(0.0, float(d["ambient_light_energy"]))
	if d.has("volumetric_fog_density"):
		cfg.volumetric_fog_density = clampf(float(d["volumetric_fog_density"]), 0.0, 0.25)
	if d.has("voxel_glow_energy"):
		cfg.voxel_glow_energy = maxf(0.0, float(d["voxel_glow_energy"]))
	if d.has("door_open_angle_deg"):
		cfg.door_open_angle_deg = clampf(float(d["door_open_angle_deg"]), 15.0, 165.0)
	return cfg


func config_fingerprint() -> String:
	return RealmRng.hash_variant(export_config_dict()).substr(0, 16)
