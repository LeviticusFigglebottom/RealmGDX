class_name CampcraftVoxelBuilder
extends Node3D
## Atmospheric Barony-Scale (1/16 m) 3D Voxel Starlit Wilderness Campsite Builder
## for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Stone-ring roaring campfire with charred oak logs, glowing ember bed, sculpted flame
##     tongues, flickering warm amber `OmniLight3D`s, and rising translucent spark puffs.
##   - Wrought-iron forged tripod suspending a simmering black cast-iron cauldron filled with
##     golden-herbed pottage, wooden ladle, and rising translucent steam wisps.
##   - Pitched matte cream-and-forest canvas ridge tent (STYLE_RULES §3.4: `Surface.CLOTH`,
##     `sway == 0.0`, `glow == false`) with rolled-back entry flap, warm interior lantern glow,
##     taut hemp guy ropes & angled wooden stakes.
##   - Hewn oak log benches, pewter mug & trencher, neatly stacked split seasoned firewood with
##     chopping stump & hatchet, buckled leather saddlebags & provision basket.
##   - Camp Gear Maintenance Bench with dark slate whetstone sharpening block, oil flask,
##     beeswax cake, draped mail/leather harness & upright steel broadsword catching firelight.
##   - Surrounding moonlit granite boulder windbreak, mossy pine-needle clearing, fern tufts,
##     and tall multi-tiered starlit spruce/pine ring framing the crescent-moon night sky.
##   - 100% deterministic (`RealmRng` only, ZERO raw engine RNG); cleans up with 0 orphan nodes.

const VOX_SCALE := 1.0 / 16.0
const LOT_W := 144
const LOT_H := 80
const LOT_D := 128
const GROUND_Y := 8

