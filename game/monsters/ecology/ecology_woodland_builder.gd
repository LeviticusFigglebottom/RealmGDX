class_name EcologyWoodlandBuilder
extends Node3D
## Procedural 3D Medieval Voxel Moonlit Forest Clearing & Hunter's Tracking Glade Builder
## (`game/monsters/ecology/ecology_woodland_builder.gd`).
##
## Builds a self-contained, grounded, zero-orphan 3D woodland clearing under `self`:
##   - Undulating mossy glade terrain, mossy boulder outcrop, and shimmering rocky stream bed
##   - Layered northern spruce/pine trees & medieval silver birch trees framing misty shadows
##   - Elevated timber hunter's watch-blind on oak stilts with warm glowing iron-caged hooded lantern
##   - Articulated 1/32 m voxel Red Stag (branching royal antlers!) & 2 grazing Red Does by the stream
##   - Prowling 3-wolf Dire Wolf pack with glowing amber eyes emerging from misty pine shadows
##   - Illuminated ground spoor trail markers (`hoofprint`, `claw_bark`, `torn_fur`, `crushed_fern`/`blood_trail`)
##     with G-33 colour-blind-safe 3D geometric shape badges + curved wind-scent airflow ribbon arcs
##
## Strictly deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons,
## ZERO leaked orphan nodes on teardown).

const S := 1.0 / 16.0
const S_CRITTER := 1.0 / 32.0

const VOL_SIZE := Vector3i(224, 120, 176)
const GROUND_Y := 20
const LIGHT_DIR := Vector3(-0.35, 0.72, 0.58)