## Strictly curated campcraft voxel palette (< 90 entries, STYLE_RULES §3.4 compliant cloth).
const CAMP_PALETTE := [
	# Mossy woodland clearing ground, pine-needle loam, packed hearth earth & pebbles
	[&"forest_moss",    ["#273b24", "#1f301d", "#31482c", "#1a2818"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"pine_duff",      ["#483624", "#3b2c1d", "#55402b", "#2f2216"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"packed_earth",   ["#594531", "#4b3928", "#66503a"],            0.0, false, VoxelPalette.Surface.SOIL],
	[&"hearth_ash",     ["#2d2b2a", "#3c3937", "#1f1d1c"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"fern_leaf",      ["#2e542a", "#3d6a36", "#224220"],            0.0, false, VoxelPalette.Surface.LEAF],
	# Moonlit granite boulder windbreak & stone hearth ring
	[&"granite",        ["#6a727c", "#58606a", "#7e8690", "#49505a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"granite_moss",   ["#4b5c4d", "#5b6e5c", "#3b4a3e"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"hearth_stone",   ["#766e66", "#625b54", "#8a8178", "#4f4943"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate_stone",    ["#3a4149", "#4b535d", "#2c3238"],            0.0, false, VoxelPalette.Surface.STONE],
	# Timber: bark, seasoned split oak heartwood, charred logs, pine trunks & spruce needles
	[&"oak_bark",       ["#4c3522", "#3d2a1b", "#5c412a"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"split_oak",      ["#b68950", "#c89b62", "#9e7440"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"hewn_plank",     ["#7e5632", "#6c4828", "#92673e"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"charred_log",    ["#1e1917", "#2b231e", "#151110"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"pine_trunk",     ["#4a3020", "#3a2417", "#5a3c28"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"spruce_needles", ["#1a3626", "#142b1e", "#224430", "#102218"], 0.0, false, VoxelPalette.Surface.LEAF],
	# Matte non-swaying canvas tent, forest trim, bedroll wool, hemp rope & leather (STYLE_RULES §3.4!)
	[&"tent_cream",     ["#e2d5b7", "#eee2c6", "#cbbd9c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"tent_forest",    ["#234730", "#2f5b3f", "#183322"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"tent_trim_gold", ["#b88c34", "#cfa144", "#946f24"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"wool_blanket",   ["#7d2928", "#963634", "#5e1d1c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"leather_saddle", ["#5e341c", "#744225", "#462512"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"wicker",         ["#a8844c", "#bc965c", "#8e6d3c"],            0.0, false, VoxelPalette.Surface.WOOD],
	# Metals & ceramics
	[&"wrought_iron",   ["#23262c", "#32363e", "#181a1f"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"steel_metal",    ["#adb9c7", "#ccd8e6", "#7e8b9a"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_trim",     ["#cfa038", "#e5ba54", "#a37b24"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"pewter",         ["#8b929a", "#a2a9b2", "#6e747c"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"ceramic_jug",    ["#965032", "#ae6240", "#7a3e25"],            0.0, false, VoxelPalette.Surface.STONE],
	# Strictly small light-bearing cores ONLY (embers, fire tongues, tent lantern!)
	[&"ember_core",     ["#ff5a14", "#ff8822", "#ffb838"],            0.0, true,  VoxelPalette.Surface.STONE],
	[&"flame_core",     ["#ffcf48", "#fff099", "#ff841c"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_core",   ["#ffe28a", "#ffb846"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]

var camp_seed: int = 88428842
var is_built: bool = false
var elapsed_s: float = 0.0
var fire_lit: bool = true
var fire_intensity: float = 1.0
var shelter_tier: String = "canvas_ridge_tent"

var _voxel_root: Node3D = null
var _props_root: Node3D = null
var _vfx_root: Node3D = null
var _lights_root: Node3D = null
var _sky_props_root: Node3D = null

var _fire_light_main: OmniLight3D = null
var _fire_light_ember: OmniLight3D = null
var _tent_lantern_light: OmniLight3D = null
var _spark_entries: Array[Dictionary] = []  # {node, base_pos, speed, phase, radius}
var _steam_entries: Array[Dictionary] = []  # {node, base_pos, speed, phase, drift_x, drift_z}
var _flame_tongues: Array[MeshInstance3D] = []

var _use_voxel_shaders: bool = false
var _voxel_mat: Material = null
var _voxel_glow_mat: Material = null


func build_campsite(p_seed: int = 88428842, config: Dictionary = {}) -> Dictionary:
	clear_camp()
	camp_seed = p_seed
	elapsed_s = 0.0
	fire_lit = bool(config.get("fire_lit", true))
	fire_intensity = clampf(float(config.get("fire_intensity", 1.0)), 0.0, 1.5)
	shelter_tier = String(config.get("shelter_tier", "canvas_ridge_tent"))
	_use_voxel_shaders = bool(config.get("use_voxel_shaders", false))

	_prepare_voxel_materials()

	_voxel_root = Node3D.new()
	_voxel_root.name = "CampVoxelTerrainRoot"
	add_child(_voxel_root)

	_props_root = Node3D.new()
	_props_root.name = "CampPropsRoot"
	add_child(_props_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "CampFireSteamVfxRoot"
	add_child(_vfx_root)

	_lights_root = Node3D.new()
	_lights_root.name = "CampLightsRoot"
	add_child(_lights_root)

	_sky_props_root = Node3D.new()
	_sky_props_root.name = "StarlitSkyPropsRoot"
	add_child(_sky_props_root)

	var vox_stats := _build_voxel_clearing_and_camp()
	_build_iron_tripod_and_cauldron()
	_build_tent_guy_ropes_and_stakes()
	_build_whetstone_bench_and_broadsword()
	_build_saddlebags_and_camp_clutter()
	_build_fire_lights_and_vfx()
	if bool(config.get("include_sky_moon", true)):
		_build_starlit_crescent_moon_and_stars()

	is_built = true
	return {
		"ok": true,
		"seed": camp_seed,
		"voxel_chunks": int(vox_stats["chunks"]),
		"pine_trees": int(vox_stats["trees"]),
		"spark_count": _spark_entries.size(),
		"steam_count": _steam_entries.size(),
		"light_count": _lights_root.get_child_count(),
		"total_nodes": count_subtree_nodes(),
	}


func clear_camp() -> void:
	_spark_entries.clear()
	_steam_entries.clear()
	_flame_tongues.clear()
	_fire_light_main = null
	_fire_light_ember = null
	_tent_lantern_light = null
	_voxel_root = null
	_props_root = null
	_vfx_root = null
	_lights_root = null
	_sky_props_root = null
	_voxel_mat = null
	_voxel_glow_mat = null

	var children := get_children()
	for ch: Node in children:
		remove_child(ch)
		ch.free()
	is_built = false


func step_camp(delta: float) -> void:
	if not is_built or delta <= 0.0 or not is_finite(delta):
		return
	elapsed_s += delta
	var t := elapsed_s

	# Warm organic campfire light flicker (deterministic sum of sines — ZERO raw RNG!)
	if _fire_light_main != null:
		var flicker := 1.0 + 0.08 * sin(t * 7.3) + 0.05 * sin(t * 13.7 + 1.1) + 0.03 * cos(t * 21.1)
		_fire_light_main.light_energy = (4.35 * fire_intensity * flicker) if fire_lit else 0.0
		_fire_light_main.position = Vector3(
			0.025 * sin(t * 5.4),
			0.54 + 0.03 * sin(t * 9.2),
			0.02 * cos(t * 6.7)
		)
	if _fire_light_ember != null:
		var glow_pulse := 1.0 + 0.06 * sin(t * 4.1 + 0.6)
		_fire_light_ember.light_energy = (1.65 * fire_intensity * glow_pulse) if fire_lit else 0.0
	if _tent_lantern_light != null:
		_tent_lantern_light.light_energy = 1.18 + 0.05 * sin(t * 6.2 + 2.0)

	# Flickering sculpted flame tongues
	for fi in _flame_tongues.size():
		var fm: MeshInstance3D = _flame_tongues[fi]
		if is_instance_valid(fm):
			fm.visible = fire_lit
			var s_y := 0.90 + 0.18 * sin(t * (8.5 + float(fi) * 1.7) + float(fi) * 1.3)
			fm.scale = Vector3(1.0, s_y * maxf(0.25, fire_intensity), 1.0)

	# Rising glowing ember spark puffs swirling above the stone-ring hearth
	for sp: Dictionary in _spark_entries:
		var node: MeshInstance3D = sp["node"]
		if not is_instance_valid(node):
			continue
		node.visible = fire_lit
		var cyc := fposmod(t * float(sp["speed"]) + float(sp["phase"]), 1.0)
		var base: Vector3 = sp["base_pos"]
		var ang := t * 1.9 + float(sp["phase"]) * 6.28318
		var r := float(sp["radius"]) * (0.45 + cyc * 1.35)
		node.position = Vector3(
			base.x + cos(ang) * r,
			base.y + cyc * 2.15,
			base.z + sin(ang) * r
		)
		var sc := (1.0 - cyc * 0.72) * (0.85 + 0.25 * sin(t * 14.0 + float(sp["phase"]) * 9.0))
		node.scale = Vector3.ONE * maxf(0.15, sc)

	# Gentle rising cauldron steam wisps
	for st_e: Dictionary in _steam_entries:
		var snode: MeshInstance3D = st_e["node"]
		if not is_instance_valid(snode):
			continue
		snode.visible = fire_lit
		var cyc := fposmod(t * float(st_e["speed"]) + float(st_e["phase"]), 1.0)
		var sbase: Vector3 = st_e["base_pos"]
		snode.position = Vector3(
			sbase.x + sin(t * 1.2 + float(st_e["phase"]) * 6.0) * 0.10 + float(st_e["drift_x"]) * cyc,
			sbase.y + cyc * 1.25,
			sbase.z + cos(t * 1.1 + float(st_e["phase"]) * 5.0) * 0.08 + float(st_e["drift_z"]) * cyc
		)
		var puff := 0.55 + cyc * 1.25
		snode.scale = Vector3(puff, puff * 0.88, puff)


func count_subtree_nodes() -> int:
	return _count_nodes_recursive(self)


static func _count_nodes_recursive(n: Node) -> int:
	var c := 1
	for ch: Node in n.get_children():
		c += _count_nodes_recursive(ch)
	return c


func _prepare_voxel_materials() -> void:
	if _use_voxel_shaders and ResourceLoader.exists("res://shaders/voxel.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = ResourceLoader.load("res://shaders/voxel.gdshader")
		sm.set_shader_parameter(&"conditions", 0.0)
		sm.set_shader_parameter(&"sky_floor", 0.16)
		_voxel_mat = sm
	else:
		var std := StandardMaterial3D.new()
		std.vertex_color_use_as_albedo = true
		std.roughness = 0.88
		std.metallic = 0.04
		_voxel_mat = std

	if _use_voxel_shaders and ResourceLoader.exists("res://shaders/voxel_glow.gdshader"):
		var gm := ShaderMaterial.new()
		gm.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader")
		gm.set_shader_parameter(&"energy", 2.2)
		_voxel_glow_mat = gm
	else:
		var gstd := StandardMaterial3D.new()
		gstd.vertex_color_use_as_albedo = true
		gstd.emission_enabled = true
		gstd.emission = Color("#ff9830")
		gstd.emission_energy_multiplier = 2.8
		gstd.roughness = 0.42
		_voxel_glow_mat = gstd


# ==============================================================================
# 1. Voxel Clearing, Stone-Ring Firepit, Canvas Ridge Tent, Benches, Woodpile,
#    Moonlit Boulder Windbreak & Starlit Pine Clearing
# ==============================================================================

func _build_voxel_clearing_and_camp() -> Dictionary:
	var pal := VoxelPalette.new(&"empty")
	for row: Array in CAMP_PALETTE:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))

	var vol := VoxelVolume.new()
	vol.create(Vector3i(LOT_W, LOT_H, LOT_D))
	pal.apply_to(vol)

	var cx := LOT_W / 2
	var cz := LOT_D / 2

	# 1. Grounded woodland clearing slab (y = 0..GROUND_Y-1) with hearth earth, pine duff & mossy outer ring
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(LOT_W - 1, GROUND_Y - 3, LOT_D - 1), _pick_pal(pal, &"pine_duff", 0))
	for z in LOT_D:
		for x in LOT_W:
			var dx := x - cx
			var dz := z - cz
			var dist := sqrt(float(dx * dx + dz * dz))
			var h := RealmRng.draw_int_range(camp_seed, x * 251 + z * 887, RealmRng.STREAM_CNT_BIOME_POI, 3, 0, 0, 99)
			var top_y := GROUND_Y - 1
			# Gentle rising woodland rim around the back and outer flanks
			if dist > 44.0 and z < cz + 26:
				top_y += mini(4, int((dist - 44.0) * 0.14) + (h % 2))
			var mat_id: int
			if dist < 11.0:
				mat_id = _pick_pal(pal, &"hearth_ash", h)
			elif dist < 24.0:
				mat_id = _pick_pal(pal, &"packed_earth" if (h % 5 != 0) else &"pine_duff", h)
			elif dist < 38.0:
				mat_id = _pick_pal(pal, &"pine_duff" if (h % 3 != 0) else &"forest_moss", h)
			else:
				mat_id = _pick_pal(pal, &"forest_moss" if (h % 4 != 0) else &"pine_duff", h)
			for y in range(GROUND_Y - 2, top_y + 1):
				vol.set_voxel(x, y, z, mat_id)
			# Scattered woodland ferns & mossy pebbles outside the hearth ring
			if dist > 26.0 and dist < 54.0 and h >= 95 and z < cz + 30:
				vol.set_voxel(x, top_y + 1, z, _pick_pal(pal, &"fern_leaf", h))
				if h >= 98 and top_y + 2 < LOT_H:
					vol.set_voxel(x, top_y + 2, z, _pick_pal(pal, &"fern_leaf", h + 1))

	# 2. Stone-Ring Roaring Campfire at Clearing Center (cx, GROUND_Y, cz)
	_stamp_stone_ring_campfire(vol, pal, cx, cz)

	# 3. Pitched Cream-and-Forest Canvas Ridge Tent (left-mid of clearing, fully inside hero frame)
	_stamp_canvas_ridge_tent(vol, pal, cx - 28, cz - 10)

	# 4. Two Hewn Log Benches flanking the Campfire (front-left & front-right)
	_stamp_log_bench_left(vol, pal, cx - 18, cz + 17)
	_stamp_log_bench_right(vol, pal, cx + 19, cz + 15)

	# 5. Stacked Split Firewood A-Rack & Chopping Stump (rear-right)
	_stamp_firewood_rack_and_stump(vol, pal, cx + 30, cz - 24)

	# 6. Camp Gear Maintenance Timber Bench (right-mid, fully inside hero frame)
	_stamp_gear_maintenance_bench(vol, pal, cx + 27, cz - 2)

	# 7. Moonlit Granite Boulder Windbreak curving behind the hearth (z = cz - 38..cz - 24)
	_stamp_boulder_windbreak(vol, pal, cx, cz)

	# 8. Surrounding Starlit Spruce & Pine Clearing Ring (open rear-center window for crescent moon!)
	var tree_coords := [
		[cx - 56, cz - 44, 52],
		[cx - 40, cz - 50, 56],
		[cx - 24, cz - 54, 48],
		[cx + 26, cz - 54, 50],
		[cx + 42, cz - 48, 58],
		[cx + 57, cz - 40, 50],
		[cx - 60, cz - 14, 48],
		[cx - 58, cz + 16, 44],
		[cx + 59, cz - 12, 49],
		[cx + 57, cz + 18, 43],
	]
	for ti in tree_coords.size():
		var tc: Array = tree_coords[ti]
		_stamp_pine_tree(vol, pal, int(tc[0]), int(tc[1]), int(tc[2]), ti)

	vol.bake_sky()

	var offset := Vector3(-float(cx), -float(GROUND_Y), -float(cz))
	var chunks := vol.build_chunks(64, VOX_SCALE, offset, false)
	var mesh_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.name = "CampVoxelChunk_%d" % mesh_count
			mi.mesh = m
			for si in m.get_surface_count():
				var sname := m.surface_get_name(si)
				mi.set_surface_override_material(si, _voxel_glow_mat if sname == "glow" else _voxel_mat)
			_voxel_root.add_child(mi)
			mesh_count += 1

	return {"chunks": mesh_count, "trees": tree_coords.size()}


func _stamp_stone_ring_campfire(vol: VoxelVolume, pal: VoxelPalette, cx: int, cz: int) -> void:
	# Circular ring of chunky hearth stones (radius ~9..12 voxels = 0.56..0.75 m)
	for dz in range(-12, 13):
		for dx in range(-12, 13):
			var r := sqrt(float(dx * dx + dz * dz))
			var h := RealmRng.draw_int_range(camp_seed, dx * 37 + dz * 73, RealmRng.STREAM_FIRE_IGNITE, 1, 0, 0, 7)
			if r >= 8.4 and r <= 11.8:
				var sh := 3 + (1 if ((dx + dz + h) % 3 == 0) else 0)
				for y in range(GROUND_Y, GROUND_Y + sh):
					vol.set_voxel(cx + dx, y, cz + dz, _pick_pal(pal, &"hearth_stone", h + y))
			elif r < 8.4:
				# Glowing coal & ash bed inside the stone ring
				var coal_g := &"ember_core" if (fire_lit and r < 6.4 and (h % 3 != 0)) else &"hearth_ash"
				vol.set_voxel(cx + dx, GROUND_Y, cz + dz, _pick_pal(pal, coal_g, h))
				if fire_lit and r < 4.5:
					vol.set_voxel(cx + dx, GROUND_Y + 1, cz + dz, _pick_pal(pal, &"ember_core", h + 1))

	# Crossed charred oak logs pitched in a crisp teepee / star lay over the embers
	for step in range(-6, 7):
		vol.fill_box(Vector3i(cx + step, GROUND_Y + 1, cz - 1), Vector3i(cx + step, GROUND_Y + 2, cz + 1), _pick_pal(pal, &"charred_log", step))
		vol.fill_box(Vector3i(cx - 1, GROUND_Y + 1, cz + step), Vector3i(cx + 1, GROUND_Y + 2, cz + step), _pick_pal(pal, &"charred_log", step + 3))
	# Angled diagonal oak split logs leaning toward center
	for d in range(1, 6):
		var y_l := GROUND_Y + 1 + (5 - d) / 2
		vol.fill_box(Vector3i(cx - d - 1, y_l, cz - d - 1), Vector3i(cx - d, y_l + 1, cz - d), _pick_pal(pal, &"oak_bark", d))
		vol.fill_box(Vector3i(cx + d, y_l, cz + d), Vector3i(cx + d + 1, y_l + 1, cz + d + 1), _pick_pal(pal, &"oak_bark", d + 1))
		vol.fill_box(Vector3i(cx - d - 1, y_l, cz + d), Vector3i(cx - d, y_l + 1, cz + d + 1), _pick_pal(pal, &"charred_log", d + 2))
		vol.fill_box(Vector3i(cx + d, y_l, cz - d - 1), Vector3i(cx + d + 1, y_l + 1, cz - d), _pick_pal(pal, &"charred_log", d + 3))

	# Glowing inner flame voxels when lit
	if fire_lit:
		vol.fill_box(Vector3i(cx - 2, GROUND_Y + 2, cz - 2), Vector3i(cx + 2, GROUND_Y + 4, cz + 2), _pick_pal(pal, &"ember_core", 1))
		vol.fill_box(Vector3i(cx - 1, GROUND_Y + 4, cz - 1), Vector3i(cx + 1, GROUND_Y + 7, cz + 1), _pick_pal(pal, &"flame_core", 0))
		vol.set_voxel(cx, GROUND_Y + 8, cz, _pick_pal(pal, &"flame_core", 1))


func _stamp_canvas_ridge_tent(vol: VoxelVolume, pal: VoxelPalette, tx: int, tz: int) -> void:
	# Authentic medieval A-frame ridge tent: width ~26 vox (1.62m), length ~32 vox (2.0m), ridge height 24 vox (1.5m)
	# Entry faces +Z (front-right toward the campfire!)
	var half_w := 13
	var half_l := 16
	var wall_h := 6
	var ridge_h := 24

	# Groundsheet & crimson wool bedroll inside tent floor
	vol.fill_box(Vector3i(tx - half_w + 2, GROUND_Y, tz - half_l + 2), Vector3i(tx + half_w - 2, GROUND_Y, tz + half_l - 2), _pick_pal(pal, &"tent_forest", 0))
	vol.fill_box(Vector3i(tx - 6, GROUND_Y + 1, tz - 11), Vector3i(tx + 3, GROUND_Y + 2, tz + 6), _pick_pal(pal, &"wool_blanket", 0))
	vol.fill_box(Vector3i(tx - 6, GROUND_Y + 2, tz - 11), Vector3i(tx + 3, GROUND_Y + 3, tz - 7), _pick_pal(pal, &"tent_cream", 1))

	# Small warm camp lantern resting inside the tent entry
	vol.fill_box(Vector3i(tx + 6, GROUND_Y + 1, tz + 7), Vector3i(tx + 8, GROUND_Y + 1, tz + 9), _pick_pal(pal, &"brass_trim", 0))
	vol.fill_box(Vector3i(tx + 6, GROUND_Y + 2, tz + 7), Vector3i(tx + 8, GROUND_Y + 4, tz + 9), _pick_pal(pal, &"lantern_core", 0))
	vol.fill_box(Vector3i(tx + 6, GROUND_Y + 5, tz + 7), Vector3i(tx + 8, GROUND_Y + 5, tz + 9), _pick_pal(pal, &"wrought_iron", 0))

	# Front & rear upright oak ridge poles + horizontal ridge beam + brass finial caps
	for pz: int in [tz - half_l, tz + half_l]:
		vol.fill_box(Vector3i(tx, GROUND_Y, pz), Vector3i(tx + 1, GROUND_Y + ridge_h + 2, pz), _pick_pal(pal, &"oak_bark", pz))
		vol.fill_box(Vector3i(tx, GROUND_Y + ridge_h + 3, pz), Vector3i(tx + 1, GROUND_Y + ridge_h + 4, pz), _pick_pal(pal, &"brass_trim", 0))
	vol.fill_box(Vector3i(tx, GROUND_Y + ridge_h, tz - half_l - 1), Vector3i(tx + 1, GROUND_Y + ridge_h + 1, tz + half_l + 1), _pick_pal(pal, &"hewn_plank", 1))

	# Matte cream-and-forest canvas roof slopes & short vertical sidewalls (STYLE_RULES §3.4 CLOTH!)
	for dz in range(-half_l, half_l + 1):
		var z := tz + dz
		var is_edge_trim := (absi(dz) >= half_l - 2) or (dz % 8 == 0)
		# Short sidewalls (y = GROUND_Y .. GROUND_Y + wall_h)
		for y in range(GROUND_Y, GROUND_Y + wall_h + 1):
			var sw_g := &"tent_forest" if (y <= GROUND_Y + 2 or is_edge_trim) else &"tent_cream"
			vol.set_voxel(tx - half_w, y, z, _pick_pal(pal, sw_g, z + y))
			vol.set_voxel(tx + half_w, y, z, _pick_pal(pal, sw_g, z + y + 1))

		# Sloped A-frame canvas panels from eaves up to ridge
		for sx in range(0, half_w + 1):
			var slope_y := GROUND_Y + wall_h + int(round(float(half_w - sx) * float(ridge_h - wall_h) / float(half_w)))
			var mat_g := &"tent_cream"
			if sx <= 1:
				mat_g = &"tent_forest"  # forest-green ridge cap
			elif sx == half_w or sx == half_w - 1:
				mat_g = &"tent_forest"  # forest-green scalloped eaves valance
			elif is_edge_trim:
				mat_g = &"tent_trim_gold" if absi(dz) == half_l else &"tent_forest"
			for thick in range(0, 2):
				var yy := clampi(slope_y - thick, GROUND_Y, LOT_H - 1)
				vol.set_voxel(tx - sx, yy, z, _pick_pal(pal, mat_g, sx + dz))
				vol.set_voxel(tx + sx, yy, z, _pick_pal(pal, mat_g, sx + dz + 1))

	# Solid closed rear gable wall (z = tz - half_l)
	for sx in range(-half_w, half_w + 1):
		var top_y := GROUND_Y + wall_h + int(round(float(half_w - absi(sx)) * float(ridge_h - wall_h) / float(half_w)))
		for y in range(GROUND_Y, top_y):
			var g := &"tent_forest" if (y <= GROUND_Y + 2 or absi(sx) >= half_w - 1) else &"tent_cream"
			vol.set_voxel(tx + sx, y, tz - half_l, _pick_pal(pal, g, sx + y))

	# Partially tied-back front canvas flaps (z = tz + half_l) leaving cozy open A-doorway!
	for sx in range(-half_w, half_w + 1):
		var top_y := GROUND_Y + wall_h + int(round(float(half_w - absi(sx)) * float(ridge_h - wall_h) / float(half_w)))
		for y in range(GROUND_Y, top_y):
			var open_half := maxi(2, 7 - (y - GROUND_Y) / 3)
			if absi(sx) <= open_half and y < GROUND_Y + ridge_h - 4:
				continue
			var g := &"tent_forest" if (absi(sx) == open_half + 1 or y <= GROUND_Y + 2) else &"tent_cream"
			vol.set_voxel(tx + sx, y, tz + half_l, _pick_pal(pal, g, sx + y))


func _stamp_log_bench_left(vol: VoxelVolume, pal: VoxelPalette, bx: int, bz: int) -> void:
	# Angled hewn split-oak sitting log facing the campfire + pewter mug & bread loaf
	for i in range(-10, 11):
		var x := bx + i
		var z := bz + (i / 3)
		# Bark supports & log underside
		if absi(i) == 7:
			vol.fill_box(Vector3i(x - 1, GROUND_Y, z - 2), Vector3i(x + 1, GROUND_Y + 2, z + 2), _pick_pal(pal, &"oak_bark", i))
		vol.fill_box(Vector3i(x, GROUND_Y + 2, z - 2), Vector3i(x, GROUND_Y + 4, z + 2), _pick_pal(pal, &"oak_bark", i + 1))
		# Flat hewn pale-oak seat surface on top
		vol.fill_box(Vector3i(x, GROUND_Y + 5, z - 2), Vector3i(x, GROUND_Y + 5, z + 2), _pick_pal(pal, &"split_oak", i))
	# Pewter ale tankard & wooden trencher resting on the bench end
	vol.fill_box(Vector3i(bx + 5, GROUND_Y + 6, bz + 1), Vector3i(bx + 7, GROUND_Y + 9, bz + 3), _pick_pal(pal, &"pewter", 0))
	vol.fill_box(Vector3i(bx + 6, GROUND_Y + 9, bz + 2), Vector3i(bx + 6, GROUND_Y + 9, bz + 2), _pick_pal(pal, &"hearth_ash", 0))
	vol.fill_box(Vector3i(bx - 4, GROUND_Y + 6, bz - 2), Vector3i(bx, GROUND_Y + 6, bz + 1), _pick_pal(pal, &"hewn_plank", 2))
	vol.fill_box(Vector3i(bx - 3, GROUND_Y + 7, bz - 1), Vector3i(bx - 1, GROUND_Y + 8, bz), _pick_pal(pal, &"wicker", 1))


func _stamp_log_bench_right(vol: VoxelVolume, pal: VoxelPalette, bx: int, bz: int) -> void:
	for i in range(-9, 10):
		var x := bx + i
		var z := bz - (i / 3)
		if absi(i) == 6:
			vol.fill_box(Vector3i(x - 1, GROUND_Y, z - 2), Vector3i(x + 1, GROUND_Y + 2, z + 2), _pick_pal(pal, &"oak_bark", i))
		vol.fill_box(Vector3i(x, GROUND_Y + 2, z - 2), Vector3i(x, GROUND_Y + 4, z + 2), _pick_pal(pal, &"oak_bark", i + 2))
		vol.fill_box(Vector3i(x, GROUND_Y + 5, z - 2), Vector3i(x, GROUND_Y + 5, z + 2), _pick_pal(pal, &"split_oak", i + 1))


func _stamp_firewood_rack_and_stump(vol: VoxelVolume, pal: VoxelPalette, fx: int, fz: int) -> void:
	# Timber end-stakes holding stacked seasoned split oak logs (pale golden heartwood ends facing camera!)
	vol.fill_box(Vector3i(fx - 9, GROUND_Y, fz - 3), Vector3i(fx - 8, GROUND_Y + 13, fz + 3), _pick_pal(pal, &"oak_bark", 0))
	vol.fill_box(Vector3i(fx + 8, GROUND_Y, fz - 3), Vector3i(fx + 9, GROUND_Y + 13, fz + 3), _pick_pal(pal, &"oak_bark", 1))
	# 4 stacked rows of split oak logs
	for row in 4:
		var y := GROUND_Y + row * 3
		var count := 6 - (row / 2)
		var start_x := fx - 7 + (row / 2)
		for li in count:
			var lx := start_x + li * 2
			vol.fill_box(Vector3i(lx, y, fz - 4), Vector3i(lx + 1, y + 2, fz + 4), _pick_pal(pal, &"oak_bark", row + li))
			# Bright pale seasoned heartwood ends!
			vol.fill_box(Vector3i(lx, y + 1, fz + 4), Vector3i(lx + 1, y + 1, fz + 4), _pick_pal(pal, &"split_oak", li))
			vol.fill_box(Vector3i(lx, y + 1, fz - 4), Vector3i(lx + 1, y + 1, fz - 4), _pick_pal(pal, &"split_oak", li + 1))

	# Wide oak chopping stump beside the woodpile + steel splitting hatchet embedded in top!
	var sx := fx - 14
	var sz := fz + 6
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			if dx * dx + dz * dz <= 18:
				for y in range(GROUND_Y, GROUND_Y + 7):
					var g := &"split_oak" if (y == GROUND_Y + 6 and dx * dx + dz * dz <= 11) else &"oak_bark"
					vol.set_voxel(sx + dx, y, sz + dz, _pick_pal(pal, g, dx + dz + y))
	# Steel hatchet head + oak haft sticking out at a crisp angle
	vol.fill_box(Vector3i(sx - 1, GROUND_Y + 7, sz), Vector3i(sx + 1, GROUND_Y + 9, sz + 1), _pick_pal(pal, &"steel_metal", 0))
	for hi in range(1, 7):
		vol.set_voxel(sx + hi, GROUND_Y + 8 + hi / 2, sz, _pick_pal(pal, &"hewn_plank", hi))


func _stamp_gear_maintenance_bench(vol: VoxelVolume, pal: VoxelPalette, gx: int, gz: int) -> void:
	# Sturdy hewn-oak maintenance block & timber armour stand (for whetstone, wax, oil & broadsword!)
	vol.fill_box(Vector3i(gx - 9, GROUND_Y, gz - 4), Vector3i(gx - 7, GROUND_Y + 7, gz + 4), _pick_pal(pal, &"oak_bark", 0))
	vol.fill_box(Vector3i(gx + 7, GROUND_Y, gz - 4), Vector3i(gx + 9, GROUND_Y + 7, gz + 4), _pick_pal(pal, &"oak_bark", 1))
	vol.fill_box(Vector3i(gx - 10, GROUND_Y + 7, gz - 5), Vector3i(gx + 10, GROUND_Y + 9, gz + 5), _pick_pal(pal, &"hewn_plank", 0))

	# Dark wet slate whetstone sharpening block resting on top-left of the bench
	vol.fill_box(Vector3i(gx - 7, GROUND_Y + 10, gz - 2), Vector3i(gx - 1, GROUND_Y + 11, gz + 1), _pick_pal(pal, &"slate_stone", 0))
	# Beeswax cake (warm golden tint) & tallow ceramic jar on right side of bench
	vol.fill_box(Vector3i(gx + 2, GROUND_Y + 10, gz - 2), Vector3i(gx + 4, GROUND_Y + 11, gz), _pick_pal(pal, &"brass_trim", 1))
	vol.fill_box(Vector3i(gx + 6, GROUND_Y + 10, gz + 1), Vector3i(gx + 8, GROUND_Y + 13, gz + 3), _pick_pal(pal, &"ceramic_jug", 0))

	# Wooden armour-care trestle just behind bench with leather brigandine vest & rivets
	vol.fill_box(Vector3i(gx + 3, GROUND_Y, gz - 10), Vector3i(gx + 5, GROUND_Y + 16, gz - 8), _pick_pal(pal, &"oak_bark", 2))
	vol.fill_box(Vector3i(gx - 2, GROUND_Y + 14, gz - 9), Vector3i(gx + 10, GROUND_Y + 15, gz - 9), _pick_pal(pal, &"hewn_plank", 2))
	# Leather-and-brass riveted brigandine draped on the crossbar
	vol.fill_box(Vector3i(gx, GROUND_Y + 8, gz - 10), Vector3i(gx + 8, GROUND_Y + 14, gz - 8), _pick_pal(pal, &"leather_saddle", 0))
	for rx in range(gx + 1, gx + 8, 2):
		vol.set_voxel(rx, GROUND_Y + 11, gz - 8, _pick_pal(pal, &"brass_trim", rx))
		vol.set_voxel(rx, GROUND_Y + 9, gz - 8, _pick_pal(pal, &"brass_trim", rx + 1))


func _stamp_boulder_windbreak(vol: VoxelVolume, pal: VoxelPalette, cx: int, cz: int) -> void:
	# Curved crescent of mossy granite boulders behind the camp catching silver moonlight!
	var boulders := [
		[cx - 18, cz - 33, 11, 13, 9],
		[cx - 6,  cz - 36, 13, 17, 10],
		[cx + 8,  cz - 35, 12, 15, 10],
		[cx + 21, cz - 31, 10, 12, 9],
		[cx - 32, cz - 34, 9,  11, 8],
	]
	for bi in boulders.size():
		var b: Array = boulders[bi]
		var bx := int(b[0])
		var bz := int(b[1])
		var rx := int(b[2])
		var ry := int(b[3])
		var rz := int(b[4])
		for dy in range(0, ry + 1):
			for dz in range(-rz, rz + 1):
				for dx in range(-rx, rx + 1):
					var nx := float(dx) / float(rx)
					var ny := float(dy) / float(ry)
					var nz := float(dz) / float(rz)
					var jitter := float(RealmRng.draw_int_range(camp_seed, (bx + dx) * 19 + (bz + dz) * 43 + dy * 7, RealmRng.STREAM_WG_HEIGHT, 9, bi, -14, 14)) / 100.0
					if nx * nx + ny * ny * 0.92 + nz * nz + jitter <= 1.0:
						var g := &"granite_moss" if (ny > 0.62 and (dx + dz) % 3 == 0) else &"granite"
						var vx := clampi(bx + dx, 1, LOT_W - 2)
						var vy := clampi(GROUND_Y + dy, 1, LOT_H - 2)
						var vz := clampi(bz + dz, 1, LOT_D - 2)
						vol.set_voxel(vx, vy, vz, _pick_pal(pal, g, dx + dy + dz))


func _stamp_pine_tree(vol: VoxelVolume, pal: VoxelPalette, tx: int, tz: int, height: int, tree_idx: int) -> void:
	# Grounded stout pine trunk + 5 layered conical spruce bough tiers
	var max_h := mini(height, LOT_H - GROUND_Y - 3)
	for y in range(GROUND_Y, GROUND_Y + max_h):
		var rad := 2 if y < GROUND_Y + 8 else 1
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dz * dz <= rad * rad + 1:
					var vx := clampi(tx + dx, 1, LOT_W - 2)
					var vz := clampi(tz + dz, 1, LOT_D - 2)
					vol.set_voxel(vx, y, vz, _pick_pal(pal, &"pine_trunk", y + tree_idx))

	var canopy_start := GROUND_Y + 12
	var canopy_top := GROUND_Y + max_h + 2
	for y in range(canopy_start, mini(LOT_H - 1, canopy_top)):
		var frac := float(y - canopy_start) / maxf(1.0, float(canopy_top - canopy_start))
		var tier_wave := 1.0 + 0.24 * sin(frac * 18.0 + float(tree_idx))
		var r := maxf(1.0, (1.0 - frac) * 12.5 * tier_wave)
		var ri := int(ceil(r))
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var d := sqrt(float(dx * dx + dz * dz))
				var n := RealmRng.draw_int_range(camp_seed, (tx + dx) * 31 + (tz + dz) * 67 + y * 13, RealmRng.STREAM_CNT_FLORA, 4, tree_idx, 0, 10)
				if d <= r and not (d > r - 1.2 and n < 3):
					var vx := clampi(tx + dx, 1, LOT_W - 2)
					var vz := clampi(tz + dz, 1, LOT_D - 2)
					vol.set_voxel(vx, y, vz, _pick_pal(pal, &"spruce_needles", dx + dy_hash(y, dz, tree_idx)))


static func dy_hash(y: int, dz: int, idx: int) -> int:
	return y * 3 + dz * 5 + idx


# ==============================================================================
# 2. Wrought-Iron Tripod & Simmering Black Cauldron Over the Hearth
# ==============================================================================

func _build_iron_tripod_and_cauldron() -> void:
	var tripod := Node3D.new()
	tripod.name = "IronTripodCauldron"
	_props_root.add_child(tripod)

	var iron_mat := _std_mat(Color("#25282e"), 0.42, 0.85)
	var cauldron_mat := _std_mat(Color("#191b1f"), 0.52, 0.78)
	var brass_mat := _std_mat(Color("#cfa03c"), 0.34, 0.84)
	var stew_mat := _std_mat(Color("#b86e24"), 0.25, 0.05)
	stew_mat.emission_enabled = true
	stew_mat.emission = Color("#8f4a14")
	stew_mat.emission_energy_multiplier = 0.55
	var wood_mat := _std_mat(Color("#7a502c"), 0.86, 0.0)

	# 3 splayed forged-iron legs meeting cleanly at apex ring (y = 1.48 m)
	var apex := Vector3(0.0, 1.48, 0.0)
	var foot_radius := 0.86
	for li in 3:
		var ang := deg_to_rad(float(li) * 120.0 + 28.0)
		var foot := Vector3(cos(ang) * foot_radius, -0.02, sin(ang) * foot_radius)
		tripod.add_child(_make_strut(foot, apex, 0.024, iron_mat, "TripodLeg_%d" % li))

	# Apex forged ring & S-hook chain links suspending the cauldron
	var ring := MeshInstance3D.new()
	ring.name = "TripodApexRing"
	var tm := TorusMesh.new()
	tm.inner_radius = 0.032
	tm.outer_radius = 0.055
	ring.mesh = tm
	ring.material_override = iron_mat
	ring.position = apex + Vector3(0.0, -0.02, 0.0)
	ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	tripod.add_child(ring)

	for ci in 5:
		var link := MeshInstance3D.new()
		link.name = "ChainLink_%d" % ci
		var lm := TorusMesh.new()
		lm.inner_radius = 0.012
		lm.outer_radius = 0.024
		link.mesh = lm
		link.material_override = iron_mat
		link.position = Vector3(0.0, 1.40 - float(ci) * 0.068, 0.0)
		link.rotation_degrees = Vector3(90.0, 90.0 if (ci & 1) == 1 else 0.0, 0.0)
		tripod.add_child(link)

	# Heavy pot-bellied black cast-iron cauldron hovering right over the flames (center y = 0.72 m)
	var belly := MeshInstance3D.new()
	belly.name = "CastIronCauldronBelly"
	var sm := SphereMesh.new()
	sm.radius = 0.27
	sm.height = 0.44
	sm.radial_segments = 24
	sm.rings = 14
	belly.mesh = sm
	belly.material_override = cauldron_mat
	belly.position = Vector3(0.0, 0.68, 0.0)
	tripod.add_child(belly)

	# Thick cast-iron flared lip rim & forged bail arch
	var rim := MeshInstance3D.new()
	rim.name = "CauldronRim"
	var rm := TorusMesh.new()
	rm.inner_radius = 0.19
	rm.outer_radius = 0.25
	rim.mesh = rm
	rim.material_override = iron_mat
	rim.position = Vector3(0.0, 0.86, 0.0)
	tripod.add_child(rim)

	# Forged handle lugs + bail bar connecting to bottom chain link
	tripod.add_child(_make_strut(Vector3(-0.23, 0.86, 0.0), Vector3(0.0, 1.09, 0.0), 0.013, iron_mat, "BailLeft"))
	tripod.add_child(_make_strut(Vector3(0.23, 0.86, 0.0), Vector3(0.0, 1.09, 0.0), 0.013, iron_mat, "BailRight"))

	# Rich simmering golden-herbed venison pottage surface inside the cauldron mouth
	var stew := MeshInstance3D.new()
	stew.name = "SimmeringPottageSurface"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.205
	cm.bottom_radius = 0.195
	cm.height = 0.03
	stew.mesh = cm
	stew.material_override = stew_mat
	stew.position = Vector3(0.0, 0.845, 0.0)
	tripod.add_child(stew)

	# Carved oak ladle resting diagonally across the cauldron rim
	tripod.add_child(_make_strut(Vector3(-0.04, 0.82, -0.02), Vector3(0.24, 1.04, 0.10), 0.014, wood_mat, "WoodenLadle"))
	var brass_cap := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.022
	bm.height = 0.044
	brass_cap.mesh = bm
	brass_cap.material_override = brass_mat
	brass_cap.position = Vector3(0.24, 1.04, 0.10)
	tripod.add_child(brass_cap)


# ==============================================================================
# 3. Canvas Ridge Tent Guy Ropes & Driven Wooden Stakes
# ==============================================================================

func _build_tent_guy_ropes_and_stakes() -> void:
	var tent_world := _vox_to_world(Vector3(float(LOT_W / 2 - 28), float(GROUND_Y), float(LOT_D / 2 - 10)))
	var rope_mat := _std_mat(Color("#c4ad7e"), 0.94, 0.0)
	var stake_mat := _std_mat(Color("#5a3b22"), 0.90, 0.0)

	# 4 corner eave guy-lines + 1 front ridge stay anchored to driven wooden pegs
	var rope_pairs := [
		[tent_world + Vector3(-0.82, 0.42, 0.88),  tent_world + Vector3(-1.38, 0.04, 1.18)],
		[tent_world + Vector3(0.82, 0.42, 0.88),   tent_world + Vector3(1.36, 0.04, 1.18)],
		[tent_world + Vector3(-0.82, 0.42, -0.88), tent_world + Vector3(-1.36, 0.04, -1.16)],
		[tent_world + Vector3(0.82, 0.42, -0.88),  tent_world + Vector3(1.36, 0.04, -1.16)],
		[tent_world + Vector3(0.02, 1.54, 1.02),   tent_world + Vector3(0.02, 0.04, 1.72)],
	]
	for ri in rope_pairs.size():
		var p: Array = rope_pairs[ri]
		var a: Vector3 = p[0]
		var b: Vector3 = p[1]
		_props_root.add_child(_make_strut(a, b, 0.0085, rope_mat, "TentGuyRope_%d" % ri))
		# Angled wooden stake driven into mossy ground
		var dir_out := (b - a)
		dir_out.y = 0.0
		dir_out = dir_out.normalized()
		var stake_bot := b - dir_out * 0.05 + Vector3(0.0, -0.05, 0.0)
		var stake_top := b + dir_out * 0.08 + Vector3(0.0, 0.16, 0.0)
		_props_root.add_child(_make_strut(stake_bot, stake_top, 0.018, stake_mat, "TentStake_%d" % ri))


# ==============================================================================
# 4. Whetstone Gear-Care Details & Upright Steel Broadsword
# ==============================================================================

func _build_whetstone_bench_and_broadsword() -> void:
	var bench_w := _vox_to_world(Vector3(float(LOT_W / 2 + 27), float(GROUND_Y), float(LOT_D / 2 - 2)))
	var sword_root := Node3D.new()
	sword_root.name = "UprightSteelBroadsword"
	# Planted upright right beside the front-left corner of the whetstone bench, angled slightly to catch firelight!
	sword_root.position = bench_w + Vector3(-0.70, 0.0, 0.28)
	sword_root.rotation_degrees = Vector3(-4.0, -32.0, 5.0)
	_props_root.add_child(sword_root)

	var steel_mat := _std_mat(Color("#dce8f5"), 0.18, 0.94)
	var fuller_mat := _std_mat(Color("#8090a2"), 0.34, 0.85)
	var brass_mat := _std_mat(Color("#e2b444"), 0.25, 0.90)
	var grip_mat := _std_mat(Color("#4c2818"), 0.86, 0.0)

	# Tapered double-edged steel blade (point buried in earth, pommel standing high at y = 1.24 m!)
	var blade := MeshInstance3D.new()
	blade.name = "BroadswordBlade"
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(0.078, 0.94, 0.018)
	blade.mesh = bmesh
	blade.material_override = steel_mat
	blade.position = Vector3(0.0, 0.46, 0.0)
	sword_root.add_child(blade)

	var fuller := MeshInstance3D.new()
	fuller.name = "BladeFuller"
	var fmesh := BoxMesh.new()
	fmesh.size = Vector3(0.022, 0.76, 0.022)
	fuller.mesh = fmesh
	fuller.material_override = fuller_mat
	fuller.position = Vector3(0.0, 0.50, 0.0)
	sword_root.add_child(fuller)

	# Forged brass crossguard quillons
	var guard := MeshInstance3D.new()
	guard.name = "BrassCrossguard"
	var gmesh := BoxMesh.new()
	gmesh.size = Vector3(0.30, 0.038, 0.042)
	guard.mesh = gmesh
	guard.material_override = brass_mat
	guard.position = Vector3(0.0, 0.94, 0.0)
	sword_root.add_child(guard)

	# Leather-wrapped grip + heavy octagonal brass wheel pommel
	var grip := MeshInstance3D.new()
	grip.name = "LeatherGrip"
	var grm := CylinderMesh.new()
	grm.top_radius = 0.021
	grm.bottom_radius = 0.024
	grm.height = 0.22
	grip.mesh = grm
	grip.material_override = grip_mat
	grip.position = Vector3(0.0, 1.06, 0.0)
	sword_root.add_child(grip)

	var pommel := MeshInstance3D.new()
	pommel.name = "BrassPommel"
	var pm := SphereMesh.new()
	pm.radius = 0.044
	pm.height = 0.070
	pm.radial_segments = 12
	pm.rings = 8
	pommel.mesh = pm
	pommel.material_override = brass_mat
	pommel.position = Vector3(0.0, 1.20, 0.0)
	sword_root.add_child(pommel)

	# Waxed longbow leaning beside the right side of the gear bench
	var bow_mat := _std_mat(Color("#8c5e32"), 0.72, 0.05)
	var string_mat := _std_mat(Color("#e8dec2"), 0.88, 0.0)
	var bow_base := bench_w + Vector3(0.76, 0.0, -0.05)
	_props_root.add_child(_make_strut(bow_base + Vector3(0.0, 0.02, 0.05), bow_base + Vector3(0.08, 0.68, -0.04), 0.018, bow_mat, "LongbowLowerLimb"))
	_props_root.add_child(_make_strut(bow_base + Vector3(0.08, 0.68, -0.04), bow_base + Vector3(0.01, 1.32, -0.14), 0.017, bow_mat, "LongbowUpperLimb"))
	_props_root.add_child(_make_strut(bow_base + Vector3(0.0, 0.02, 0.05), bow_base + Vector3(0.01, 1.32, -0.14), 0.005, string_mat, "BeeswaxedBowstring"))


# ==============================================================================
# 5. Buckled Leather Saddlebags & Provision Basket Near Tent Entrance
# ==============================================================================

func _build_saddlebags_and_camp_clutter() -> void:
	var tent_front := _vox_to_world(Vector3(float(LOT_W / 2 - 17), float(GROUND_Y), float(LOT_D / 2 + 4)))
	var leather_mat := _std_mat(Color("#60341a"), 0.76, 0.04)
	var leather_dark := _std_mat(Color("#3f2010"), 0.80, 0.04)
	var brass_mat := _std_mat(Color("#cfa038"), 0.34, 0.84)

	var bag_root := Node3D.new()
	bag_root.name = "LeatherSaddlebags"
	bag_root.position = tent_front
	bag_root.rotation_degrees = Vector3(0.0, 26.0, 0.0)
	_props_root.add_child(bag_root)

	# Twin plump saddlebag pouches draped over a wooden pack saddle
	for side: int in [-1, 1]:
		var pouch := MeshInstance3D.new()
		pouch.name = "SaddlePouch_%d" % side
		var pm := BoxMesh.new()
		pm.size = Vector3(0.24, 0.28, 0.34)
		pouch.mesh = pm
		pouch.material_override = leather_mat
		pouch.position = Vector3(float(side) * 0.16, 0.15, 0.0)
		pouch.rotation_degrees = Vector3(0.0, 0.0, float(-side) * 14.0)
		bag_root.add_child(pouch)

		# Over-flap + twin leather straps + gleaming brass buckles
		var strap := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.26, 0.05, 0.06)
		strap.mesh = sm
		strap.material_override = leather_dark
		strap.position = Vector3(float(side) * 0.17, 0.21, 0.08)
		bag_root.add_child(strap)

		var buckle := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.035, 0.045, 0.045)
		buckle.mesh = bm
		buckle.material_override = brass_mat
		buckle.position = Vector3(float(side) * 0.29, 0.18, 0.08)
		bag_root.add_child(buckle)


# ==============================================================================
# 6. Warm Campfire Lights, Flickering Flames, Spark Puffs & Cauldron Steam Wisps
# ==============================================================================

func _build_fire_lights_and_vfx() -> void:
	# Primary roaring campfire warm amber light (casts cozy dramatic shadows across clearing & tent!)
	_fire_light_main = OmniLight3D.new()
	_fire_light_main.name = "CampfireAmberLight"
	_fire_light_main.position = Vector3(0.0, 0.56, 0.0)
	_fire_light_main.light_color = Color("#ff9436")
	_fire_light_main.light_energy = 4.35 * fire_intensity if fire_lit else 0.0
	_fire_light_main.omni_range = 11.5
	_fire_light_main.omni_attenuation = 1.25
	_fire_light_main.shadow_enabled = true
	_fire_light_main.shadow_bias = 0.045
	_lights_root.add_child(_fire_light_main)

	# Deep orange-red coal bed bounce light illuminating cauldron belly & inner stone ring
	_fire_light_ember = OmniLight3D.new()
	_fire_light_ember.name = "CampfireEmberBounceLight"
	_fire_light_ember.position = Vector3(0.0, 0.26, 0.05)
	_fire_light_ember.light_color = Color("#ff5b18")
	_fire_light_ember.light_energy = 1.65 * fire_intensity if fire_lit else 0.0
	_fire_light_ember.omni_range = 4.5
	_fire_light_ember.omni_attenuation = 1.5
	_fire_light_ember.shadow_enabled = false
	_lights_root.add_child(_fire_light_ember)

	# Cozy lantern light inside the canvas ridge tent illuminating the rolled-back doorway
	var tent_lantern_w := _vox_to_world(Vector3(float(LOT_W / 2 - 21), float(GROUND_Y + 5), float(LOT_D / 2 - 2)))
	_tent_lantern_light = OmniLight3D.new()
	_tent_lantern_light.name = "TentLanternLight"
	_tent_lantern_light.position = tent_lantern_w
	_tent_lantern_light.light_color = Color("#ffbd59")
	_tent_lantern_light.light_energy = 1.18
	_tent_lantern_light.omni_range = 3.2
	_tent_lantern_light.omni_attenuation = 1.6
	_tent_lantern_light.shadow_enabled = false
	_lights_root.add_child(_tent_lantern_light)

	# Sculpted glowing translucent flame tongues licking under the black cauldron
	var flame_outer_mat := StandardMaterial3D.new()
	flame_outer_mat.albedo_color = Color(1.0, 0.48, 0.08, 0.84)
	flame_outer_mat.emission_enabled = true
	flame_outer_mat.emission = Color("#ff7614")
	flame_outer_mat.emission_energy_multiplier = 3.2
	flame_outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var flame_inner_mat := StandardMaterial3D.new()
	flame_inner_mat.albedo_color = Color(1.0, 0.88, 0.36, 0.92)
	flame_inner_mat.emission_enabled = true
	flame_inner_mat.emission = Color("#ffdf66")
	flame_inner_mat.emission_energy_multiplier = 4.0
	flame_inner_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_inner_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var flame_offsets := [
		[Vector3(0.0, 0.34, 0.0), 0.16, 0.42, true],
		[Vector3(-0.11, 0.30, 0.07), 0.11, 0.34, false],
		[Vector3(0.12, 0.31, -0.06), 0.12, 0.35, false],
		[Vector3(0.05, 0.28, 0.11), 0.09, 0.28, false],
		[Vector3(-0.08, 0.29, -0.10), 0.10, 0.30, false],
	]
	for fi in flame_offsets.size():
		var fo: Array = flame_offsets[fi]
		var fm := MeshInstance3D.new()
		fm.name = "FlameTongue_%d" % fi
		var cone := CylinderMesh.new()
		cone.top_radius = 0.012
		cone.bottom_radius = float(fo[1])
		cone.height = float(fo[2])
		cone.radial_segments = 8
		fm.mesh = cone
		fm.material_override = flame_inner_mat if bool(fo[3]) else flame_outer_mat
		fm.position = fo[0] as Vector3
		fm.visible = fire_lit
		_vfx_root.add_child(fm)
		_flame_tongues.append(fm)

	# 28 Rising Translucent Glowing Spark Puffs swirling upward above the hearth!
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.78, 0.28, 0.88)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color("#ffaa28")
	spark_mat.emission_energy_multiplier = 3.8
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.022
	spark_mesh.height = 0.044
	spark_mesh.radial_segments = 6
	spark_mesh.rings = 4

	for si in 28:
		var sp_node := MeshInstance3D.new()
		sp_node.name = "CampSparkPuff_%02d" % si
		sp_node.mesh = spark_mesh
		sp_node.material_override = spark_mat
		var phase := float(RealmRng.draw_int_range(camp_seed, si, RealmRng.STREAM_FIRE_SPREAD, 11, si, 0, 999)) / 1000.0
		var speed := 0.24 + float(RealmRng.draw_int_range(camp_seed, si, RealmRng.STREAM_FIRE_SPREAD, 12, si, 0, 220)) / 1000.0
		var rad := 0.14 + float(RealmRng.draw_int_range(camp_seed, si, RealmRng.STREAM_FIRE_SPREAD, 13, si, 0, 260)) / 1000.0
		var base_p := Vector3(0.0, 0.44, 0.0)
		sp_node.position = base_p + Vector3(cos(phase * 6.28) * rad, phase * 1.9, sin(phase * 6.28) * rad)
		sp_node.visible = fire_lit
		_vfx_root.add_child(sp_node)
		_spark_entries.append({
			"node": sp_node,
			"base_pos": base_p,
			"speed": speed,
			"phase": phase,
			"radius": rad,
		})

	# 18 Gentle Translucent Cauldron Steam Wisps rising softly from the simmering pottage!
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_color = Color(0.95, 0.90, 0.80, 0.085)
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	steam_mat.no_depth_test = false

	var steam_mesh := SphereMesh.new()
	steam_mesh.radius = 0.068
	steam_mesh.height = 0.105
	steam_mesh.radial_segments = 10
	steam_mesh.rings = 6

	for wi in 18:
		var st_node := MeshInstance3D.new()
		st_node.name = "CauldronSteamWisp_%02d" % wi
		st_node.mesh = steam_mesh
		st_node.material_override = steam_mat
		var phase := float(wi) / 18.0
		var dx := float(RealmRng.draw_int_range(camp_seed, wi, RealmRng.STREAM_TRV_WEATHER, 21, wi, -240, 240)) / 1000.0
		var dz := float(RealmRng.draw_int_range(camp_seed, wi, RealmRng.STREAM_TRV_WEATHER, 22, wi, -180, 180)) / 1000.0
		var base_p := Vector3(0.0, 0.94, 0.0)
		st_node.position = base_p + Vector3(dx * (0.4 + phase * 1.4), phase * 1.25, dz * (0.4 + phase * 1.2))
		st_node.scale = Vector3(0.65 + phase * 0.9, 0.55 + phase * 0.7, 0.65 + phase * 0.9)
		st_node.visible = fire_lit
		_vfx_root.add_child(st_node)
		_steam_entries.append({
			"node": st_node,
			"base_pos": base_p,
			"speed": 0.18,
			"phase": phase,
			"drift_x": dx * 1.6,
			"drift_z": dz * 1.4,
		})


# ==============================================================================
# 7. Starlit Crescent Moon & Crisp Twinkling Starfield Over the Pine Clearing
# ==============================================================================

func _build_starlit_crescent_moon_and_stars() -> void:
	# Luminous silver-ivory crescent moon poised in the open sky gap above the boulder windbreak!
	var moon_mat := StandardMaterial3D.new()
	moon_mat.albedo_color = Color("#fff6dc")
	moon_mat.emission_enabled = true
	moon_mat.emission = Color("#fff2c2")
	moon_mat.emission_energy_multiplier = 2.8
	moon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.albedo_color = Color("#0b152a")
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var moon_pos := Vector3(1.45, 5.15, -24.0)
	var disc := MeshInstance3D.new()
	disc.name = "CrescentMoonDisc"
	var dm := SphereMesh.new()
	dm.radius = 0.82
	dm.height = 1.64
	dm.radial_segments = 28
	dm.rings = 14
	disc.mesh = dm
	disc.material_override = moon_mat
	disc.position = moon_pos
	_sky_props_root.add_child(disc)

	# Dark-sky occluder sphere offset to carve a crisp luminous crescent!
	var occ := MeshInstance3D.new()
	occ.name = "CrescentMoonOccluder"
	var om := SphereMesh.new()
	om.radius = 0.78
	om.height = 1.56
	om.radial_segments = 28
	om.rings = 14
	occ.mesh = om
	occ.material_override = shadow_mat
	occ.position = moon_pos + Vector3(0.32, 0.22, 0.30)
	_sky_props_root.add_child(occ)

	# 72 crisp deterministic stars scattered across the deep indigo clearing sky window
	var star_mat := StandardMaterial3D.new()
	star_mat.albedo_color = Color("#eef5ff")
	star_mat.emission_enabled = true
	star_mat.emission = Color("#dcebff")
	star_mat.emission_energy_multiplier = 3.4
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.044
	star_mesh.height = 0.088
	star_mesh.radial_segments = 6
	star_mesh.rings = 4

	for sti in 72:
		var sx := float(RealmRng.draw_int_range(camp_seed, sti, RealmRng.STREAM_WG_CALENDAR, 31, sti, -15500, 15500)) / 1000.0
		var sy := float(RealmRng.draw_int_range(camp_seed, sti, RealmRng.STREAM_WG_CALENDAR, 32, sti, 2200, 7400)) / 1000.0
		var sz := -25.0 - float(RealmRng.draw_int_range(camp_seed, sti, RealmRng.STREAM_WG_CALENDAR, 33, sti, 0, 3500)) / 1000.0
		# Keep clean halo right around the crescent moon
		if Vector2(sx - moon_pos.x, sy - moon_pos.y).length() < 1.55:
			continue
		var st_m := MeshInstance3D.new()
		st_m.name = "Star_%02d" % sti
		st_m.mesh = star_mesh
		st_m.material_override = star_mat
		st_m.position = Vector3(sx, sy, sz)
		var sc := 0.55 + float(RealmRng.draw_int_range(camp_seed, sti, RealmRng.STREAM_WG_CALENDAR, 34, sti, 0, 95)) / 100.0
		st_m.scale = Vector3.ONE * sc
		_sky_props_root.add_child(st_m)


# ==============================================================================
# Helpers
# ==============================================================================

static func _pick_pal(pal: VoxelPalette, group: StringName, idx: int) -> int:
	if not pal.groups.has(group):
		return 1
	var arr: Array = pal.groups[group]
	if arr.is_empty():
		return 1
	return int(arr[posmod(idx, arr.size())])


static func _vox_to_world(v: Vector3) -> Vector3:
	return Vector3(
		(v.x - float(LOT_W / 2)) * VOX_SCALE,
		(v.y - float(GROUND_Y)) * VOX_SCALE,
		(v.z - float(LOT_D / 2)) * VOX_SCALE
	)


static func _std_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _make_strut(a: Vector3, b: Vector3, radius: float, mat: Material, node_name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var diff := b - a
	var length := diff.length()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = maxf(0.001, length)
	cm.radial_segments = 8
	mi.mesh = cm
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	var up := diff.normalized()
	if up.length_squared() > 0.0001:
		var ref_axis := Vector3.FORWARD if absf(up.dot(Vector3.UP)) > 0.99 else Vector3.UP
		var right := ref_axis.cross(up).normalized()
		var fwd := up.cross(right).normalized()
		mi.basis = Basis(right, up, fwd)
	return mi