## Compact 8-bit palette for moonlit woodland glade + creatures (strictly < 255 entries).
const _GLADE_PALETTE := [
	# Terrain, stream & boulders
	[&"grass",       ["#2a4a2c", "#213c24", "#345834", "#1a301d"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"moss",        ["#346032", "#284c28", "#42743c", "#1e3a1f"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"dirt",        ["#4a3728", "#3b2c20", "#594331", "#2e2219"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"mud",         ["#332820", "#271f19", "#3f3228"],            0.0, false, VoxelPalette.Surface.MUD],
	[&"stone",       ["#68707a", "#555d66", "#7a8490", "#444b54"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",      ["#484f58", "#393f47", "#57606b", "#2c3138"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"pebble",      ["#5e6670", "#76808a", "#4a5159", "#87929e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"stream",      ["#2a5470", "#366988", "#20425a", "#467fa0"], 0.0, false, VoxelPalette.Surface.GLASS],
	[&"stream_glint",["#8ec8e8", "#bce6ff", "#6aa8cc"],            0.0, true,  VoxelPalette.Surface.GLASS],

	# Flora, pines & birches
	[&"pinebark",    ["#4c382a", "#3d2c21", "#5c4534", "#2e2018"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"pine",        ["#1e3f32", "#173329", "#285040", "#11261e"], 0.35, false, VoxelPalette.Surface.LEAF],
	[&"pine_lit",    ["#2f5b4a", "#3c6e5c", "#24493b"],            0.45, false, VoxelPalette.Surface.LEAF],
	[&"birch",       ["#dcd8ce", "#c4bfb4", "#a8a296", "#eeeae0"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"birch_mark",  ["#34302c", "#48433d", "#24211e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"birchleaf",   ["#4b724c", "#3b5e3e", "#60885a", "#2e4a32"], 0.65, false, VoxelPalette.Surface.LEAF],
	[&"birchgold",   ["#9d8646", "#846f38", "#b59d56"],            0.65, false, VoxelPalette.Surface.LEAF],
	[&"fern",        ["#2f6236", "#3d7842", "#244c29"],            0.85, false, VoxelPalette.Surface.LEAF],
	[&"reed",        ["#3d6840", "#4d7c4c", "#2e5232"],            0.90, false, VoxelPalette.Surface.LEAF],
	[&"moonflower",  ["#cde8ff", "#e8f6ff", "#9bc6ee"],            0.55, true,  VoxelPalette.Surface.LEAF],
	[&"capred",      ["#a4362e", "#842822", "#c44c40"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"fstem",       ["#d4ccb8", "#b4ac9a"],                       0.0, false, VoxelPalette.Surface.SKIN],

	# Watch-blind timber, iron & warm lantern
	[&"oak",         ["#6c4c30", "#583d25", "#7f5b3a", "#452f1c"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",       ["#8a633e", "#765434", "#9e744a", "#604328"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"shingle",     ["#4a4440", "#3b3633", "#5a534d", "#2d2927"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"thatch",      ["#9e824c", "#866d3e", "#b5985c", "#6c5730"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"iron",        ["#3e424a", "#2e3138", "#505560", "#202228"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"rope",        ["#a89264", "#8e7a52", "#c0aa78"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloak",       ["#2e4e44", "#223b34", "#3d6458"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"leather",     ["#74482a", "#5c3820", "#462a18"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"lamp",        ["#fff0a8", "#ffc452", "#ff9a2e"],            0.0, true,  VoxelPalette.Surface.GLASS],

	# Red Stag & Doe herd coats + antlers (lit -> shadowed)
	[&"deer_coat",   ["#b86e3c", "#98582e", "#784220", "#582f16"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"deer_doe",    ["#c68552", "#a86d40", "#885630", "#684022"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"deer_cream",  ["#eadcc0", "#d0c0a2", "#b2a284"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"deer_mane",   ["#6a4228", "#52321e", "#3c2415"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"antler",      ["#e6dcc4", "#c8bca0", "#a4987c", "#7e735c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"hoof",        ["#2a2420", "#1c1816"],                       0.0, false, VoxelPalette.Surface.STONE],

	# Dire Wolf pack coats + glowing amber eyes
	[&"wolfgrey",    ["#8c929c", "#6f7580", "#545a64", "#3c414a", "#282c33"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"wolfcream",   ["#cfd2d6", "#b2b6bc", "#9498a0"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"wolfeye",     ["#ffcf48", "#ff9e1c"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"wolfjaw",     ["#d88e8e", "#b26a6c"],                       0.0, false, VoxelPalette.Surface.SKIN],
	[&"white",       ["#f0ece2", "#d4cec2"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"dark",        ["#181412"],                                  0.0, false, VoxelPalette.Surface.MATTE],

	# Luminous spoor trail accents (high-contrast, colour-blind-safe!)
	[&"spoor_hoof",  ["#6ef0d0", "#a6ffea", "#3ec6a8"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"spoor_claw",  ["#ffcb52", "#ffe68a", "#e89828"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"spoor_fur",   ["#f4e0b2", "#fff2d0", "#d4b476"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"spoor_blood", ["#ff6e54", "#ff9e86", "#d84430"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"spoor_fern",  ["#82f078", "#b8ffaa", "#54c84c"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"spoor_arcane",["#7ad6ff", "#bceaff", "#48a8e8"],            0.0, true,  VoxelPalette.Surface.GLASS],
]

var _pal: VoxelPalette
var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial
var _build_summary: Dictionary = {}


func _init() -> void:
	name = "EcologyWoodlandGlade"


func _ensure_materials() -> void:
	if _vox_mat == null:
		_vox_mat = ShaderMaterial.new()
		_vox_mat.shader = load("res://shaders/voxel.gdshader")
		_vox_mat.set_shader_parameter(&"conditions", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.34)
		_vox_mat.set_shader_parameter(&"sway_scale", 0.6)
	if _vox_glow == null:
		_vox_glow = ShaderMaterial.new()
		_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
		_vox_glow.set_shader_parameter(&"energy", 2.2)


func _build_palette() -> VoxelPalette:
	var p := VoxelPalette.new(&"empty")
	p._kit = &"ecology_moonlit_glade"
	for row: Array in _GLADE_PALETTE:
		p.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))
	return p


## Cleanly frees every child node built under `self` leaving ZERO orphan nodes.
func clear_glade() -> void:
	var kids := get_children()
	for c: Node in kids:
		remove_child(c)
		c.free()
	_build_summary.clear()


func get_build_summary() -> Dictionary:
	return _build_summary.duplicate(true)


## Deterministic stream center X (in voxels) for a given Z coordinate.
static func _stream_cx(z: int) -> float:
	var t := float(z) / float(VOL_SIZE.z)
	return 102.0 + sin(t * PI * 1.45 - 0.55) * 20.0 - (t - 0.5) * 14.0


## Deterministic terrain elevation Y (in voxels) across the glade.
static func _terrain_y(x: int, z: int) -> int:
	var scx := _stream_cx(z)
	var dist_s := absf(float(x) - scx)

	# Stream channel carving
	var y_f := float(GROUND_Y)
	if dist_s < 16.0:
		var u := clampf(dist_s / 16.0, 0.0, 1.0)
		y_f -= (1.0 - u * u) * 5.8
	# Left mossy boulder ridge (wolf stalking ground)
	if x < 76:
		var rx := clampf((76.0 - float(x)) / 52.0, 0.0, 1.0)
		var rz := 1.0 - clampf(absf(float(z) - 86.0) / 86.0, 0.0, 1.0)
		y_f += rx * rx * (5.5 + 4.0 * rz)
	# Right gentle knoll (hunter's watch-blind perch)
	if x > 136:
		var rx2 := clampf((float(x) - 136.0) / 68.0, 0.0, 1.0)
		y_f += rx2 * 3.2
	# Gentle background forest rise
	if z < 44:
		var bz := clampf((44.0 - float(z)) / 44.0, 0.0, 1.0)
		y_f += bz * bz * 4.5
	# Deterministic organic micro-undulation
	var wave := sin(float(x) * 0.065 + 0.4) * cos(float(z) * 0.075 + 1.1) * 1.1
	return clampi(int(round(y_f + wave)), 10, 42)


## Builds the complete moonlit woodland clearing, watch-blind, deer herd, dire wolf pack,
## spoor trail markers, and wind-scent ribbons under `self`.
func build_glade(sim_info: Dictionary = {}, opts: Dictionary = {}) -> Dictionary:
	clear_glade()
	if not ClassDB.class_exists(&"VoxelVolume"):
		return {"ok": false, "error": "VoxelVolume_unavailable"}

	_ensure_materials()
	_pal = _build_palette()

	var glade_seed := int(opts.get("seed", 20261213))
	var gore_level := String(opts.get("gore_level", sim_info.get("gore_level", "low")))
	var wind_dir_deg := int(opts.get("wind_dir_deg", sim_info.get("wind_dir_deg", 225)))

	# 1. Build main voxel terrain, rocky stream, mossy boulder outcrop, layered pine & birch trees,
	#    and elevated timber hunter's watch-blind with hooded lantern
	var vol := VoxelVolume.new()
	vol.create(VOL_SIZE)
	_pal.apply_to(vol)

	var lantern_vox := _build_terrain_and_stream(vol, glade_seed)
	_build_mossy_boulder_outcrop(vol, glade_seed)
	var tree_count := _build_pine_and_birch_trees(vol, glade_seed)
	lantern_vox = _build_hunters_watch_blind(vol, glade_seed)
	# Weathered claw-scored birch snag in foreground-right (keeps watch-blind & lantern 100% unobstructed!)
	_build_claw_scored_birch(vol, Vector3i(136, _terrain_y(136, 134), 134), glade_seed)
	_build_fallen_mossy_log(vol, Vector3i(118, _terrain_y(118, 146), 146), glade_seed)

	vol.bake_sky()

	var terrain_root := Node3D.new()
	terrain_root.name = "GladeTerrainAndBlind"
	add_child(terrain_root)

	var chunk_meshes := 0
	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if m.surface_get_name(si) == "glow" else _vox_mat)
			terrain_root.add_child(mi)
			chunk_meshes += 1

	# 2. Warm Hooded Lantern OmniLight3D + soft bounce fill for warm-vs-cool moonlight contrast
	var lights_root := Node3D.new()
	lights_root.name = "GladeLights"
	add_child(lights_root)

	var lantern_world := Vector3(lantern_vox) * S
	var lantern_light := OmniLight3D.new()
	lantern_light.name = "HunterBlindLanternLight"
	lantern_light.position = lantern_world + Vector3(-0.08, -0.05, 0.08)
	lantern_light.light_color = Color("#ffad42")
	lantern_light.light_energy = 4.6
	lantern_light.omni_range = 7.6
	lantern_light.omni_attenuation = 1.35
	lantern_light.shadow_enabled = true
	lights_root.add_child(lantern_light)

	var warm_spill := OmniLight3D.new()
	warm_spill.name = "WatchBlindWarmSpill"
	warm_spill.position = lantern_world + Vector3(-0.7, -0.95, 0.65)
	warm_spill.light_color = Color("#ff9838")
	warm_spill.light_energy = 1.45
	warm_spill.omni_range = 5.4
	warm_spill.shadow_enabled = false
	lights_root.add_child(warm_spill)

	# Cool moonlit shimmer bounce above the stream so deer & stream ripples sparkle!
	var stream_light := OmniLight3D.new()
	stream_light.name = "MoonlitStreamShimmerLight"
	stream_light.position = Vector3(108.0 * S, float(GROUND_Y + 28) * S, 96.0 * S)
	stream_light.light_color = Color("#88c8ff")
	stream_light.light_energy = 1.65
	stream_light.omni_range = 8.8
	stream_light.shadow_enabled = false
	lights_root.add_child(stream_light)

	# 3. Articulated 1/32 m Red Stag & 2 Grazing Does by the Moonlit Stream
	var fauna_root := Node3D.new()
	fauna_root.name = "GladeWildlife"
	add_child(fauna_root)

	var rig_floating_total := 0
	var deer_specs := [
		{"kind": "stag", "x": 117, "z": 86, "yaw_deg": -48.0, "pose": "alert", "seed": glade_seed + 11},
		{"kind": "doe",  "x": 99,  "z": 100, "yaw_deg": 28.0,  "pose": "graze", "seed": glade_seed + 23},
		{"kind": "doe",  "x": 131, "z": 74,  "yaw_deg": -72.0, "pose": "watch", "seed": glade_seed + 37},
	]
	for ds: Dictionary in deer_specs:
		var rig := _build_deer_rig(String(ds["kind"]), int(ds["seed"]), String(ds["pose"]))
		rig_floating_total += int(rig["floating_voxels"])
		var dx := int(ds["x"])
		var dz := int(ds["z"])
		var dy := maxi(18, _terrain_y(dx, dz))
		var node := _spawn_critter_rig(rig, fauna_root, Vector3(float(dx) * S, float(dy) * S, float(dz) * S), deg_to_rad(float(ds["yaw_deg"])))
		node.name = "Deer_%s_%d" % [String(ds["kind"]), dx]

	# 4. Prowling 3-Wolf Dire Wolf Pack with Glowing Amber Eyes emerging from Misty Pine Shadows
	var wolf_specs := [
		{"name": "DireWolf_Alpha",   "x": 64, "z": 88,  "yaw_deg": 66.0,  "scale": 1.12, "seed": glade_seed + 101},
		{"name": "DireWolf_Flanker", "x": 46, "z": 110, "yaw_deg": 48.0,  "scale": 0.98, "seed": glade_seed + 107},
		{"name": "DireWolf_Shadow",  "x": 68, "z": 60,  "yaw_deg": 42.0,  "scale": 1.02, "seed": glade_seed + 113},
	]
	for ws: Dictionary in wolf_specs:
		var wrig := _build_dire_wolf_rig(int(ws["seed"]))
		rig_floating_total += int(wrig["floating_voxels"])
		var wx := int(ws["x"])
		var wz := int(ws["z"])
		var wy := _terrain_y(wx, wz)
		var wpos := Vector3(float(wx) * S, float(wy) * S, float(wz) * S)
		var wnode := _spawn_critter_rig(wrig, fauna_root, wpos, deg_to_rad(float(ws["yaw_deg"])), float(ws["scale"]))
		wnode.name = String(ws["name"])
		# Subtle amber eye glint light so wolf eyes pop dramatically out of dark pine shadows!
		var eye_light := OmniLight3D.new()
		eye_light.name = String(ws["name"]) + "_EyeGlint"
		eye_light.position = wpos + Vector3(0.28, 0.68, 0.14)
		eye_light.light_color = Color("#ffae28")
		eye_light.light_energy = 0.62
		eye_light.omni_range = 1.9
		eye_light.shadow_enabled = false
		lights_root.add_child(eye_light)

	# 5. Illuminated Ground Spoor Trail Markers (G-33 Colour-Blind-Safe Geometric Badges) + Wind-Scent Ribbons
	var spoor_root := Node3D.new()
	spoor_root.name = "HunterSpoorAndWindRibbons"
	add_child(spoor_root)

	var spoor_specs := [
		{"kind": "hoofprint",  "glyph": "chevron_hoof",     "x": 144, "z": 146, "yaw_deg": -28.0, "col": Color("#6ef0d0")},
		{"kind": "hoofprint",  "glyph": "chevron_hoof",     "x": 122, "z": 134, "yaw_deg": -24.0, "col": Color("#6ef0d0")},
		{"kind": "claw_bark",  "glyph": "triple_slash",     "x": 136, "z": 131, "yaw_deg": -10.0, "col": Color("#ffcb52"), "y_lift": 0.92},
		{"kind": "torn_fur",   "glyph": "tuft_diamond",     "x": 84,  "z": 134, "yaw_deg": 12.0,  "col": Color("#f4e0b2")},
		{"kind": "crushed_fern" if gore_level == "off" else "blood_trail",
		 "glyph": "fern_chevron" if gore_level == "off" else "droplet_triangle",
		 "x": 62, "z": 126, "yaw_deg": 18.0,
		 "col": Color("#82f078") if gore_level == "off" else Color("#ff7258")},
		{"kind": "arcane_scorch", "glyph": "star_scorch",   "x": 54,  "z": 72,  "yaw_deg": 15.0,  "col": Color("#7ad6ff")},
	]
	for i in spoor_specs.size():
		var ss: Dictionary = spoor_specs[i]
		var sx := int(ss["x"])
		var sz := int(ss["z"])
		var sy := maxi(18, _terrain_y(sx, sz))
		var base_pos := Vector3(float(sx) * S, float(sy) * S + 0.04 + float(ss.get("y_lift", 0.0)), float(sz) * S)
		_spawn_spoor_marker(spoor_root, i, String(ss["glyph"]), base_pos, deg_to_rad(float(ss["yaw_deg"])), ss["col"] as Color)

	# Curved luminous wind-scent airflow ribbons sweeping downwind across the clearing
	_build_wind_scent_ribbons(spoor_root, wind_dir_deg)

	# 6. Soft moonlit ground mist layers drifting over the stream & pine treeline
	_build_ground_mist_layers(spoor_root)

	_build_summary = {
		"ok": true,
		"palette_entries": _pal_entry_count(),
		"chunk_meshes": chunk_meshes,
		"tree_count": tree_count,
		"deer_count": deer_specs.size(),
		"wolf_count": wolf_specs.size(),
		"spoor_markers": spoor_specs.size(),
		"rig_floating_voxels": rig_floating_total,
		"lantern_world_pos": lantern_world,
		"glade_center_world": Vector3(110.0 * S, float(GROUND_Y + 12) * S, 94.0 * S),
		"gore_level": gore_level,
		"wind_dir_deg": wind_dir_deg,
	}
	return _build_summary.duplicate(true)


# ===================================================================== Voxel Terrain, Stream, Trees & Watch-Blind

func _pal_entry_count() -> int:
	return maxi(0, _pal._entries.size() - 1)


func _pal_voxel_id(gname: StringName, shade: int) -> int:
	var g: Array = _pal.groups.get(gname, _pal.groups.get(&"stone", [1]))
	if g.is_empty():
		return 1
	return int(g[clampi(shade, 0, g.size() - 1)])


func _set_v(vol: VoxelVolume, x: int, y: int, z: int, gname: StringName, shade: int = -1) -> void:
	if x < 0 or y < 0 or z < 0 or x >= VOL_SIZE.x or y >= VOL_SIZE.y or z >= VOL_SIZE.z:
		return
	var vid: int = _pal.pick(gname, x, y, z) if shade < 0 else _pal_voxel_id(gname, shade)
	vol.set_voxel(x, y, z, vid)


func _build_terrain_and_stream(vol: VoxelVolume, p_seed: int) -> Vector3i:
	var water_y := GROUND_Y - 3
	for z in VOL_SIZE.z:
		var scx := _stream_cx(z)
		for x in VOL_SIZE.x:
			var ty := _terrain_y(x, z)
			var dist_s := absf(float(x) - scx)
			var h := VoxelVolume.hash3(x + p_seed % 997, 7, z * 3)

			# Solid earth/stone sub-foundation
			for y in range(0, maxi(1, ty - 2)):
				_set_v(vol, x, y, z, &"dstone" if y < ty - 5 else &"dirt")

			# Surface cap
			for y in range(maxi(1, ty - 2), ty + 1):
				if dist_s < 11.5:
					_set_v(vol, x, y, z, &"pebble" if h > 0.38 else &"dstone")
				elif dist_s < 16.5:
					_set_v(vol, x, y, z, &"mud" if y == ty and h < 0.45 else &"moss")
				elif x < 74 and h > 0.42:
					_set_v(vol, x, y, z, &"moss")
				else:
					_set_v(vol, x, y, z, &"moss" if h > 0.68 else &"grass")

			# Fill rocky stream channel with moonlit water + shimmering riffle glints
			if ty < water_y and dist_s < 14.5:
				for wy in range(ty + 1, water_y + 1):
					var is_top := (wy == water_y)
					var riffle := is_top and dist_s < 7.5 and (VoxelVolume.hash3(x * 3, wy, z * 5) > 0.87 or (absf(sin(float(z) * 0.24 + float(x) * 0.14)) > 0.94 and h > 0.55))
					_set_v(vol, x, wy, z, &"stream_glint" if riffle else &"stream")

			# Riverbank reeds, ferns, moonlit flowers & small stones
			if y_in_bounds(ty + 1):
				if dist_s >= 11.5 and dist_s <= 17.5 and h > 0.92 and z > 24 and z < 156:
					var rh := 3 + int(VoxelVolume.hash3(x, ty, z) * 4.0)
					for ry in rh:
						_set_v(vol, x, ty + 1 + ry, z, &"reed")
				elif dist_s > 17.5 and h > 0.955 and x > 14 and x < 208 and z > 18 and z < 164:
					# Swaying woodland fern clump
					_set_v(vol, x, ty + 1, z, &"fern")
					_set_v(vol, x + 1, ty + 1, z, &"fern")
					_set_v(vol, x, ty + 2, z, &"fern")
				elif dist_s > 19.0 and dist_s < 52.0 and h < 0.008 and z > 44 and z < 154:
					# Tiny luminous moonlit meadow flower
					_set_v(vol, x, ty + 1, z, &"fern")
					_set_v(vol, x, ty + 2, z, &"moonflower")

	# Stepping stones & wet mossy river boulders along the brook
	var river_stones := [
		Vector3i(102, water_y, 72), Vector3i(110, water_y, 114), Vector3i(92, water_y, 134),
		Vector3i(118, water_y, 58), Vector3i(88, water_y, 82),
	]
	for rs: Vector3i in river_stones:
		_fill_boulder(vol, rs, Vector3(3.4, 2.2, 3.0), true)

	return Vector3i(162, GROUND_Y + 28, 104)


func y_in_bounds(y: int) -> bool:
	return y >= 0 and y < VOL_SIZE.y


func _fill_boulder(vol: VoxelVolume, center: Vector3i, rad: Vector3, mossy_top: bool = true) -> void:
	for dy in range(floori(-rad.y), ceili(rad.y) + 1):
		for dz in range(floori(-rad.z), ceili(rad.z) + 1):
			for dx in range(floori(-rad.x), ceili(rad.x) + 1):
				var nx := float(dx) / maxf(rad.x, 0.1)
				var ny := float(dy) / maxf(rad.y, 0.1)
				var nz := float(dz) / maxf(rad.z, 0.1)
				var jitter := (VoxelVolume.hash3(center.x + dx, center.y + dy, center.z + dz) - 0.5) * 0.24
				if nx * nx + ny * ny + nz * nz + jitter <= 1.0:
					var px := center.x + dx
					var py := center.y + dy
					var pz := center.z + dz
					if mossy_top and ny > 0.42:
						_set_v(vol, px, py, pz, &"moss")
					else:
						var n := Vector3(nx, ny, nz).normalized()
						var d := n.dot(LIGHT_DIR.normalized())
						var s := 0 if d > 0.35 else (1 if d > -0.05 else 2)
						_set_v(vol, px, py, pz, &"stone" if d > -0.1 else &"dstone", s)


func _build_mossy_boulder_outcrop(vol: VoxelVolume, p_seed: int) -> void:
	# Dramatic craggy mossy outcrop framing the left wolf ridge!
	var rocks := [
		[Vector3i(38, _terrain_y(38, 72) + 4, 72),  Vector3(12.0, 9.5, 11.0)],
		[Vector3i(28, _terrain_y(28, 86) + 6, 86),  Vector3(13.0, 12.0, 12.0)],
		[Vector3i(48, _terrain_y(48, 80) + 2, 80),  Vector3(9.5, 6.2, 9.0)],
		[Vector3i(54, _terrain_y(54, 102) + 2, 102), Vector3(8.5, 5.2, 8.0)],
		[Vector3i(34, _terrain_y(34, 124) + 3, 124), Vector3(9.0, 6.5, 8.5)],
	]
	for rk: Array in rocks:
		_fill_boulder(vol, rk[0] as Vector3i, rk[1] as Vector3, true)

	# Woodland red-capped mushrooms clustered at the moist mossy boulder base
	var mush_pts := [Vector3i(60, 0, 106), Vector3i(58, 0, 110), Vector3i(62, 0, 108)]
	for mp: Vector3i in mush_pts:
		var my := _terrain_y(mp.x, mp.z)
		_set_v(vol, mp.x, my + 1, mp.z, &"fstem")
		_set_v(vol, mp.x, my + 2, mp.z, &"capred")
		_set_v(vol, mp.x + 1, my + 2, mp.z, &"capred")
		_set_v(vol, mp.x - 1, my + 2, mp.z, &"capred")
		_set_v(vol, mp.x, my + 2, mp.z + 1, &"capred")
		_set_v(vol, mp.x, my + 2, mp.z - 1, &"capred")
		if p_seed > 0:
			_set_v(vol, mp.x, my + 3, mp.z, &"capred", 2)


func _build_pine_and_birch_trees(vol: VoxelVolume, p_seed: int) -> int:
	# Layered Pine backdrop & left/right framing canopy (leaves center sky gap for the Full Moon!)
	var pines := [
		[22, 24, 74, 15], [46, 20, 82, 16], [70, 18, 72, 14], [134, 18, 78, 15],
		[162, 20, 82, 16], [188, 26, 80, 16], [204, 42, 74, 15],
		[18, 56, 78, 16], [36, 48, 72, 14], [18, 102, 76, 16], [26, 138, 66, 14],
		[198, 66, 74, 15], [206, 98, 70, 14], [192, 142, 62, 13],
	]
	var count := 0
	for i in pines.size():
		var pd: Array = pines[i]
		var tx := int(pd[0])
		var tz := int(pd[1])
		var ty := _terrain_y(tx, tz)
		_build_pine_tree(vol, Vector3i(tx, ty, tz), int(pd[2]), int(pd[3]), p_seed + i * 31)
		count += 1

	# Graceful Silver Birch trees framing the sunlit/moonlit clearing edge (clear sightline to watch-blind!)
	var birches := [
		[144, 42, 56, 12], [174, 46, 54, 12], [58, 42, 52, 12], [44, 142, 50, 12], [194, 132, 50, 11],
	]
	for i in birches.size():
		var bd: Array = birches[i]
		var bx := int(bd[0])
		var bz := int(bd[1])
		var by := _terrain_y(bx, bz)
		_build_birch_tree(vol, Vector3i(bx, by, bz), int(bd[2]), int(bd[3]), p_seed + 500 + i * 29)
		count += 1
	return count


func _build_pine_tree(vol: VoxelVolume, base: Vector3i, height: int, max_rad: int, tseed: int) -> void:
	# Buttressed dark conifer trunk
	for y in range(-2, height - 6):
		var r := 2.4 if y < 6 else (1.7 if y < height / 2 else 1.1)
		var ri := ceili(r)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				if float(dx * dx + dz * dz) <= r * r:
					_set_v(vol, base.x + dx, base.y + y, base.z + dz, &"pinebark")

	# 5 tiered drooping spruce whorls
	var crown_start := int(float(height) * 0.24)
	var tiers := 5
	for ti in tiers:
		var frac := float(ti) / float(tiers)
		var ty0 := base.y + crown_start + int(frac * float(height - crown_start - 4))
		var tier_h := maxi(8, int(float(height - crown_start) / float(tiers)) + 5)
		var tier_r := maxf(3.0, float(max_rad) * (1.0 - frac * 0.72))
		for dy in range(0, tier_h):
			var u := float(dy) / float(tier_h)
			var rad := tier_r * (1.0 - u * 0.85)
			var droop := int((1.0 - u) * 2.0)
			var ri := ceili(rad)
			for dz in range(-ri, ri + 1):
				for dx in range(-ri, ri + 1):
					var dist := sqrt(float(dx * dx + dz * dz))
					if dist > rad:
						continue
					var ang_hash := VoxelVolume.hash3(base.x + dx + tseed % 41, ty0 + dy, base.z + dz)
					if dist > rad * 0.72 and ang_hash < 0.32:
						continue
					var py := ty0 + dy - (droop if dist > rad * 0.55 else 0)
					var lit := (dy > tier_h * 0.55 and dz > 0) or (dist > rad * 0.65 and dy > tier_h * 0.4)
					_set_v(vol, base.x + dx, py, base.z + dz, &"pine_lit" if lit else &"pine")

	# Crisp spire tip
	for dy in range(0, 7):
		_set_v(vol, base.x, base.y + height - 6 + dy, base.z, &"pine_lit" if dy > 3 else &"pine")
		if dy < 4:
			_set_v(vol, base.x + 1, base.y + height - 6 + dy, base.z, &"pine")
			_set_v(vol, base.x - 1, base.y + height - 6 + dy, base.z, &"pine")
			_set_v(vol, base.x, base.y + height - 6 + dy, base.z + 1, &"pine_lit")
			_set_v(vol, base.x, base.y + height - 6 + dy, base.z - 1, &"pine")


func _build_birch_tree(vol: VoxelVolume, base: Vector3i, height: int, crown_r: int, tseed: int) -> void:
	var lean_x := -1.5 if (tseed % 2 == 0) else 1.5
	for y in range(-2, height - 10):
		var u := float(y) / float(maxi(1, height))
		var cx := base.x + int(round(sin(u * PI) * lean_x))
		var r := 1.8 if y < 5 else 1.25
		var ri := ceili(r)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				if float(dx * dx + dz * dz) <= r * r:
					var is_lenticel := ((y % 4 == 0) and VoxelVolume.hash3(cx + dx, base.y + y, base.z + dz) > 0.56)
					_set_v(vol, cx + dx, base.y + y, base.z + dz, &"birch_mark" if is_lenticel else &"birch")

	# 3 airy leaf puffs forming graceful silver birch crown
	var puffs := [
		[Vector3i(base.x, base.y + height - 10, base.z), Vector3(float(crown_r), float(crown_r) * 0.82, float(crown_r))],
		[Vector3i(base.x - crown_r / 2, base.y + height - 16, base.z + 3), Vector3(float(crown_r) * 0.72, float(crown_r) * 0.62, float(crown_r) * 0.72)],
		[Vector3i(base.x + crown_r / 2, base.y + height - 14, base.z - 3), Vector3(float(crown_r) * 0.75, float(crown_r) * 0.65, float(crown_r) * 0.75)],
	]
	for pf: Array in puffs:
		var c: Vector3i = pf[0]
		var r: Vector3 = pf[1]
		for dy in range(floori(-r.y), ceili(r.y) + 1):
			for dz in range(floori(-r.z), ceili(r.z) + 1):
				for dx in range(floori(-r.x), ceili(r.x) + 1):
					var nx := float(dx) / maxf(r.x, 0.1)
					var ny := float(dy) / maxf(r.y, 0.1)
					var nz := float(dz) / maxf(r.z, 0.1)
					var d2 := nx * nx + ny * ny + nz * nz
					if d2 > 1.0:
						continue
					var h := VoxelVolume.hash3(c.x + dx + tseed % 53, c.y + dy, c.z + dz)
					if d2 > 0.68 and h < 0.34:
						continue
					_set_v(vol, c.x + dx, c.y + dy, c.z + dz, &"birchgold" if h > 0.72 else &"birchleaf")


## Builds a foreground silver birch snag scored with 3 luminous amber Dire Wolf claw marks (keeps watch-blind wide open!).
func _build_claw_scored_birch(vol: VoxelVolume, base: Vector3i, _tseed: int) -> void:
	var h := 24
	for y in range(-2, h):
		var r := 2.0 if y < 5 else 1.55
		var ri := ceili(r)
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				if float(dx * dx + dz * dz) <= r * r:
					var is_lenticel := ((y % 4 == 0) and VoxelVolume.hash3(base.x + dx, base.y + y, base.z + dz) > 0.54)
					_set_v(vol, base.x + dx, base.y + y, base.z + dz, &"birch_mark" if is_lenticel else &"birch")
	# Snapped jagged top + side sapling twig with a small tuft of birch leaves
	for dy in range(0, 4):
		_set_v(vol, base.x - 1, base.y + h + dy, base.z, &"birch")
		if dy < 2:
			_set_v(vol, base.x, base.y + h + dy, base.z - 1, &"birch")
	for bx in range(1, 7):
		_set_v(vol, base.x + bx, base.y + h - 4 + bx / 2, base.z - 1, &"birch")
	for dy in range(-2, 3):
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dy * dy + dz * dz <= 9:
					_set_v(vol, base.x + 6 + dx, base.y + h - 1 + dy, base.z - 1 + dz, &"birchgold" if dx > 0 else &"birchleaf")
	# Carve three diagonal luminous amber-gold claw slashes facing the camera (+Z)
	for slash in 3:
		for step in 7:
			var sx := base.x - 1 + slash
			var sy := base.y + 7 + step + slash
			var sz := base.z + 1
			_set_v(vol, sx, sy, sz, &"spoor_claw", slash % 2)
			_set_v(vol, sx, sy, sz + 1, &"spoor_claw", 0)


func _build_fallen_mossy_log(vol: VoxelVolume, base: Vector3i, _tseed: int) -> void:
	for i in range(0, 22):
		var lx := base.x + i
		var lz := base.z + i / 3
		var ly := _terrain_y(lx, lz) + 1
		for dy in range(-1, 3):
			for dz in range(-2, 3):
				if dy * dy + dz * dz <= 4:
					var grp := &"moss" if dy >= 2 and (i % 3 != 0) else &"birch"
					if grp == &"birch" and (i % 4 == 0 and dz == 1):
						grp = &"birch_mark"
					_set_v(vol, lx, ly + dy, lz + dz, grp)


## Builds the elevated medieval timber Hunter's Watch-Blind on oak stilts with a warm iron-caged hooded lantern.
## Returns the exact voxel position of the lantern core.
func _build_hunters_watch_blind(vol: VoxelVolume, _p_seed: int) -> Vector3i:
	var x0 := 154
	var z0 := 86
	var w := 24
	var d := 24
	var deck_y := _terrain_y(x0 + w / 2, z0 + d / 2) + 15
	var wall_h := 12
	var roof_y := deck_y + wall_h + 10

	# 1. Four sturdy oak stilts grounded into stone footing piers
	var posts := [
		Vector2i(x0 + 2, z0 + 2),
		Vector2i(x0 + w - 3, z0 + 2),
		Vector2i(x0 + 2, z0 + d - 3),
		Vector2i(x0 + w - 3, z0 + d - 3),
	]
	for p: Vector2i in posts:
		var gy := _terrain_y(p.x, p.y)
		# Stone footing pier
		for py in range(gy - 2, gy + 3):
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					_set_v(vol, p.x + dx, py, p.y + dz, &"stone")
		# Vertical oak post rising all the way to roof eaves
		var top_y := roof_y - (4 if p.x > x0 + w / 2 else 0)
		for py in range(gy + 2, top_y):
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					_set_v(vol, p.x + dx, py, p.y + dz, &"oak")

	# Diagonal timber X-braces beneath deck
	for i in range(0, w - 6):
		var by := deck_y - 12 + (i * 11) / (w - 6)
		_set_v(vol, x0 + 3 + i, by, z0 + 2, &"oak")
		_set_v(vol, x0 + 3 + i, by, z0 + d - 3, &"oak")
		_set_v(vol, x0 + 2, by, z0 + 3 + i, &"oak")

	# 2. Lashed plank deck platform (with slight front overhang facing stream at -X)
	for dz in range(0, d):
		for dx in range(-2, w):
			_set_v(vol, x0 + dx, deck_y, z0 + dz, &"plank")
			if dx == -2 or dx == w - 1 or dz == 0 or dz == d - 1:
				_set_v(vol, x0 + dx, deck_y - 1, z0 + dz, &"oak")

	# 3. Slatted waist-high timber blind walls + front viewing slit + hung wool cloak on rail
	for y in range(deck_y + 1, deck_y + wall_h):
		var is_slit := (y >= deck_y + 8 and y <= deck_y + 10)
		# Front wall (-X, facing stream/deer/wolves) with wide hunter viewing slit
		for dz in range(1, d - 1):
			if is_slit and dz >= 5 and dz <= d - 6:
				continue
			_set_v(vol, x0 + 1, y, z0 + dz, &"plank" if (y % 2 == 0) else &"oak")
		# Back wall (+X) solid shelter
		for dz in range(1, d - 1):
			_set_v(vol, x0 + w - 2, y, z0 + dz, &"plank")
		# North & South side walls with narrow side slits
		for dx in range(2, w - 2):
			if is_slit and dx >= 6 and dx <= w - 7:
				continue
			_set_v(vol, x0 + dx, y, z0 + 1, &"plank")
			_set_v(vol, x0 + dx, y, z0 + d - 2, &"plank")

	# Hunter's dark forest-green wool cloak draped over front viewing sill!
	for dz in range(7, 15):
		for dy in range(0, 5):
			_set_v(vol, x0, deck_y + 7 - dy, z0 + dz, &"cloak")

	# 4. Pitched lean-to timber shingle & mossy camouflage roof (high at -X front, sloping down to +X back)
	for dx in range(-4, w + 3):
		var slope_y := roof_y - (dx + 4) / 3
		for dz in range(-2, d + 2):
			_set_v(vol, x0 + dx, slope_y, z0 + dz, &"shingle")
			_set_v(vol, x0 + dx, slope_y + 1, z0 + dz, &"thatch" if (dx % 2 == 0) else &"shingle")
			# Mossy camouflage pine boughs tucked along roof eaves!
			if (dx < 2 or dz < 2 or dz > d - 3) and VoxelVolume.hash3(x0 + dx, slope_y, z0 + dz) > 0.56:
				_set_v(vol, x0 + dx, slope_y + 2, z0 + dz, &"pine_lit" if dx < 2 else &"moss")

	# 5. Wooden access ladder on front-south side (+Z)
	var lx := x0 + 14
	var lz := z0 + d
	var lgy := _terrain_y(lx, lz)
	for ly in range(lgy, deck_y + 2):
		_set_v(vol, lx, ly, lz, &"oak")
		_set_v(vol, lx + 5, ly, lz, &"oak")
		if (ly - lgy) % 4 == 2:
			for rx in range(lx + 1, lx + 5):
				_set_v(vol, rx, ly, lz, &"plank")

	# 6. Leather quiver with arrows leaning against front-south post
	for qy in range(deck_y + 1, deck_y + 7):
		_set_v(vol, x0 + 4, qy, z0 + d - 4, &"leather")
	_set_v(vol, x0 + 4, deck_y + 8, z0 + d - 4, &"white")
	_set_v(vol, x0 + 5, deck_y + 8, z0 + d - 4, &"white")

	# 7. Protruding iron-strapped timber bracket + Warm Glowing Hooded Lantern!
	var arm_y := roof_y - 3
	var arm_z := z0 + d - 4
	for ax in range(x0 - 8, x0 + 3):
		_set_v(vol, ax, arm_y, arm_z, &"oak")
	# Iron chain hanging down 4 voxels
	var lan_x := x0 - 7
	var lan_z := arm_z
	for cy in range(arm_y - 4, arm_y):
		_set_v(vol, lan_x, cy, lan_z, &"iron")
	# Hooded iron lantern cap
	var lan_y := arm_y - 7
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if absi(dx) + absi(dz) <= 3:
				_set_v(vol, lan_x + dx, lan_y + 3, lan_z + dz, &"iron")
				_set_v(vol, lan_x + dx, lan_y - 2, lan_z + dz, &"iron")
	_set_v(vol, lan_x, lan_y + 4, lan_z, &"iron")
	# Glowing golden lantern glass core (3x4x3 bright emissive core framed by 4 corner iron ribs!)
	for ly in range(lan_y - 1, lan_y + 3):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var is_corner := (absi(dx) == 1 and absi(dz) == 1)
				if is_corner:
					_set_v(vol, lan_x + dx, ly, lan_z + dz, &"iron")
				else:
					_set_v(vol, lan_x + dx, ly, lan_z + dz, &"lamp", 0 if (dx == 0 and dz == 0) else 1)

	return Vector3i(lan_x, lan_y, lan_z)


# ===================================================================== Articulated 1/32 m Creature Rigs (0 Floaters!)

func _spawn_critter_rig(rig: Dictionary, parent: Node3D, world_pos: Vector3, yaw_rad: float, extra_scale: float = 1.0) -> Node3D:
	var root_n := Node3D.new()
	root_n.position = world_pos
	root_n.rotation = Vector3(0.0, yaw_rad, 0.0)
	root_n.scale = Vector3.ONE * extra_scale
	parent.add_child(root_n)

	var vox_s := float(rig["voxel_size"])
	var bbox: AABB = rig["bbox_m"]
	var min_y_m := bbox.position.y
	var cx_m := bbox.position.x + bbox.size.x * 0.5
	var cz_m := bbox.position.z + bbox.size.z * 0.5

	var nodes: Dictionary = {}
	var pivots: Dictionary = {}
	for p: Dictionary in (rig["parts"] as Array):
		var vol: VoxelVolume = p["vol"]
		var pname: StringName = p["name"]
		var parent_name: StringName = p["parent"]
		var piv: Vector3 = p["pivot"]
		var lo: Vector3i = p["lo"]

		var n := Node3D.new()
		n.name = String(pname)
		if parent_name == &"" or not nodes.has(parent_name):
			root_n.add_child(n)
			n.position = Vector3(piv.x * vox_s - cx_m, piv.y * vox_s - min_y_m, piv.z * vox_s - cz_m)
		else:
			(nodes[parent_name] as Node3D).add_child(n)
			var ppiv: Vector3 = pivots[parent_name]
			n.position = (piv - ppiv) * vox_s

		nodes[pname] = n
		pivots[pname] = piv

		var vsz := vol.get_size()
		var mesh := vol.build_mesh(Vector2i.ZERO, Vector2i(vsz.x, vsz.z), vox_s, Vector3(lo) - piv)
		if mesh != null and mesh.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			for si in mesh.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if mesh.surface_get_name(si) == "glow" else _vox_mat)
			n.add_child(mi)

	# Apply articulated pose overrides
	var pose_map: Dictionary = rig.get("pose", {})
	for pname_v: Variant in pose_map.keys():
		var sn := StringName(String(pname_v))
		if nodes.has(sn):
			(nodes[sn] as Node3D).rotation = pose_map[pname_v] as Vector3

	return root_n


## Builds an articulated 1/32 m voxel Red Stag (with branching royal antlers!) or Red Doe.
func _build_deer_rig(kind: String, vseed: int, pose_name: String) -> Dictionary:
	var is_stag := (kind == "stag")
	var coat := &"deer_coat" if is_stag else &"deer_doe"
	var parts: Array[Dictionary] = []

	var body_paint := func(x: int, y: int, z: int, n: Vector3) -> Array:
		if n.y < -0.35:
			return [&"deer_cream", 0 if n.y > -0.7 else 1]
		if z < 6 and n.z < -0.15:
			return [&"deer_cream", 0]
		if is_stag and z > 24:
			return [&"deer_mane", mini(2, _shade_n(n))]
		var s := _shade_n(n)
		if VoxelVolume.hash3(x + vseed * 5, y * 3, z * 7) < 0.14:
			s = mini(3, s + 1)
		return [coat, s]

	# 1. Body
	var bvol := _make_part_vol(Vector3i(18, 18, 32))
	var blo := Vector3i(0, 12, 1)
	_part_loft(bvol, blo, [
		[3.0, 21.0, 2.5, 2.8],
		[7.0, 22.0, 5.2, 5.4],
		[13.0, 21.4, 4.8, 5.0],
		[20.0, 21.8, 5.2, 5.6],
		[26.5, 22.8, 5.5, 6.0],
		[30.5, 24.0, 3.8, 4.2],
	], 9.0, coat, body_paint)
	parts.append({"name": &"body", "parent": &"", "pivot": Vector3(9.0, 21.0, 17.0), "lo": blo, "vol": bvol})

	# 2. Graceful arched neck + sculpted head + branching royal antlers (if stag!)
	var hlo := Vector3i(-8, 20, 24)
	var hvol := _make_part_vol(Vector3i(34, 42, 26))
	var neck_top := Vector3(9.0, 36.5 if is_stag else 34.0, 35.5)
	_part_tube(hvol, hlo, Vector3(9.0, 24.0, 28.5), neck_top, 3.3 if is_stag else 2.6, 2.3 if is_stag else 1.9, &"deer_mane" if is_stag else coat)
	# Head cranium + tapering muzzle
	_part_ell(hvol, hlo, Vector3(9.0, neck_top.y + 1.5, neck_top.z + 2.0), Vector3(3.1, 2.8, 3.8), coat, body_paint)
	_part_tube(hvol, hlo, Vector3(9.0, neck_top.y + 0.8, neck_top.z + 4.0), Vector3(9.0, neck_top.y - 0.8, neck_top.z + 10.0), 2.1, 1.3, coat)
	# Dark nose + glossy dark eyes + cupped tall ears
	_part_px(hvol, hlo, 8, int(neck_top.y - 1.0), int(neck_top.z + 10.5), &"dark", 0)
	_part_px(hvol, hlo, 9, int(neck_top.y - 1.0), int(neck_top.z + 10.5), &"dark", 0)
	for side: int in [-1, 1]:
		var ex := 9 + side * 2 - (1 if side < 0 else 0)
		_part_px(hvol, hlo, ex, int(neck_top.y + 2.0), int(neck_top.z + 4.0), &"dark", 0)
		_part_tube(hvol, hlo,
			Vector3(9.0 + float(side) * 2.2, neck_top.y + 3.2, neck_top.z + 0.5),
			Vector3(9.0 + float(side) * 4.8, neck_top.y + 6.8, neck_top.z - 1.2),
			1.2, 0.92, coat)
		_part_px(hvol, hlo, int(9.0 + float(side) * 3.4), int(neck_top.y + 4.8), int(neck_top.z + 0.2), &"deer_cream", 1)

	# Royal branching antlers for the Red Stag!
	if is_stag:
		for side: int in [-1, 1]:
			var s := float(side)
			var root_a := Vector3(9.0 + s * 1.6, neck_top.y + 3.8, neck_top.z + 1.4)
			var mid_a := Vector3(9.0 + s * 6.8, neck_top.y + 10.5, neck_top.z - 0.5)
			var top_a := Vector3(9.0 + s * 11.5, neck_top.y + 18.5, neck_top.z - 3.0)
			# Main sweeping beam
			_part_tube(hvol, hlo, root_a, mid_a, 1.15, 1.0, &"antler")
			_part_tube(hvol, hlo, mid_a, top_a, 1.0, 0.92, &"antler")
			# Brow tine sweeping forward
			_part_tube(hvol, hlo, root_a + Vector3(s * 1.4, 2.2, 0.0), Vector3(9.0 + s * 4.2, neck_top.y + 9.2, neck_top.z + 6.2), 0.95, 0.92, &"antler")
			# Trez tine sweeping upward-forward
			_part_tube(hvol, hlo, mid_a, Vector3(9.0 + s * 9.5, neck_top.y + 16.5, neck_top.z + 3.8), 0.95, 0.92, &"antler")
			# Royal crown fork
			_part_tube(hvol, hlo, top_a - Vector3(s * 1.2, 2.5, -0.8), Vector3(9.0 + s * 13.8, neck_top.y + 20.5, neck_top.z - 0.2), 0.92, 0.92, &"antler")
			_part_tube(hvol, hlo, top_a - Vector3(s * 1.2, 2.5, -0.8), Vector3(9.0 + s * 8.2, neck_top.y + 21.8, neck_top.z - 4.2), 0.92, 0.92, &"antler")

	parts.append({"name": &"neck_head", "parent": &"body", "pivot": Vector3(9.0, 24.0, 28.5), "lo": hlo, "vol": hvol})

	# 3. Four slender articulated deer legs with dark cloven hooves
	var legs := [
		{"name": &"leg_fl", "sx": -1.0, "z": 25.0, "kz": 25.5, "pz": 25.0},
		{"name": &"leg_fr", "sx":  1.0, "z": 25.0, "kz": 25.5, "pz": 25.0},
		{"name": &"leg_bl", "sx": -1.0, "z": 8.0,  "kz": 5.5,  "pz": 7.5},
		{"name": &"leg_br", "sx":  1.0, "z": 8.0,  "kz": 5.5,  "pz": 7.5},
	]
	for lg: Dictionary in legs:
		var sx := float(lg["sx"])
		var hx := 9.0 + sx * 3.4
		var hz := float(lg["z"])
		var llo := Vector3i(int(hx) - 3, 0, int(minf(hz, float(lg["kz"]))) - 3)
		var lvol := _make_part_vol(Vector3i(7, 22, 10))
		_part_tube(lvol, llo, Vector3(hx, 19.5, hz), Vector3(hx + sx * 0.2, 10.0, float(lg["kz"])), 1.65, 1.1, coat)
		_part_tube(lvol, llo, Vector3(hx + sx * 0.2, 10.0, float(lg["kz"])), Vector3(hx + sx * 0.2, 2.2, float(lg["pz"])), 1.1, 0.95, &"deer_cream")
		_part_ell(lvol, llo, Vector3(hx + sx * 0.2, 1.1, float(lg["pz"]) + 0.5), Vector3(1.2, 1.1, 1.5), &"hoof")
		parts.append({"name": lg["name"], "parent": &"body", "pivot": Vector3(hx, 19.5, hz), "lo": llo, "vol": lvol})

	# 4. Short white-underside deer tail
	var tlo := Vector3i(6, 17, -2)
	var tvol := _make_part_vol(Vector3i(6, 7, 7))
	_part_tube(tvol, tlo, Vector3(9.0, 21.5, 3.5), Vector3(9.0, 19.0, 0.0), 1.4, 0.95, &"deer_cream")
	parts.append({"name": &"tail", "parent": &"body", "pivot": Vector3(9.0, 21.5, 3.5), "lo": tlo, "vol": tvol})

	var pose := {}
	if pose_name == "alert":
		pose[&"neck_head"] = Vector3(-0.08, 0.22, 0.0)
	elif pose_name == "graze":
		pose[&"neck_head"] = Vector3(0.86, -0.06, 0.0)
	elif pose_name == "watch":
		pose[&"neck_head"] = Vector3(-0.04, -0.28, 0.0)

	return _finalize_critter_rig(kind, S_CRITTER, parts, pose)


## Builds an articulated 1/32 m voxel Dire Wolf with raised hackles, parted snarling jaw & glowing amber eyes!
func _build_dire_wolf_rig(vseed: int) -> Dictionary:
	var parts: Array[Dictionary] = []
	var dark_shift := 1 if (posmod(vseed, 2) == 0) else 0

	var fur := func(x: int, y: int, z: int, n: Vector3) -> Array:
		if n.y < -0.35:
			return [&"wolfcream", 0 if n.y > -0.7 else 1]
		var s := mini(4, _shade_n(n) + dark_shift)
		if n.y > 0.62 and absf(n.x) < 0.42:
			s = mini(4, s + 1)
		if VoxelVolume.hash3(x + vseed * 7, y * 3, z * 5) < 0.16:
			s = mini(4, s + 1)
		return [&"wolfgrey", s]

	# 1. Body with raised spine hackles
	var blo := Vector3i(0, 6, 1)
	var bvol := _make_part_vol(Vector3i(16, 16, 28))
	_part_loft(bvol, blo, [
		[2.0, 12.0, 2.3, 2.3],
		[5.5, 12.6, 4.4, 4.3],
		[10.5, 12.2, 4.0, 3.9],
		[15.5, 12.8, 4.7, 5.0],
		[21.0, 13.8, 5.4, 5.6],
		[25.5, 14.2, 4.4, 4.7],
		[27.8, 14.8, 3.2, 3.4],
	], 8.0, &"wolfgrey", fur)
	for z in range(17, 26):
		var hy := 19 if z >= 19 and z <= 23 else 18
		_part_px(bvol, blo, 7, hy, z, &"wolfgrey", 4)
		_part_px(bvol, blo, 8, hy, z, &"wolfgrey", 4)
	parts.append({"name": &"body", "parent": &"", "pivot": Vector3(8.0, 12.5, 15.0), "lo": blo, "vol": bvol})

	# 2. Stalking head with glowing golden-amber wolf eyes & pointed ears
	var hlo := Vector3i(1, 11, 23)
	var hvol := _make_part_vol(Vector3i(14, 14, 17))
	_part_ell(hvol, hlo, Vector3(8.0, 16.5, 28.5), Vector3(4.3, 4.0, 4.3), &"wolfgrey", fur)
	_part_loft(hvol, hlo, [
		[30.0, 16.0, 3.3, 2.8],
		[33.0, 15.4, 2.5, 2.2],
		[36.5, 15.1, 1.8, 1.6],
		[38.2, 15.0, 1.3, 1.2],
	], 8.0, &"wolfgrey", fur)
	_part_px(hvol, hlo, 7, 15, 38, &"dark", 0)
	_part_px(hvol, hlo, 8, 15, 38, &"dark", 0)
	for side: int in [-1, 1]:
		var ex := 8 + side * 2 - (1 if side < 0 else 0)
		# Bright glowing amber eyes (2-voxel glint for crisp visibility in moonlit pine shadow!)
		_part_px(hvol, hlo, ex, 17, 32, &"wolfeye", 0)
		_part_px(hvol, hlo, ex, 17, 31, &"wolfeye", 1)
		_part_px(hvol, hlo, ex, 18, 31, &"wolfgrey", 4)
		_part_tube(hvol, hlo,
			Vector3(8.0 + float(side) * 2.6, 19.0, 27.2),
			Vector3(8.0 + float(side) * 3.9, 23.4, 26.2),
			1.4, 0.92, &"wolfgrey")
	parts.append({"name": &"head", "parent": &"body", "pivot": Vector3(8.0, 15.5, 26.0), "lo": hlo, "vol": hvol})

	# 3. Snarling lower jaw
	var jlo := Vector3i(5, 11, 29)
	var jvol := _make_part_vol(Vector3i(6, 5, 10))
	_part_loft(jvol, jlo, [
		[29.5, 13.2, 2.2, 1.2],
		[33.0, 12.8, 1.8, 1.0],
		[36.8, 12.7, 1.3, 0.9],
	], 8.0, &"wolfcream")
	_part_px(jvol, jlo, 6, 13, 34, &"white", 0)
	_part_px(jvol, jlo, 9, 13, 34, &"white", 0)
	_part_px(jvol, jlo, 7, 13, 33, &"wolfjaw", 0)
	_part_px(jvol, jlo, 8, 13, 33, &"wolfjaw", 0)
	parts.append({"name": &"jaw", "parent": &"head", "pivot": Vector3(8.0, 13.8, 30.2), "lo": jlo, "vol": jvol})

	# 4. Prowling legs
	var legs := [
		{"name": &"leg_fl", "sx": -1.0, "z": 21.5, "kz": 22.8, "pz": 23.5},
		{"name": &"leg_fr", "sx":  1.0, "z": 21.5, "kz": 22.8, "pz": 23.5},
		{"name": &"leg_bl", "sx": -1.0, "z": 6.5,  "kz": 4.2,  "pz": 6.2},
		{"name": &"leg_br", "sx":  1.0, "z": 6.5,  "kz": 4.2,  "pz": 6.2},
	]
	for lg: Dictionary in legs:
		var sx := float(lg["sx"])
		var hx := 8.0 + sx * 3.3
		var hz := float(lg["z"])
		var llo := Vector3i(int(hx) - 3, 0, int(minf(hz, float(lg["kz"]))) - 3)
		var lvol := _make_part_vol(Vector3i(7, 14, 11))
		_part_tube(lvol, llo, Vector3(hx, 11.0, hz), Vector3(hx + sx * 0.2, 5.5, float(lg["kz"])), 1.8, 1.25, &"wolfgrey")
		_part_tube(lvol, llo, Vector3(hx + sx * 0.2, 5.5, float(lg["kz"])), Vector3(hx + sx * 0.2, 1.2, float(lg["pz"])), 1.25, 1.0, &"wolfcream")
		_part_ell(lvol, llo, Vector3(hx + sx * 0.2, 1.0, float(lg["pz"]) + 1.0), Vector3(1.5, 1.0, 2.2), &"wolfcream")
		parts.append({"name": lg["name"], "parent": &"body", "pivot": Vector3(hx, 11.0, hz), "lo": llo, "vol": lvol})

	# 5. Low stalking bushy tail
	var tlo := Vector3i(4, 5, -9)
	var tvol := _make_part_vol(Vector3i(8, 10, 14))
	_part_loft(tvol, tlo, [
		[-8.5, 7.8, 1.2, 1.2],
		[-5.5, 9.0, 2.3, 2.4],
		[-2.5, 10.6, 2.5, 2.6],
		[1.0, 12.0, 2.1, 2.2],
		[3.5, 12.5, 1.6, 1.7],
	], 8.0, &"wolfgrey", fur)
	parts.append({"name": &"tail", "parent": &"body", "pivot": Vector3(8.0, 12.5, 3.2), "lo": tlo, "vol": tvol})

	var pose := {
		&"head": Vector3(0.14, 0.16, 0.0),
		&"jaw": Vector3(0.24, 0.0, 0.0),
		&"tail": Vector3(-0.08, 0.12, 0.0),
	}
	return _finalize_critter_rig("dire_wolf", S_CRITTER, parts, pose)


func _finalize_critter_rig(species_id: String, vox_s: float, parts: Array[Dictionary], pose: Dictionary) -> Dictionary:
	var floating := 0
	var lo_v := Vector3(1e9, 1e9, 1e9)
	var hi_v := Vector3(-1e9, -1e9, -1e9)
	for p: Dictionary in parts:
		var vol: VoxelVolume = p["vol"]
		var aud := MonsterRigBuilder.audit_floating_voxels(vol)
		floating += int(aud["floating_voxels"])
		var lo: Vector3i = p["lo"]
		var sz := vol.get_size()
		var data := vol.get_data()
		for y in sz.y:
			for z in sz.z:
				var row := sz.x * (z + y * sz.z)
				for x in sz.x:
					if data[x + row] != 0:
						var wx := float(lo.x + x) * vox_s
						var wy := float(lo.y + y) * vox_s
						var wz := float(lo.z + z) * vox_s
						lo_v = lo_v.min(Vector3(wx, wy, wz))
						hi_v = hi_v.max(Vector3(wx + vox_s, wy + vox_s, wz + vox_s))
	return {
		"species_id": species_id,
		"voxel_size": vox_s,
		"parts": parts,
		"pose": pose,
		"floating_voxels": floating,
		"bbox_m": AABB(lo_v, hi_v - lo_v) if lo_v.x < hi_v.x else AABB(),
	}


func _make_part_vol(sz: Vector3i) -> VoxelVolume:
	var v := VoxelVolume.new()
	v.create(sz)
	_pal.apply_to(v)
	return v


func _shade_n(n: Vector3) -> int:
	var d := n.normalized().dot(LIGHT_DIR.normalized()) if n.length_squared() > 0.0001 else 0.0
	return 0 if d > 0.48 else (1 if d > 0.08 else (2 if d > -0.32 else 3))


func _part_px(vol: VoxelVolume, lo: Vector3i, x: int, y: int, z: int, gname: StringName, shade: int) -> void:
	var p := Vector3i(x, y, z) - lo
	var s := vol.get_size()
	if p.x >= 0 and p.y >= 0 and p.z >= 0 and p.x < s.x and p.y < s.y and p.z < s.z:
		vol.set_voxel(p.x, p.y, p.z, _pal_voxel_id(gname, shade))


func _part_loft(vol: VoxelVolume, lo: Vector3i, prof: Array, cx: float, gname: StringName, paint := Callable()) -> void:
	var z0 := float(prof[0][0])
	var z1 := float(prof[prof.size() - 1][0])
	for z in range(floori(z0), ceili(z1)):
		var zc := float(z) + 0.5
		if zc < z0 or zc > z1:
			continue
		var k := 0
		while k < prof.size() - 2 and zc > float(prof[k + 1][0]):
			k += 1
		var a: Array = prof[k]
		var b: Array = prof[k + 1]
		var t := clampf((zc - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
		var cy := lerpf(float(a[1]), float(b[1]), t)
		var rx := lerpf(float(a[2]), float(b[2]), t)
		var ry := lerpf(float(a[3]), float(b[3]), t)
		var slope := ((float(b[2]) - float(a[2])) + (float(b[3]) - float(a[3]))) * 0.5 / maxf(float(b[0]) - float(a[0]), 0.001)
		for y in range(floori(cy - ry), ceili(cy + ry) + 1):
			for x in range(floori(cx - rx), ceili(cx + rx) + 1):
				var nx := (float(x) + 0.5 - cx) / maxf(rx, 0.01)
				var ny := (float(y) + 0.5 - cy) / maxf(ry, 0.01)
				var d := nx * nx + ny * ny
				if d > 1.0:
					continue
				var n := Vector3(nx, ny, -slope * 1.4 * sqrt(d))
				var g := gname
				var s := _shade_n(n)
				if paint.is_valid():
					var o: Array = paint.call(x, y, z, n)
					if not o.is_empty():
						g = o[0]
						s = o[1]
				_part_px(vol, lo, x, y, z, g, s)


func _part_ell(vol: VoxelVolume, lo: Vector3i, c: Vector3, r: Vector3, gname: StringName, paint := Callable()) -> void:
	for y in range(floori(c.y - r.y), ceili(c.y + r.y) + 1):
		for z in range(floori(c.z - r.z), ceili(c.z + r.z) + 1):
			for x in range(floori(c.x - r.x), ceili(c.x + r.x) + 1):
				var n := Vector3(
					(float(x) + 0.5 - c.x) / maxf(r.x, 0.01),
					(float(y) + 0.5 - c.y) / maxf(r.y, 0.01),
					(float(z) + 0.5 - c.z) / maxf(r.z, 0.01)
				)
				if n.length() > 1.0:
					continue
				var g := gname
				var s := _shade_n(n)
				if paint.is_valid():
					var o: Array = paint.call(x, y, z, n)
					if not o.is_empty():
						g = o[0]
						s = o[1]
				_part_px(vol, lo, x, y, z, g, s)


func _part_tube(vol: VoxelVolume, lo: Vector3i, a: Vector3, b: Vector3, ra: float, rb: float, gname: StringName) -> void:
	ra = maxf(ra, 0.92)
	rb = maxf(rb, 0.92)
	var r := maxf(ra, rb) + 1.0
	var ab := b - a
	var ab2 := maxf(ab.length_squared(), 0.0001)
	for y in range(floori(minf(a.y, b.y) - r), ceili(maxf(a.y, b.y) + r) + 1):
		for z in range(floori(minf(a.z, b.z) - r), ceili(maxf(a.z, b.z) + r) + 1):
			for x in range(floori(minf(a.x, b.x) - r), ceili(maxf(a.x, b.x) + r) + 1):
				var p := Vector3(float(x) + 0.5, float(y) + 0.5, float(z) + 0.5)
				var t := clampf((p - a).dot(ab) / ab2, 0.0, 1.0)
				var q := a + ab * t
				if p.distance_to(q) <= lerpf(ra, rb, t):
					_part_px(vol, lo, x, y, z, gname, _shade_n(p - q))


# ===================================================================== Illuminated Spoor Markers, G-33 Badges & Wind-Scent Ribbons

func _emissive_mat(col: Color, alpha: float = 0.92, double_sided: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.65
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if double_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _spawn_spoor_marker(parent: Node3D, idx: int, glyph_name: String, world_pos: Vector3, yaw_rad: float, col: Color) -> void:
	var root_m := Node3D.new()
	root_m.name = "SpoorMarker_%d_%s" % [idx, glyph_name]
	root_m.position = world_pos
	root_m.rotation = Vector3(0.0, yaw_rad, 0.0)
	parent.add_child(root_m)

	var mat_ring := _emissive_mat(col, 0.72)
	var mat_glyph := _emissive_mat(col.lightened(0.22), 0.96)

	# Ground tracking ring halo
	var ring_mesh := _make_ring_mesh(0.24, 0.30, 20)
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ring_mesh
	ring_mi.material_override = mat_ring
	ring_mi.position = Vector3(0.0, 0.02, 0.0)
	root_m.add_child(ring_mi)

	# Distinct G-33 colour-blind-safe 3D geometric shape badge floating slightly above the track
	var badge_root := Node3D.new()
	badge_root.position = Vector3(0.0, 0.24, 0.0)
	root_m.add_child(badge_root)

	match glyph_name:
		"chevron_hoof":
			# Twin cloven hoof chevrons angled nicely for clear 3D readability
			_add_bar(badge_root, Vector3(-0.075, 0.08, 0.0), Vector3(0.055, 0.20, 0.04), Vector3(0.0, 0.0, -0.26), mat_glyph)
			_add_bar(badge_root, Vector3(0.075, 0.08, 0.0), Vector3(0.055, 0.20, 0.04), Vector3(0.0, 0.0, 0.26), mat_glyph)
		"triple_slash":
			# Three diagonal claw slashes
			for k in [-1, 0, 1]:
				_add_bar(badge_root, Vector3(float(k) * 0.09, float(k) * 0.03, 0.0), Vector3(0.035, 0.28, 0.035), Vector3(0.0, 0.0, 0.32), mat_glyph)
		"tuft_diamond":
			# Crisp diamond beacon
			_add_bar(badge_root, Vector3(0.0, 0.0, 0.0), Vector3(0.18, 0.18, 0.04), Vector3(0.0, 0.0, PI * 0.25), mat_glyph)
		"droplet_triangle":
			# Warning inverted triangle / droplet
			_add_bar(badge_root, Vector3(-0.07, 0.03, 0.0), Vector3(0.04, 0.20, 0.04), Vector3(0.0, 0.0, -0.38), mat_glyph)
			_add_bar(badge_root, Vector3(0.07, 0.03, 0.0), Vector3(0.04, 0.20, 0.04), Vector3(0.0, 0.0, 0.38), mat_glyph)
			_add_bar(badge_root, Vector3(0.0, 0.12, 0.0), Vector3(0.20, 0.04, 0.04), Vector3.ZERO, mat_glyph)
		"fern_chevron":
			# Crushed fern frond (non-gore remap!)
			_add_bar(badge_root, Vector3(0.0, 0.0, 0.0), Vector3(0.035, 0.24, 0.035), Vector3.ZERO, mat_glyph)
			_add_bar(badge_root, Vector3(-0.07, 0.04, 0.0), Vector3(0.14, 0.035, 0.035), Vector3(0.0, 0.0, 0.45), mat_glyph)
			_add_bar(badge_root, Vector3(0.07, 0.04, 0.0), Vector3(0.14, 0.035, 0.035), Vector3(0.0, 0.0, -0.45), mat_glyph)
		"star_scorch":
			# 4-axis arcane star burst
			_add_bar(badge_root, Vector3.ZERO, Vector3(0.26, 0.04, 0.04), Vector3.ZERO, mat_glyph)
			_add_bar(badge_root, Vector3.ZERO, Vector3(0.04, 0.26, 0.04), Vector3.ZERO, mat_glyph)
			_add_bar(badge_root, Vector3.ZERO, Vector3(0.22, 0.035, 0.035), Vector3(0.0, 0.0, PI * 0.25), mat_glyph)
			_add_bar(badge_root, Vector3.ZERO, Vector3(0.22, 0.035, 0.035), Vector3(0.0, 0.0, -PI * 0.25), mat_glyph)
		_:
			_add_bar(badge_root, Vector3.ZERO, Vector3(0.16, 0.16, 0.04), Vector3.ZERO, mat_glyph)

	# Small warm/tinted ground accent glow
	var sl := OmniLight3D.new()
	sl.position = Vector3(0.0, 0.22, 0.0)
	sl.light_color = col
	sl.light_energy = 0.65
	sl.omni_range = 1.6
	sl.shadow_enabled = false
	root_m.add_child(sl)


func _add_bar(parent: Node3D, pos: Vector3, sz: Vector3, rot: Vector3, mat: Material) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)


func _make_ring_mesh(r_in: float, r_out: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var p0 := Vector3(cos(a0) * r_in, 0.0, sin(a0) * r_in)
		var p1 := Vector3(cos(a0) * r_out, 0.0, sin(a0) * r_out)
		var p2 := Vector3(cos(a1) * r_out, 0.0, sin(a1) * r_out)
		var p3 := Vector3(cos(a1) * r_in, 0.0, sin(a1) * r_in)
		st.add_vertex(p0)
		st.add_vertex(p1)
		st.add_vertex(p2)
		st.add_vertex(p0)
		st.add_vertex(p2)
		st.add_vertex(p3)
	st.generate_normals()
	return st.commit()


## Builds graceful translucent luminous wind-scent airflow ribbons sweeping across the glade along wind_dir_deg.
func _build_wind_scent_ribbons(parent: Node3D, wind_dir_deg: int) -> void:
	var rad := deg_to_rad(float(wind_dir_deg))
	var dir := Vector3(sin(rad), 0.0, cos(rad)).normalized()
	var right := Vector3(-dir.z, 0.0, dir.x).normalized()

	var starts := [
		Vector3(9.8,  3.15, 6.4),
		Vector3(9.4,  2.65, 8.2),
		Vector3(8.2,  3.25, 4.7),
	]
	for idx in starts.size():
		var origin: Vector3 = starts[idx]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var segs := 28
		var length_m := 4.0
		var half_w := 0.036
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		for s in range(segs + 1):
			var u := float(s) / float(segs)
			var sway_s := sin(u * PI * 2.2 + float(idx) * 1.4) * 0.30
			var lift_y := sin(u * PI) * 0.22 + cos(u * PI * 1.5) * 0.07
			var pt := origin + dir * (u * length_m) + right * sway_s + Vector3(0.0, lift_y, 0.0)
			var w_taper := half_w * sin(u * PI)
			var pl := pt + Vector3(0.0, w_taper, 0.0)
			var pr := pt - Vector3(0.0, w_taper, 0.0)
			if s > 0:
				st.add_vertex(prev_l)
				st.add_vertex(prev_r)
				st.add_vertex(pr)
				st.add_vertex(prev_l)
				st.add_vertex(pr)
				st.add_vertex(pl)
			prev_l = pl
			prev_r = pr
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "WindScentRibbon_%d" % idx
		mi.mesh = st.commit()
		var col := Color("#78e8f2") if idx != 1 else Color("#9cf5d8")
		var rmat := _emissive_mat(col, 0.34, true)
		rmat.emission_energy_multiplier = 1.15
		mi.material_override = rmat
		parent.add_child(mi)


## Builds subtle radial-alpha moonlit ground mist sheets floating over the rocky brook & pine treeline.
func _build_ground_mist_layers(parent: Node3D) -> void:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var nx := (float(x) - 31.5) / 31.5
			var ny := (float(y) - 31.5) / 31.5
			var d := sqrt(nx * nx + ny * ny)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * 0.22
			img.set_pixel(x, y, Color(0.62, 0.78, 0.94, a))
	var tex := ImageTexture.create_from_image(img)

	var mist_mat := StandardMaterial3D.new()
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.albedo_texture = tex
	mist_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var placements := [
		[Vector3(6.6, 1.38, 5.2), Vector2(6.8, 5.2)],
		[Vector3(4.5, 1.72, 4.0), Vector2(6.2, 5.0)],
		[Vector3(7.4, 1.32, 7.6), Vector2(5.4, 4.4)],
		[Vector3(3.6, 1.95, 6.2), Vector2(5.2, 4.2)],
	]
	for i in placements.size():
		var pl: Array = placements[i]
		var pm := PlaneMesh.new()
		pm.size = pl[1] as Vector2
		var mi := MeshInstance3D.new()
		mi.name = "MoonlitMistLayer_%d" % i
		mi.mesh = pm
		mi.material_override = mist_mat
		mi.position = pl[0] as Vector3
		parent.add_child(mi)
