class_name StablesFarrierVoxelBuilder
extends Node3D
## Atmospheric Barony-Scale (1/16 m) 3D Medieval Coaching-Inn Courtyard, Half-Timbered Oak
## Royal Stables, Barded Destrier Warhorse, Bay Swift Courser & Glowing Farrier's Forge Builder
## for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Cobblestone coaching-inn courtyard apron, packed earth stable lane, golden straw litter,
##     stone drainage gutter & low fieldstone courtyard boundary wall.
##   - Half-timbered oak royal stables with cream lime-plaster bays, pitched dark slate roof,
##     overhanging hayloft gable with open shutters & pulley hoist, open Dutch stall doors with
##     iron strap hinges, straw bedding, wooden oat-manger & stone water trough.
##   - Articulated Barony-scale Barded Destrier Warhorse wearing matte royal-blue & gold heraldic
##     caparison cloth (STYLE_RULES §3.4: `roughness >= 0.90`, `metallic == 0.0`, `sway == 0.0`),
##     fluted steel chanfron face-plate, crinet & peytral armour, medieval war-saddle, packed
##     buckled leather saddlebags, forged iron horseshoes & stepped stone mounting block.
##   - Articulated sleek bay Swift Courser peering over the adjacent open Dutch stall door.
##   - Glowing Farrier's Forge Bay with burning coal hearth (`OmniLight3D`), blacksmith bellows,
##     banded oak stump & cast-iron horned anvil, glowing red-hot horseshoe gripped in wrought-iron
##     tongs, rounding hammer, steaming wooden quench tub, hanging iron & winter-calkin horseshoes,
##     and saddlebag cargo rack.
##   - 100% deterministic (`RealmRng` only, ZERO raw engine RNG); clean `clear_stables()` teardown
##     leaving 0 leaked orphan nodes.

const VOX_SCALE := 1.0 / 16.0
const LOT_W := 152
const LOT_H := 84
const LOT_D := 136
const GROUND_Y := 8

const DESTRIER_WORLD := Vector3(-1.32, 0.0, 1.02)
const COURSER_WORLD := Vector3(0.40, 0.0, -0.92)
const FORGE_HEARTH_WORLD := Vector3(2.58, 0.82, -0.32)
const ANVIL_WORLD := Vector3(1.82, 0.0, 0.72)
const MOUNTING_BLOCK_WORLD := Vector3(-2.42, 0.0, 1.04)
const CARGO_RACK_WORLD := Vector3(2.42, 0.0, 1.56)

## Curated stables & farrier palette (< 90 entries, STYLE_RULES §3.4 matte non-swaying cloth).
const STABLES_PALETTE := [
	# Courtyard cobblestones, packed earth lane, stone trough, limestone & slate roof
	[&"cobble",         ["#8b8478", "#787268", "#9f978a", "#656058"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"packed_earth",   ["#6b5138", "#5a432d", "#7b5e42", "#4d3825"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"grass_verge",    ["#466a2e", "#395824", "#557d38"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"fieldstone",     ["#7e7b74", "#6b6861", "#928f87", "#595650"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",         ["#b6aea0", "#a29a8c", "#c8c0b2"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"plaster",        ["#ebe0c8", "#ddd0b6", "#f4ebd7", "#cbbda2"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"slate",          ["#3d4754", "#303844", "#4d5968", "#262d36"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"hearth_brick",   ["#6c392c", "#582d22", "#804536", "#45231a"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"hearth_ash",     ["#272524", "#363331", "#1b1918"],            0.0, false, VoxelPalette.Surface.STONE],
	# Timber framing, stable planks, oak beams, golden straw bedding, hay bales & pine silhouettes
	[&"dark_oak",       ["#442b1a", "#352013", "#543622", "#28170d"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"oak_plank",      ["#7c5330", "#694526", "#90633b", "#58391f"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"stall_door",     ["#644124", "#52341c", "#764e2c"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"straw",          ["#dfba52", "#caa23e", "#eed06d", "#b58d30"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"oats_gold",      ["#d4a946", "#e4bc5c", "#bc9234"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"pine_leaf",      ["#2a4d26", "#203d1d", "#365f30"],            0.0, false, VoxelPalette.Surface.LEAF],
	# Water trough, iron hardware, brass trim & matte heraldic cloth (STYLE_RULES §3.4!)
	[&"trough_water",   ["#297296", "#3587ad", "#1f5c7a"],            0.0, false, VoxelPalette.Surface.GLASS],
	[&"wrought_iron",   ["#2c3038", "#3a404a", "#1f2228"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_sign",     ["#d6a63a", "#ecc254", "#ad8326"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"cloth_royal",    ["#1e3f7a", "#285094", "#152f5e"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"cloth_gold",     ["#cfa036", "#e2b54c", "#a87e24"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"leather_tack",   ["#5e331a", "#723f22", "#472512"],            0.0, false, VoxelPalette.Surface.WOOD],
	# Small light-bearing cores ONLY (farrier forge coals, flames & stable lantern!)
	[&"ember_core",     ["#ff4e12", "#ff7c1e", "#ffae2c"],            0.0, true,  VoxelPalette.Surface.STONE],
	[&"flame_core",     ["#ffd04a", "#fff098", "#ff841a"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"lantern_core",   ["#ffe48c", "#ffbc46"],                       0.0, true,  VoxelPalette.Surface.GLASS],
]

var stables_seed: int = 89048904
var is_built: bool = false
var elapsed_s: float = 0.0
var forge_lit: bool = true

var _use_voxel_shaders: bool = false
var _voxel_mat: Material = null
var _voxel_glow_mat: Material = null

var _arch_root: Node3D = null
var _horses_root: Node3D = null
var _forge_props_root: Node3D = null
var _vfx_root: Node3D = null
var _lights_root: Node3D = null

var _destrier_rig: Node3D = null
var _destrier_head_pivot: Node3D = null
var _courser_rig: Node3D = null
var _courser_head_pivot: Node3D = null
var _hot_horseshoe_mesh: MeshInstance3D = null

var _forge_light_main: OmniLight3D = null
var _forge_light_anvil: OmniLight3D = null
var _lantern_light: OmniLight3D = null
var _spark_entries: Array[Dictionary] = []
var _steam_entries: Array[Dictionary] = []
var _flame_tongues: Array[MeshInstance3D] = []


func build_stables(p_seed: int = 89048904, config: Dictionary = {}) -> Dictionary:
	clear_stables()
	stables_seed = p_seed
	elapsed_s = 0.0
	forge_lit = bool(config.get("forge_lit", true))
	_use_voxel_shaders = bool(config.get("use_voxel_shaders", false))

	_prepare_voxel_materials()

	_arch_root = Node3D.new()
	_arch_root.name = "StablesArchitectureRoot"
	add_child(_arch_root)

	_horses_root = Node3D.new()
	_horses_root.name = "StablesHorsesRoot"
	add_child(_horses_root)

	_forge_props_root = Node3D.new()
	_forge_props_root.name = "FarrierForgePropsRoot"
	add_child(_forge_props_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "ForgeSparksSteamRoot"
	add_child(_vfx_root)

	_lights_root = Node3D.new()
	_lights_root.name = "StablesLightsRoot"
	add_child(_lights_root)

	var vox_stats := _build_voxel_courtyard_and_stables()
	_build_barded_destrier_warhorse()
	_build_bay_swift_courser()
	_build_farrier_anvil_tongs_and_rack()
	_build_mounting_block_lance_and_cargo_rack()
	_build_forge_lights_and_vfx()

	is_built = true
	return {
		"ok": true,
		"seed": stables_seed,
		"voxel_chunks": int(vox_stats["chunks"]),
		"horses_built": 2,
		"spark_count": _spark_entries.size(),
		"steam_count": _steam_entries.size(),
		"light_count": _lights_root.get_child_count(),
		"total_nodes": count_subtree_nodes(),
		"destrier_pos": DESTRIER_WORLD,
		"courser_pos": COURSER_WORLD,
		"anvil_pos": ANVIL_WORLD,
	}


func clear_stables() -> void:
	_spark_entries.clear()
	_steam_entries.clear()
	_flame_tongues.clear()
	_destrier_rig = null
	_destrier_head_pivot = null
	_courser_rig = null
	_courser_head_pivot = null
	_hot_horseshoe_mesh = null
	_forge_light_main = null
	_forge_light_anvil = null
	_lantern_light = null
	_arch_root = null
	_horses_root = null
	_forge_props_root = null
	_vfx_root = null
	_lights_root = null
	_voxel_mat = null
	_voxel_glow_mat = null

	var children := get_children()
	for ch: Node in children:
		remove_child(ch)
		ch.free()
	is_built = false


func step_stables(delta: float) -> void:
	if not is_built or delta <= 0.0 or not is_finite(delta):
		return
	elapsed_s += delta
	var t := elapsed_s

	# Warm deterministic farrier forge fire flicker (sum of sines, ZERO raw RNG)
	if is_instance_valid(_forge_light_main):
		var flk := 1.0 + 0.10 * sin(t * 8.1) + 0.05 * cos(t * 15.3 + 0.7)
		_forge_light_main.light_energy = (5.2 * flk) if forge_lit else 0.0
	if is_instance_valid(_forge_light_anvil):
		var glow := 1.0 + 0.08 * sin(t * 5.2 + 1.4)
		_forge_light_anvil.light_energy = (1.75 * glow) if forge_lit else 0.0
	if is_instance_valid(_lantern_light):
		_lantern_light.light_energy = 1.65 + 0.05 * sin(t * 4.8)

	# Subtle idle warhorse & courser head nod
	if is_instance_valid(_destrier_head_pivot):
		_destrier_head_pivot.rotation.x = 0.06 * sin(t * 1.4)
	if is_instance_valid(_courser_head_pivot):
		_courser_head_pivot.rotation.y = 0.14 * sin(t * 1.1 + 0.8)

	for fi in _flame_tongues.size():
		var fm: MeshInstance3D = _flame_tongues[fi]
		if is_instance_valid(fm):
			fm.visible = forge_lit
			var sy := 0.88 + 0.20 * sin(t * (9.2 + float(fi) * 1.6) + float(fi))
			fm.scale = Vector3(1.0, sy, 1.0)

	# Rising glowing forge coal sparks
	for sp: Dictionary in _spark_entries:
		var node: MeshInstance3D = sp["node"]
		if not is_instance_valid(node):
			continue
		node.visible = forge_lit
		var cyc := fposmod(t * float(sp["speed"]) + float(sp["phase"]), 1.0)
		var base: Vector3 = sp["base_pos"]
		var ang := t * 2.2 + float(sp["phase"]) * TAU
		var rad := float(sp["radius"]) * (0.4 + cyc * 1.3)
		node.position = Vector3(
			base.x + cos(ang) * rad,
			base.y + cyc * 1.55,
			base.z + sin(ang) * rad
		)
		var sc := maxf(0.18, 1.0 - cyc * 0.72)
		node.scale = Vector3.ONE * sc

	# Quench-tub steam wisps rising beside anvil
	for st_e: Dictionary in _steam_entries:
		var snode: MeshInstance3D = st_e["node"]
		if not is_instance_valid(snode):
			continue
		snode.visible = forge_lit
		var cyc := fposmod(t * float(st_e["speed"]) + float(st_e["phase"]), 1.0)
		var sbase: Vector3 = st_e["base_pos"]
		snode.position = Vector3(
			sbase.x + sin(t * 1.4 + float(st_e["phase"]) * 5.0) * 0.08,
			sbase.y + cyc * 0.95,
			sbase.z + cos(t * 1.2 + float(st_e["phase"]) * 4.0) * 0.07
		)
		var puff := 0.55 + cyc * 1.1
		snode.scale = Vector3(puff, puff * 0.85, puff)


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
		sm.set_shader_parameter(&"sky_floor", 0.34)
		_voxel_mat = sm
	else:
		var std := StandardMaterial3D.new()
		std.vertex_color_use_as_albedo = true
		std.roughness = 0.86
		std.metallic = 0.04
		_voxel_mat = std

	if _use_voxel_shaders and ResourceLoader.exists("res://shaders/voxel_glow.gdshader"):
		var gm := ShaderMaterial.new()
		gm.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader")
		gm.set_shader_parameter(&"energy", 2.4)
		_voxel_glow_mat = gm
	else:
		var gstd := StandardMaterial3D.new()
		gstd.vertex_color_use_as_albedo = true
		gstd.emission_enabled = true
		gstd.emission = Color("#ff8828")
		gstd.emission_energy_multiplier = 2.8
		gstd.roughness = 0.42
		_voxel_glow_mat = gstd


# ==============================================================================
# 1. Voxel Courtyard, Half-Timbered Oak Royal Stables, Hayloft & Forge Bay
# ==============================================================================

func _build_voxel_courtyard_and_stables() -> Dictionary:
	var pal := VoxelPalette.new(&"empty")
	for row: Array in STABLES_PALETTE:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))

	var vol := VoxelVolume.new()
	vol.create(Vector3i(LOT_W, LOT_H, LOT_D))
	pal.apply_to(vol)

	var cx := LOT_W / 2
	var cz := LOT_D / 2

	# 1. Grounded courtyard slab (y = 0..GROUND_Y-1) with cobblestones, packed earth lane & grass verge
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(LOT_W - 1, GROUND_Y - 3, LOT_D - 1), _pick_pal(pal, &"packed_earth", 0))
	for z in LOT_D:
		for x in LOT_W:
			var h := RealmRng.draw_int_range(stables_seed, x * 277 + z * 911, RealmRng.STREAM_CNT_BUILDING_PLAN, 11, 0, 0, 99)
			var mat_id: int
			if z < cz - 28 or x < 10 or x > LOT_W - 11:
				mat_id = _pick_pal(pal, &"grass_verge" if (h % 3 != 0) else &"packed_earth", h)
			elif z >= cz - 14 and z <= cz + 38 and x >= cx - 48 and x <= cx + 46:
				# Crisp laid cobblestone coaching-inn apron with mortar seams
				if (x % 4 == 0 and (z / 3) % 2 == 0) or z % 3 == 0:
					mat_id = _pick_pal(pal, &"packed_earth" if (h % 4 == 0) else &"cobble", h)
				else:
					mat_id = _pick_pal(pal, &"cobble", h)
			else:
				mat_id = _pick_pal(pal, &"packed_earth", h)
			for y in range(GROUND_Y - 2, GROUND_Y):
				vol.set_voxel(x, y, z, mat_id)

			# Golden straw wisps scattered outside the stall doors
			if z >= cz - 24 and z <= cz - 6 and x >= cx - 34 and x <= cx + 18 and h >= 92:
				vol.set_voxel(x, GROUND_Y, z, _pick_pal(pal, &"straw", h))

	# 2. Half-Timbered Oak Royal Stables (rear-left to center: x = cx - 44 .. cx + 18, z = cz - 46 .. cz - 14)
	_stamp_half_timbered_stables(vol, pal, cx - 44, cz - 46, 62, 32)

	# 3. Carved Stone Water Trough brimming with cool water beside stable entrance
	_stamp_stone_water_trough(vol, pal, cx - 35, cz - 6)

	# 4. Open Timber-Framed Farrier's Forge Bay on Right Courtyard Flank (x = cx + 22 .. cx + 56, z = cz - 28 .. cz + 8)
	_stamp_farrier_forge_bay(vol, pal, cx + 24, cz - 24)

	# 5. Low Fieldstone Courtyard Wall & Hedgerow Pines Framing Background
	_stamp_courtyard_wall_and_trees(vol, pal, cx, cz)

	vol.bake_sky()

	var offset := Vector3(-float(cx), -float(GROUND_Y), -float(cz))
	var chunks := vol.build_chunks(64, VOX_SCALE, offset, false)
	var mesh_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.name = "StablesVoxelChunk_%d" % mesh_count
			mi.mesh = m
			for si in m.get_surface_count():
				var sname := m.surface_get_name(si)
				mi.set_surface_override_material(si, _voxel_glow_mat if sname == "glow" else _voxel_mat)
			_arch_root.add_child(mi)
			mesh_count += 1

	return {"chunks": mesh_count}


func _stamp_half_timbered_stables(vol: VoxelVolume, pal: VoxelPalette, x0: int, z0: int, w: int, d: int) -> void:
	var x1 := x0 + w
	var z1 := z0 + d
	var wall_h := 28
	var mid_x := (x0 + x1) / 2

	# Stone foundation plinth
	vol.fill_box(Vector3i(x0, GROUND_Y, z0), Vector3i(x1, GROUND_Y + 3, z0 + 2), _pick_pal(pal, &"fieldstone", 0))
	vol.fill_box(Vector3i(x0, GROUND_Y, z0), Vector3i(x0 + 2, GROUND_Y + 3, z1), _pick_pal(pal, &"fieldstone", 1))
	vol.fill_box(Vector3i(x1 - 2, GROUND_Y, z0), Vector3i(x1, GROUND_Y + 3, z1), _pick_pal(pal, &"fieldstone", 2))

	# Deep golden straw bedding floor inside both stall bays
	for z in range(z0 + 3, z1 - 1):
		for x in range(x0 + 3, x1 - 2):
			var h := RealmRng.draw_int_range(stables_seed, x * 41 + z * 97, RealmRng.STREAM_CNT_INTERIOR, 5, 0, 0, 9)
			vol.set_voxel(x, GROUND_Y, z, _pick_pal(pal, &"straw", h))
			if h >= 7:
				vol.set_voxel(x, GROUND_Y + 1, z, _pick_pal(pal, &"straw", h + 1))

	# Rear & side walls: lime plaster panels framed by chunky dark-oak posts & beams
	vol.fill_box(Vector3i(x0 + 1, GROUND_Y + 4, z0), Vector3i(x1 - 1, GROUND_Y + wall_h, z0 + 1), _pick_pal(pal, &"plaster", 0))
	vol.fill_box(Vector3i(x0, GROUND_Y + 4, z0), Vector3i(x0 + 1, GROUND_Y + wall_h, z1), _pick_pal(pal, &"plaster", 1))
	vol.fill_box(Vector3i(x1 - 1, GROUND_Y + 4, z0), Vector3i(x1, GROUND_Y + wall_h, z1), _pick_pal(pal, &"plaster", 2))

	# Interior timber stall divider partition between left stall & right (Courser) stall
	vol.fill_box(Vector3i(mid_x - 1, GROUND_Y, z0 + 2), Vector3i(mid_x + 1, GROUND_Y + 16, z1 - 2), _pick_pal(pal, &"oak_plank", 1))
	vol.fill_box(Vector3i(mid_x - 1, GROUND_Y + 16, z0 + 2), Vector3i(mid_x + 1, GROUND_Y + 17, z1 - 2), _pick_pal(pal, &"dark_oak", 0))

	# Front facade timber framing posts & eaves lintel (leaving two wide Dutch stall openings!)
	var posts_x: Array[int] = [x0, x0 + 1, mid_x - 1, mid_x, x1 - 1, x1]
	for px: int in posts_x:
		vol.fill_box(Vector3i(px, GROUND_Y, z1 - 1), Vector3i(px, GROUND_Y + wall_h + 2, z1), _pick_pal(pal, &"dark_oak", px))
	# Horizontal sill & eaves beams
	vol.fill_box(Vector3i(x0, GROUND_Y + wall_h - 1, z1 - 2), Vector3i(x1, GROUND_Y + wall_h + 1, z1 + 1), _pick_pal(pal, &"dark_oak", 2))
	vol.fill_box(Vector3i(x0, GROUND_Y + 14, z0), Vector3i(x1, GROUND_Y + 15, z0 + 1), _pick_pal(pal, &"dark_oak", 1))
	# Diagonal timber braces along upper facade & side walls
	for i in range(0, 7):
		vol.fill_box(Vector3i(x0 + 2 + i, GROUND_Y + wall_h - 8 + i, z1 - 1), Vector3i(x0 + 3 + i, GROUND_Y + wall_h - 7 + i, z1), _pick_pal(pal, &"dark_oak", i))
		vol.fill_box(Vector3i(x1 - 3 - i, GROUND_Y + wall_h - 8 + i, z1 - 1), Vector3i(x1 - 2 - i, GROUND_Y + wall_h - 7 + i, z1), _pick_pal(pal, &"dark_oak", i))
		vol.fill_box(Vector3i(mid_x + 1 + i, GROUND_Y + wall_h - 8 + i, z1 - 1), Vector3i(mid_x + 2 + i, GROUND_Y + wall_h - 7 + i, z1), _pick_pal(pal, &"dark_oak", i))

	# Left Stall: Open Dutch Stall Door swung wide open + wooden oat-manger brimming with oats!
	vol.fill_box(Vector3i(x0 + 3, GROUND_Y + 1, z1 - 1), Vector3i(x0 + 12, GROUND_Y + 12, z1), _pick_pal(pal, &"stall_door", 0))
	vol.fill_box(Vector3i(x0 + 3, GROUND_Y + 4, z1), Vector3i(x0 + 12, GROUND_Y + 4, z1), _pick_pal(pal, &"wrought_iron", 0))
	vol.fill_box(Vector3i(x0 + 3, GROUND_Y + 10, z1), Vector3i(x0 + 12, GROUND_Y + 10, z1), _pick_pal(pal, &"wrought_iron", 1))

	# Right Stall (Bay Courser stall!): Lower Dutch half-door closed with upper half wide open so Courser peeks out!
	vol.fill_box(Vector3i(mid_x + 2, GROUND_Y + 1, z1 - 1), Vector3i(x1 - 3, GROUND_Y + 12, z1), _pick_pal(pal, &"stall_door", 1))
	vol.fill_box(Vector3i(mid_x + 2, GROUND_Y + 12, z1 - 1), Vector3i(x1 - 3, GROUND_Y + 12, z1), _pick_pal(pal, &"dark_oak", 0))
	vol.fill_box(Vector3i(mid_x + 2, GROUND_Y + 5, z1), Vector3i(mid_x + 11, GROUND_Y + 5, z1), _pick_pal(pal, &"wrought_iron", 0))
	vol.fill_box(Vector3i(mid_x + 2, GROUND_Y + 10, z1), Vector3i(mid_x + 11, GROUND_Y + 10, z1), _pick_pal(pal, &"wrought_iron", 1))
	# Wooden oat-manger along right stall inner wall brimming with golden oats!
	vol.fill_box(Vector3i(mid_x + 4, GROUND_Y + 6, z1 - 5), Vector3i(mid_x + 15, GROUND_Y + 9, z1 - 2), _pick_pal(pal, &"oak_plank", 2))
	vol.fill_box(Vector3i(mid_x + 5, GROUND_Y + 9, z1 - 4), Vector3i(mid_x + 14, GROUND_Y + 10, z1 - 3), _pick_pal(pal, &"oats_gold", 0))

	# Pitched Dark Slate Roof with Deep Overhanging Eaves!
	var roof_base_y := GROUND_Y + wall_h + 1
	var half_d := (d + 8) / 2
	var roof_cz := (z0 + z1) / 2
	for step in range(0, half_d + 2):
		var ry := roof_base_y + step
		if ry >= LOT_H - 2:
			break
		var za := roof_cz - half_d + step
		var zb := roof_cz + half_d - step
		for x in range(x0 - 3, x1 + 4):
			var sh := (x + step) % 4
			if za >= 0 and za < LOT_D:
				vol.set_voxel(x, ry, za, _pick_pal(pal, &"slate", sh))
				if ry - 1 >= roof_base_y:
					vol.set_voxel(x, ry - 1, za, _pick_pal(pal, &"dark_oak", sh))
			if zb >= 0 and zb < LOT_D:
				vol.set_voxel(x, ry, zb, _pick_pal(pal, &"slate", sh + 1))
				if ry - 1 >= roof_base_y:
					vol.set_voxel(x, ry - 1, zb, _pick_pal(pal, &"dark_oak", sh))
		# Gable end plaster infill triangles on x0 & x1
		if za + 1 <= zb - 1:
			vol.fill_box(Vector3i(x0, ry, za + 1), Vector3i(x0 + 1, ry, zb - 1), _pick_pal(pal, &"plaster", step))
			vol.fill_box(Vector3i(x1 - 1, ry, za + 1), Vector3i(x1, ry, zb - 1), _pick_pal(pal, &"plaster", step + 1))
	# Oak roof ridge beam
	var ridge_y := mini(LOT_H - 2, roof_base_y + half_d)
	vol.fill_box(Vector3i(x0 - 3, ridge_y, roof_cz - 1), Vector3i(x1 + 3, ridge_y + 1, roof_cz + 1), _pick_pal(pal, &"dark_oak", 0))

	# Prominent Front Hayloft Gable Dormer with Open Shutters, Bulging Golden Hay & Pulley Beam!
	var gx0 := mid_x - 10
	var gx1 := mid_x + 10
	var gy0 := roof_base_y
	var gz_front := z1 + 3
	vol.fill_box(Vector3i(gx0, gy0, z1 - 4), Vector3i(gx1, gy0 + 14, gz_front), _pick_pal(pal, &"plaster", 0))
	# Dark oak framing on hayloft dormer
	vol.fill_box(Vector3i(gx0, gy0, gz_front), Vector3i(gx0 + 1, gy0 + 14, gz_front), _pick_pal(pal, &"dark_oak", 0))
	vol.fill_box(Vector3i(gx1 - 1, gy0, gz_front), Vector3i(gx1, gy0 + 14, gz_front), _pick_pal(pal, &"dark_oak", 0))
	vol.fill_box(Vector3i(gx0, gy0, gz_front), Vector3i(gx1, gy0 + 1, gz_front), _pick_pal(pal, &"dark_oak", 1))
	# Open hayloft door cutout packed with stacked golden hay bales
	vol.fill_box(Vector3i(mid_x - 5, gy0 + 2, gz_front - 3), Vector3i(mid_x + 5, gy0 + 11, gz_front), 0)
	vol.fill_box(Vector3i(mid_x - 4, gy0 + 2, gz_front - 3), Vector3i(mid_x + 4, gy0 + 7, gz_front - 1), _pick_pal(pal, &"straw", 0))
	vol.fill_box(Vector3i(mid_x - 2, gy0 + 7, gz_front - 3), Vector3i(mid_x + 3, gy0 + 9, gz_front - 1), _pick_pal(pal, &"straw", 2))
	# Open wooden hayloft shutters flanking the hay door
	vol.fill_box(Vector3i(mid_x - 9, gy0 + 2, gz_front + 1), Vector3i(mid_x - 6, gy0 + 11, gz_front + 1), _pick_pal(pal, &"stall_door", 0))
	vol.fill_box(Vector3i(mid_x + 6, gy0 + 2, gz_front + 1), Vector3i(mid_x + 9, gy0 + 11, gz_front + 1), _pick_pal(pal, &"stall_door", 1))
	# Pitched slate gable hood over hayloft + projecting oak pulley beam
	for gs in range(0, 12):
		var gry := gy0 + 12 + gs
		if gry >= LOT_H - 2:
			break
		vol.fill_box(Vector3i(gx0 - 2 + gs, gry, z1 - 6), Vector3i(gx0 - 1 + gs, gry, gz_front + 3), _pick_pal(pal, &"slate", gs))
		vol.fill_box(Vector3i(gx1 + 1 - gs, gry, z1 - 6), Vector3i(gx1 + 2 - gs, gry, gz_front + 3), _pick_pal(pal, &"slate", gs + 1))
	var pulley_y := mini(LOT_H - 3, gy0 + 20)
	vol.fill_box(Vector3i(mid_x - 1, pulley_y, gz_front), Vector3i(mid_x + 1, pulley_y + 1, gz_front + 9), _pick_pal(pal, &"dark_oak", 2))

	# Hanging wrought-iron stable lantern & royal gilded horseshoe sign on central post
	vol.fill_box(Vector3i(mid_x, GROUND_Y + 21, z1 + 1), Vector3i(mid_x, GROUND_Y + 22, z1 + 6), _pick_pal(pal, &"wrought_iron", 0))
	vol.fill_box(Vector3i(mid_x - 1, GROUND_Y + 18, z1 + 4), Vector3i(mid_x + 1, GROUND_Y + 20, z1 + 6), _pick_pal(pal, &"lantern_core", 0))
	vol.fill_box(Vector3i(mid_x - 1, GROUND_Y + 21, z1 + 4), Vector3i(mid_x + 1, GROUND_Y + 21, z1 + 6), _pick_pal(pal, &"wrought_iron", 1))
	# Gilded heraldic stable sign hanging to left of central post
	vol.fill_box(Vector3i(mid_x - 10, GROUND_Y + 23, z1 + 2), Vector3i(mid_x - 3, GROUND_Y + 23, z1 + 2), _pick_pal(pal, &"wrought_iron", 0))
	vol.fill_box(Vector3i(mid_x - 9, GROUND_Y + 17, z1 + 2), Vector3i(mid_x - 4, GROUND_Y + 22, z1 + 2), _pick_pal(pal, &"cloth_royal", 0))
	vol.fill_box(Vector3i(mid_x - 8, GROUND_Y + 18, z1 + 3), Vector3i(mid_x - 5, GROUND_Y + 21, z1 + 3), _pick_pal(pal, &"brass_sign", 0))


func _stamp_stone_water_trough(vol: VoxelVolume, pal: VoxelPalette, tx: int, tz: int) -> void:
	# Chunky carved limestone water trough (18 x 7 x 9 vox) brimming with shimmering water
	vol.fill_box(Vector3i(tx, GROUND_Y, tz), Vector3i(tx + 17, GROUND_Y + 6, tz + 8), _pick_pal(pal, &"ashlar", 0))
	vol.fill_box(Vector3i(tx + 2, GROUND_Y + 2, tz + 2), Vector3i(tx + 15, GROUND_Y + 6, tz + 6), 0)
	vol.fill_box(Vector3i(tx + 2, GROUND_Y + 2, tz + 2), Vector3i(tx + 15, GROUND_Y + 5, tz + 6), _pick_pal(pal, &"trough_water", 1))


func _stamp_farrier_forge_bay(vol: VoxelVolume, pal: VoxelPalette, fx: int, fz: int) -> void:
	# Open-sided timber-posted Farrier's Forge Bay on right side of courtyard!
	var fw := 30
	var fd := 26
	var fh := 25

	# Flagstone forge hearth floor apron
	vol.fill_box(Vector3i(fx - 4, GROUND_Y - 1, fz - 2), Vector3i(fx + fw + 2, GROUND_Y - 1, fz + fd + 6), _pick_pal(pal, &"fieldstone", 1))

	# 4 heavy oak support posts & roof beams
	for px: int in [fx, fx + fw]:
		for pz: int in [fz, fz + fd]:
			vol.fill_box(Vector3i(px, GROUND_Y, pz), Vector3i(px + 2, GROUND_Y + fh, pz + 2), _pick_pal(pal, &"dark_oak", px + pz))
	vol.fill_box(Vector3i(fx, GROUND_Y + fh - 1, fz), Vector3i(fx + fw + 2, GROUND_Y + fh + 1, fz + 2), _pick_pal(pal, &"dark_oak", 0))
	vol.fill_box(Vector3i(fx, GROUND_Y + fh - 1, fz + fd), Vector3i(fx + fw + 2, GROUND_Y + fh + 1, fz + fd + 2), _pick_pal(pal, &"dark_oak", 1))

	# Sloped slate forge awning roof
	for rz in range(-2, fd + 5):
		var ry := GROUND_Y + fh + 1 + (fd + 5 - rz) / 4
		if ry < LOT_H - 1:
			vol.fill_box(Vector3i(fx - 2, ry, fz + rz), Vector3i(fx + fw + 4, ry, fz + rz), _pick_pal(pal, &"slate", rz))

	# Brick & fieldstone Coal Forge Hearth + Chimney Hood (rear-center of forge bay)
	var hx0 := fx + 9
	var hx1 := fx + 25
	var hz0 := fz + 2
	var hz1 := fz + 15
	vol.fill_box(Vector3i(hx0, GROUND_Y, hz0), Vector3i(hx1, GROUND_Y + 10, hz1), _pick_pal(pal, &"hearth_brick", 0))
	vol.fill_box(Vector3i(hx0 + 2, GROUND_Y + 9, hz0 + 2), Vector3i(hx1 - 2, GROUND_Y + 11, hz1 - 2), _pick_pal(pal, &"hearth_ash", 0))
	if forge_lit:
		vol.fill_box(Vector3i(hx0 + 4, GROUND_Y + 10, hz0 + 4), Vector3i(hx1 - 4, GROUND_Y + 12, hz1 - 4), _pick_pal(pal, &"ember_core", 0))
		vol.fill_box(Vector3i(hx0 + 6, GROUND_Y + 12, hz0 + 6), Vector3i(hx1 - 6, GROUND_Y + 14, hz1 - 6), _pick_pal(pal, &"flame_core", 0))

	# Tapered brick chimney hood rising cleanly above forge roof!
	vol.fill_box(Vector3i(hx0 + 1, GROUND_Y + 10, hz0), Vector3i(hx1 - 1, GROUND_Y + 24, hz0 + 3), _pick_pal(pal, &"hearth_brick", 1))
	for ch_s in range(0, 12):
		var cy := GROUND_Y + 20 + ch_s
		var inset := mini(4, ch_s / 3)
		if cy < LOT_H - 2:
			vol.fill_box(Vector3i(hx0 + 1 + inset, cy, hz0 + 1), Vector3i(hx1 - 1 - inset, cy, hz1 - 2 - inset), _pick_pal(pal, &"hearth_brick", ch_s))
	vol.fill_box(Vector3i(hx0 + 5, GROUND_Y + 32, hz0 + 2), Vector3i(hx1 - 5, mini(LOT_H - 2, GROUND_Y + 42), hz0 + 9), _pick_pal(pal, &"hearth_brick", 2))

	# Oak blacksmith bellows mounted beside hearth
	vol.fill_box(Vector3i(hx1 + 1, GROUND_Y + 9, hz0 + 4), Vector3i(hx1 + 6, GROUND_Y + 12, hz0 + 10), _pick_pal(pal, &"leather_tack", 0))
	vol.fill_box(Vector3i(hx1 + 1, GROUND_Y + 12, hz0 + 4), Vector3i(hx1 + 6, GROUND_Y + 13, hz0 + 10), _pick_pal(pal, &"oak_plank", 0))


func _stamp_courtyard_wall_and_trees(vol: VoxelVolume, pal: VoxelPalette, cx: int, cz: int) -> void:
	# Low fieldstone courtyard wall along right-rear & left border
	vol.fill_box(Vector3i(cx + 18, GROUND_Y, cz - 36), Vector3i(LOT_W - 8, GROUND_Y + 9, cz - 33), _pick_pal(pal, &"fieldstone", 0))
	vol.fill_box(Vector3i(cx + 18, GROUND_Y + 10, cz - 36), Vector3i(LOT_W - 8, GROUND_Y + 10, cz - 33), _pick_pal(pal, &"ashlar", 1))
	vol.fill_box(Vector3i(8, GROUND_Y, cz - 14), Vector3i(12, GROUND_Y + 9, cz + 38), _pick_pal(pal, &"fieldstone", 2))

	# Sunlit background pines framing rear sky
	var tree_spots := [
		[cx - 58, cz - 44, 48],
		[cx - 48, cz - 54, 54],
		[cx + 30, cz - 52, 52],
		[cx + 48, cz - 46, 56],
		[cx + 62, cz - 36, 46],
	]
	for ti in tree_spots.size():
		var ts: Array = tree_spots[ti]
		var tx := int(ts[0])
		var tz := int(ts[1])
		var th := int(ts[2])
		vol.fill_box(Vector3i(tx - 1, GROUND_Y, tz - 1), Vector3i(tx + 1, mini(LOT_H - 4, GROUND_Y + th - 8), tz + 1), _pick_pal(pal, &"dark_oak", ti))
		for ly in range(12, th):
			var y := GROUND_Y + ly
			if y >= LOT_H - 1:
				break
			var rad := maxi(1, int(float(th - ly) * 0.28))
			for dz in range(-rad, rad + 1):
				for dx in range(-rad, rad + 1):
					if dx * dx + dz * dz <= rad * rad + 1:
						var vx := tx + dx
						var vz := tz + dz
						if vx >= 0 and vx < LOT_W and vz >= 0 and vz < LOT_D:
							vol.set_voxel(vx, y, vz, _pick_pal(pal, &"pine_leaf", dx + dz + ly))


# ==============================================================================
# 2. Articulated Barony-Scale Barded Destrier Warhorse (Hero Centerpiece!)
# ==============================================================================

func _build_barded_destrier_warhorse() -> void:
	_destrier_rig = Node3D.new()
	_destrier_rig.name = "BardedDestrierWarhorse"
	_destrier_rig.position = DESTRIER_WORLD
	_destrier_rig.rotation.y = deg_to_rad(64.0)   # Heroic 3/4 side-profile displaying full caparison, chanfron & saddlebags!
	_horses_root.add_child(_destrier_rig)

	var mat_coat := _solid_mat(Color("#8c929c"), 0.80, 0.04)          # Dapple iron-grey warhorse coat
	var mat_mane := _solid_mat(Color("#252326"), 0.90, 0.02)          # Charcoal mane & tail
	var mat_eye := _solid_mat(Color("#121010"), 0.18, 0.10)
	var mat_hoof := _solid_mat(Color("#24201e"), 0.72, 0.08)
	var mat_shoe := _solid_mat(Color("#ced8e4"), 0.28, 0.88)          # Gleaming forged iron horseshoes!
	var mat_cap_blue := _solid_mat(Color("#1b3c7a"), 0.93, 0.0)       # Matte royal blue caparison (STYLE_RULES §3.4!)
	var mat_cap_gold := _solid_mat(Color("#dbb03e"), 0.90, 0.0)       # Matte gold heraldic trim cloth
	var mat_cap_crimson := _solid_mat(Color("#8c2228"), 0.92, 0.0)    # Matte tournament crest plume accent
	var mat_plate := _solid_mat(Color("#c6d2e0"), 0.22, 0.90)         # Fluted polished steel chanfron & crinet!
	var mat_brass := _solid_mat(Color("#e8ba48"), 0.28, 0.86)         # Brass boss & stirrups
	var mat_leather := _solid_mat(Color("#5e3218"), 0.76, 0.06)       # Oiled war-saddle & saddlebags
	var mat_bag_buckle := _solid_mat(Color("#e0b240"), 0.30, 0.82)

	# Muscular barrel torso & croup
	_add_box(_destrier_rig, "Torso", Vector3(0.0, 1.18, 0.0), Vector3(0.60, 0.60, 1.38), mat_coat)
	_add_box(_destrier_rig, "Chest", Vector3(0.0, 1.20, 0.62), Vector3(0.62, 0.56, 0.34), mat_coat)
	_add_box(_destrier_rig, "Croup", Vector3(0.0, 1.22, -0.58), Vector3(0.62, 0.56, 0.38), mat_coat)

	# Royal Blue & Gold Caparison Cloth Drape (forequarters + hindquarters + gold heraldic border & diamond crests)
	_add_box(_destrier_rig, "CaparisonRear", Vector3(0.0, 0.95, -0.44), Vector3(0.66, 0.78, 0.76), mat_cap_blue)
	_add_box(_destrier_rig, "CaparisonFront", Vector3(0.0, 0.97, 0.50), Vector3(0.66, 0.74, 0.62), mat_cap_blue)
	_add_box(_destrier_rig, "CaparisonGoldTrimL", Vector3(-0.335, 0.61, 0.02), Vector3(0.025, 0.095, 1.56), mat_cap_gold)
	_add_box(_destrier_rig, "CaparisonGoldTrimR", Vector3(0.335, 0.61, 0.02), Vector3(0.025, 0.095, 1.56), mat_cap_gold)
	_add_box(_destrier_rig, "CaparisonGoldCrestL", Vector3(-0.338, 0.97, -0.44), Vector3(0.025, 0.24, 0.24), mat_cap_gold, Vector3(45.0, 0.0, 0.0))
	_add_box(_destrier_rig, "CaparisonGoldCrestR", Vector3(0.338, 0.97, -0.44), Vector3(0.025, 0.24, 0.24), mat_cap_gold, Vector3(45.0, 0.0, 0.0))
	_add_box(_destrier_rig, "CaparisonGoldForeL", Vector3(-0.338, 0.97, 0.48), Vector3(0.025, 0.18, 0.18), mat_cap_gold, Vector3(45.0, 0.0, 0.0))
	_add_box(_destrier_rig, "CaparisonGoldForeR", Vector3(0.338, 0.97, 0.48), Vector3(0.025, 0.18, 0.18), mat_cap_gold, Vector3(45.0, 0.0, 0.0))

	# Fluted Steel Peytral Chest Armour & Brass Medallion
	_add_box(_destrier_rig, "SteelPeytral", Vector3(0.0, 1.12, 0.80), Vector3(0.64, 0.44, 0.14), mat_plate)
	_add_box(_destrier_rig, "PeytralFluteL", Vector3(-0.18, 1.12, 0.88), Vector3(0.05, 0.36, 0.04), mat_plate)
	_add_box(_destrier_rig, "PeytralFluteR", Vector3(0.18, 1.12, 0.88), Vector3(0.05, 0.36, 0.04), mat_plate)
	_add_box(_destrier_rig, "PeytralBoss", Vector3(0.0, 1.14, 0.89), Vector3(0.14, 0.14, 0.05), mat_brass)

	# 4 Articulated Legs with Fetlocks, Hooves & Gleaming Iron Horseshoes!
	var leg_coords := [
		["FL", Vector3(-0.20, 0.0, 0.52), 5.0],
		["FR", Vector3(0.20, 0.0, 0.56), -9.0],
		["BL", Vector3(-0.20, 0.0, -0.54), -5.0],
		["BR", Vector3(0.20, 0.0, -0.52), 6.0],
	]
	for lc: Array in leg_coords:
		var lname := String(lc[0])
		var lpos: Vector3 = lc[1]
		var pitch := float(lc[2])
		var leg := Node3D.new()
		leg.name = "Leg_" + lname
		leg.position = Vector3(lpos.x, 0.92, lpos.z)
		leg.rotation.x = deg_to_rad(pitch)
		_destrier_rig.add_child(leg)
		_add_box(leg, "Upper", Vector3(0.0, -0.22, 0.0), Vector3(0.17, 0.46, 0.19), mat_coat)
		_add_box(leg, "Knee", Vector3(0.0, -0.48, 0.01), Vector3(0.14, 0.14, 0.15), mat_coat)
		_add_box(leg, "Cannon", Vector3(0.0, -0.68, 0.0), Vector3(0.125, 0.32, 0.135), mat_coat)
		_add_box(leg, "Hoof", Vector3(0.0, -0.855, 0.02), Vector3(0.145, 0.105, 0.165), mat_hoof)
		# Crisp metallic iron horseshoe U-rim beneath hoof!
		_add_box(leg, "IronShoe", Vector3(0.0, -0.912, 0.02), Vector3(0.16, 0.036, 0.18), mat_shoe)

	# Flowing Dark Warhorse Tail
	_add_box(_destrier_rig, "TailTop", Vector3(0.0, 1.24, -0.84), Vector3(0.14, 0.22, 0.18), mat_mane, Vector3(26.0, 0.0, 0.0))
	_add_box(_destrier_rig, "TailDrop", Vector3(0.0, 0.88, -0.94), Vector3(0.16, 0.58, 0.14), mat_mane, Vector3(8.0, 0.0, 0.0))

	# Arched Neck, Fluted Steel Crinet & Articulated Head Pivot with Noble Downward Muzzle & Fluted Steel Chanfron!
	_destrier_head_pivot = Node3D.new()
	_destrier_head_pivot.name = "DestrierNeckHeadPivot"
	_destrier_head_pivot.position = Vector3(0.0, 1.38, 0.64)
	_destrier_rig.add_child(_destrier_head_pivot)

	_add_box(_destrier_head_pivot, "Neck", Vector3(0.0, 0.28, 0.18), Vector3(0.30, 0.66, 0.34), mat_coat, Vector3(26.0, 0.0, 0.0))
	# Articulated Steel Crinet Neck Plates overlapping down the arched crest
	for ci in 4:
		_add_box(_destrier_head_pivot, "Crinet_%d" % ci, Vector3(0.0, 0.12 + float(ci) * 0.14, 0.01 + float(ci) * 0.065), Vector3(0.32, 0.11, 0.15), mat_plate, Vector3(24.0, 0.0, 0.0))
	# Sculpted Noble Warhorse Head + Tapered Muzzle + Expressive Dark Eyes + Fluted Steel Chanfron!
	_add_box(_destrier_head_pivot, "HeadCranium", Vector3(0.0, 0.56, 0.36), Vector3(0.24, 0.25, 0.32), mat_coat, Vector3(44.0, 0.0, 0.0))
	_add_box(_destrier_head_pivot, "HeadMuzzle", Vector3(0.0, 0.38, 0.54), Vector3(0.18, 0.19, 0.32), mat_coat, Vector3(48.0, 0.0, 0.0))
	_add_box(_destrier_head_pivot, "EyeL", Vector3(-0.122, 0.56, 0.39), Vector3(0.02, 0.055, 0.055), mat_eye)
	_add_box(_destrier_head_pivot, "EyeR", Vector3(0.122, 0.56, 0.39), Vector3(0.02, 0.055, 0.055), mat_eye)
	_add_box(_destrier_head_pivot, "ChanfronMain", Vector3(0.0, 0.57, 0.44), Vector3(0.23, 0.11, 0.48), mat_plate, Vector3(46.0, 0.0, 0.0))
	_add_box(_destrier_head_pivot, "ChanfronRidge", Vector3(0.0, 0.62, 0.48), Vector3(0.055, 0.065, 0.44), mat_brass, Vector3(46.0, 0.0, 0.0))
	_add_box(_destrier_head_pivot, "EarGuardL", Vector3(-0.085, 0.74, 0.24), Vector3(0.06, 0.17, 0.07), mat_plate, Vector3(-8.0, 0.0, -8.0))
	_add_box(_destrier_head_pivot, "EarGuardR", Vector3(0.085, 0.74, 0.24), Vector3(0.06, 0.17, 0.07), mat_plate, Vector3(-8.0, 0.0, 8.0))
	_add_box(_destrier_head_pivot, "PlumeGold", Vector3(0.0, 0.85, 0.22), Vector3(0.08, 0.22, 0.14), mat_cap_gold, Vector3(-22.0, 0.0, 0.0))
	_add_box(_destrier_head_pivot, "PlumeCrimson", Vector3(0.0, 0.89, 0.14), Vector3(0.07, 0.18, 0.12), mat_cap_crimson, Vector3(-34.0, 0.0, 0.0))
	_add_box(_destrier_head_pivot, "BitRingL", Vector3(-0.11, 0.31, 0.56), Vector3(0.03, 0.065, 0.065), mat_brass)
	_add_box(_destrier_head_pivot, "BitRingR", Vector3(0.11, 0.31, 0.56), Vector3(0.03, 0.065, 0.065), mat_brass)
	_add_box(_destrier_head_pivot, "BridleReinsL", Vector3(-0.15, 0.28, 0.24), Vector3(0.028, 0.036, 0.68), mat_leather, Vector3(-12.0, 0.0, 0.0))
	_add_box(_destrier_head_pivot, "BridleReinsR", Vector3(0.15, 0.28, 0.24), Vector3(0.028, 0.036, 0.68), mat_leather, Vector3(-12.0, 0.0, 0.0))

	# High-Cantled Knight War-Saddle, Brass Stirrups & Packed Buckled Saddlebags!
	_add_box(_destrier_rig, "SaddleSeat", Vector3(0.0, 1.52, -0.02), Vector3(0.56, 0.12, 0.56), mat_leather)
	_add_box(_destrier_rig, "SaddlePommel", Vector3(0.0, 1.62, 0.22), Vector3(0.46, 0.18, 0.12), mat_leather)
	_add_box(_destrier_rig, "SaddleCantle", Vector3(0.0, 1.66, -0.26), Vector3(0.52, 0.24, 0.12), mat_leather)
	_add_box(_destrier_rig, "StirrupLeatherL", Vector3(-0.34, 1.18, 0.02), Vector3(0.04, 0.52, 0.05), mat_leather)
	_add_box(_destrier_rig, "StirrupLeatherR", Vector3(0.34, 1.18, 0.02), Vector3(0.04, 0.52, 0.05), mat_leather)
	_add_box(_destrier_rig, "StirrupIronL", Vector3(-0.34, 0.90, 0.02), Vector3(0.06, 0.11, 0.12), mat_brass)
	_add_box(_destrier_rig, "StirrupIronR", Vector3(0.34, 0.90, 0.02), Vector3(0.06, 0.11, 0.12), mat_brass)
	# Twin packed leather saddlebags behind cantle with brass buckles!
	_add_box(_destrier_rig, "SaddlebagL", Vector3(-0.38, 1.24, -0.44), Vector3(0.18, 0.34, 0.34), mat_leather)
	_add_box(_destrier_rig, "SaddlebagR", Vector3(0.38, 1.24, -0.44), Vector3(0.18, 0.34, 0.34), mat_leather)
	_add_box(_destrier_rig, "SaddlebagBuckleL", Vector3(-0.475, 1.24, -0.44), Vector3(0.02, 0.07, 0.09), mat_bag_buckle)
	_add_box(_destrier_rig, "SaddlebagBuckleR", Vector3(0.475, 1.24, -0.44), Vector3(0.02, 0.07, 0.09), mat_bag_buckle)


# ==============================================================================
# 3. Articulated Sleek Bay Swift Courser (Adjacent Open Dutch Stall!)
# ==============================================================================

func _build_bay_swift_courser() -> void:
	_courser_rig = Node3D.new()
	_courser_rig.name = "BaySwiftCourser"
	_courser_rig.position = COURSER_WORLD
	_courser_rig.rotation.y = deg_to_rad(-24.0)   # Graceful 3/4 turn looking out over Dutch stall door toward courtyard!
	_horses_root.add_child(_courser_rig)

	var mat_bay := _solid_mat(Color("#843c1e"), 0.78, 0.04)           # Rich blood-bay coat
	var mat_points := _solid_mat(Color("#1d1816"), 0.88, 0.02)        # Black mane, ears & lower legs
	var mat_eye := _solid_mat(Color("#120f0e"), 0.16, 0.10)
	var mat_blaze := _solid_mat(Color("#f4ecde"), 0.86, 0.02)         # Crisp white forehead blaze
	var mat_leather := _solid_mat(Color("#542d16"), 0.78, 0.06)
	var mat_cloth_green := _solid_mat(Color("#245e3c"), 0.92, 0.0)    # Matte courier blanket (STYLE_RULES §3.4)
	var mat_gold := _solid_mat(Color("#d8aa3c"), 0.90, 0.0)
	var mat_brass := _solid_mat(Color("#e8b848"), 0.30, 0.82)

	# Lean athletic Courser body & limbs inside stall behind lower Dutch door
	_add_box(_courser_rig, "Torso", Vector3(0.0, 1.12, -0.46), Vector3(0.50, 0.52, 1.24), mat_bay)
	_add_box(_courser_rig, "CourierBlanket", Vector3(0.0, 1.16, -0.48), Vector3(0.54, 0.44, 0.62), mat_cloth_green)
	_add_box(_courser_rig, "CourierTrim", Vector3(0.0, 0.96, -0.48), Vector3(0.55, 0.06, 0.64), mat_gold)
	for lx: float in [-0.17, 0.17]:
		for lz: float in [-0.94, 0.02]:
			_add_box(_courser_rig, "Leg_%d_%d" % [int(lx * 100), int(lz * 100)], Vector3(lx, 0.46, lz), Vector3(0.13, 0.90, 0.14), mat_points)

	# Arched Bay Neck & Alert Head Reaching Over the Open Dutch Half-Door!
	_courser_head_pivot = Node3D.new()
	_courser_head_pivot.name = "CourserHeadPivot"
	_courser_head_pivot.position = Vector3(0.0, 1.22, 0.14)
	_courser_rig.add_child(_courser_head_pivot)

	_add_box(_courser_head_pivot, "Neck", Vector3(0.0, 0.24, 0.18), Vector3(0.24, 0.56, 0.28), mat_bay, Vector3(34.0, 0.0, 0.0))
	_add_box(_courser_head_pivot, "Mane", Vector3(0.0, 0.32, 0.05), Vector3(0.09, 0.52, 0.10), mat_points, Vector3(34.0, 0.0, 0.0))
	_add_box(_courser_head_pivot, "HeadCranium", Vector3(0.0, 0.48, 0.36), Vector3(0.21, 0.21, 0.28), mat_bay, Vector3(44.0, 0.0, 0.0))
	_add_box(_courser_head_pivot, "HeadMuzzle", Vector3(0.0, 0.34, 0.52), Vector3(0.15, 0.16, 0.26), mat_bay, Vector3(48.0, 0.0, 0.0))
	_add_box(_courser_head_pivot, "EyeL", Vector3(-0.108, 0.49, 0.39), Vector3(0.02, 0.048, 0.048), mat_eye)
	_add_box(_courser_head_pivot, "EyeR", Vector3(0.108, 0.49, 0.39), Vector3(0.02, 0.048, 0.048), mat_eye)
	_add_box(_courser_head_pivot, "Blaze", Vector3(0.0, 0.48, 0.44), Vector3(0.055, 0.045, 0.34), mat_blaze, Vector3(46.0, 0.0, 0.0))
	_add_box(_courser_head_pivot, "EarL", Vector3(-0.07, 0.64, 0.24), Vector3(0.048, 0.15, 0.055), mat_points)
	_add_box(_courser_head_pivot, "EarR", Vector3(0.07, 0.64, 0.24), Vector3(0.048, 0.15, 0.055), mat_points)
	_add_box(_courser_head_pivot, "HalterBand", Vector3(0.0, 0.36, 0.52), Vector3(0.18, 0.045, 0.055), mat_leather, Vector3(46.0, 0.0, 0.0))
	_add_box(_courser_head_pivot, "HalterRing", Vector3(0.0, 0.27, 0.54), Vector3(0.055, 0.055, 0.055), mat_brass)


# ==============================================================================
# 4. Farrier's Anvil, Glowing Red-Hot Horseshoe on Tongs, Quench Tub & Rack
# ==============================================================================

func _build_farrier_anvil_tongs_and_rack() -> void:
	var mat_oak := _solid_mat(Color("#5c3b20"), 0.86, 0.04)
	var mat_iron := _solid_mat(Color("#2a2e36"), 0.38, 0.84)
	var mat_steel := _solid_mat(Color("#8c96a4"), 0.28, 0.88)
	var mat_water := _solid_mat(Color("#2a6884"), 0.18, 0.12)
	var mat_hot := StandardMaterial3D.new()
	mat_hot.albedo_color = Color("#ff5a18")
	mat_hot.emission_enabled = true
	mat_hot.emission = Color("#ff6a18")
	mat_hot.emission_energy_multiplier = 4.2
	mat_hot.roughness = 0.32

	var anvil_root := Node3D.new()
	anvil_root.name = "FarrierAnvilStation"
	anvil_root.position = ANVIL_WORLD
	anvil_root.rotation.y = deg_to_rad(-24.0)
	_forge_props_root.add_child(anvil_root)

	# Banded Oak Tree-Stump Anvil Block
	_add_box(anvil_root, "OakStump", Vector3(0.0, 0.26, 0.0), Vector3(0.46, 0.52, 0.46), mat_oak)
	_add_box(anvil_root, "IronBandTop", Vector3(0.0, 0.46, 0.0), Vector3(0.48, 0.05, 0.48), mat_iron)
	_add_box(anvil_root, "IronBandBot", Vector3(0.0, 0.12, 0.0), Vector3(0.48, 0.05, 0.48), mat_iron)

	# Cast-Iron Horned Anvil (base, waist, polished face & pointed bick horn)
	_add_box(anvil_root, "AnvilBase", Vector3(0.0, 0.56, 0.0), Vector3(0.38, 0.09, 0.28), mat_iron)
	_add_box(anvil_root, "AnvilWaist", Vector3(0.0, 0.67, 0.0), Vector3(0.24, 0.14, 0.18), mat_iron)
	_add_box(anvil_root, "AnvilFace", Vector3(-0.02, 0.78, 0.0), Vector3(0.46, 0.10, 0.22), mat_steel)
	_add_box(anvil_root, "AnvilHorn1", Vector3(0.28, 0.78, 0.0), Vector3(0.18, 0.08, 0.14), mat_iron)
	_add_box(anvil_root, "AnvilHorn2", Vector3(0.40, 0.79, 0.0), Vector3(0.12, 0.05, 0.08), mat_iron)

	# Glowing Red-Hot Horseshoe resting across the Anvil Face, gripped by Farrier Tongs!
	_hot_horseshoe_mesh = _add_box(anvil_root, "HotHorseshoeArch", Vector3(0.0, 0.85, 0.0), Vector3(0.14, 0.03, 0.14), mat_hot)
	_add_box(anvil_root, "HotHorseshoeBranchL", Vector3(-0.04, 0.85, -0.055), Vector3(0.14, 0.03, 0.035), mat_hot)
	_add_box(anvil_root, "HotHorseshoeBranchR", Vector3(-0.04, 0.85, 0.055), Vector3(0.14, 0.03, 0.035), mat_hot)
	# Long wrought-iron farrier tongs gripping the glowing shoe
	_add_box(anvil_root, "TongsJaw", Vector3(-0.14, 0.855, 0.0), Vector3(0.18, 0.028, 0.06), mat_iron)
	_add_box(anvil_root, "TongsRein1", Vector3(-0.36, 0.86, -0.03), Vector3(0.34, 0.024, 0.024), mat_iron, Vector3(0.0, 8.0, 0.0))
	_add_box(anvil_root, "TongsRein2", Vector3(-0.36, 0.86, 0.03), Vector3(0.34, 0.024, 0.024), mat_iron, Vector3(0.0, -8.0, 0.0))
	# Farrier Rounding Hammer resting beside the hot shoe
	_add_box(anvil_root, "HammerHead", Vector3(0.16, 0.86, -0.06), Vector3(0.11, 0.06, 0.06), mat_iron, Vector3(0.0, 28.0, 0.0))
	_add_box(anvil_root, "HammerHandle", Vector3(0.12, 0.855, 0.08), Vector3(0.04, 0.04, 0.28), mat_oak, Vector3(0.0, 28.0, 0.0))

	# Wooden Slack-Water Quench Tub right beside the anvil
	var tub_pos := Vector3(-0.56, 0.0, -0.34)
	_add_box(anvil_root, "QuenchTubBody", tub_pos + Vector3(0.0, 0.24, 0.0), Vector3(0.44, 0.48, 0.44), mat_oak)
	_add_box(anvil_root, "QuenchTubBand1", tub_pos + Vector3(0.0, 0.38, 0.0), Vector3(0.46, 0.04, 0.46), mat_iron)
	_add_box(anvil_root, "QuenchTubBand2", tub_pos + Vector3(0.0, 0.12, 0.0), Vector3(0.46, 0.04, 0.46), mat_iron)
	_add_box(anvil_root, "QuenchWater", tub_pos + Vector3(0.0, 0.46, 0.0), Vector3(0.38, 0.04, 0.38), mat_water)

	# Hanging Iron & Winter-Calkin Horseshoes Rack mounted on front forge timber post!
	var rack := Node3D.new()
	rack.name = "HangingHorseshoeRack"
	rack.position = Vector3(1.56, 1.38, 0.02)
	_forge_props_root.add_child(rack)
	_add_box(rack, "RackBeam", Vector3(0.0, 0.0, 0.0), Vector3(0.06, 0.07, 0.68), mat_oak)
	for hi in 4:
		var hz := -0.24 + float(hi) * 0.16
		var sh_mat := mat_steel if (hi % 2 == 1) else mat_iron
		_add_box(rack, "HangShoeL_%d" % hi, Vector3(-0.04, -0.09, hz - 0.03), Vector3(0.025, 0.13, 0.025), sh_mat)
		_add_box(rack, "HangShoeR_%d" % hi, Vector3(-0.04, -0.09, hz + 0.03), Vector3(0.025, 0.13, 0.025), sh_mat)
		_add_box(rack, "HangShoeTop_%d" % hi, Vector3(-0.04, -0.02, hz), Vector3(0.025, 0.028, 0.09), sh_mat)


# ==============================================================================
# 5. Stone Mounting Block, Couched Ashwood Lance & Saddlebag Cargo Rack
# ==============================================================================

func _build_mounting_block_lance_and_cargo_rack() -> void:
	var mat_stone := _solid_mat(Color("#a8a092"), 0.88, 0.04)
	var mat_oak := _solid_mat(Color("#6c4828"), 0.84, 0.04)
	var mat_ash := _solid_mat(Color("#b68b54"), 0.80, 0.04)
	var mat_steel := _solid_mat(Color("#c4d0dc"), 0.24, 0.88)
	var mat_blue := _solid_mat(Color("#1e4282"), 0.92, 0.0)
	var mat_gold := _solid_mat(Color("#d8aa3a"), 0.90, 0.0)
	var mat_leather := _solid_mat(Color("#5e341c"), 0.78, 0.06)
	var mat_sack := _solid_mat(Color("#b89c6c"), 0.92, 0.0)

	# Stepped Carved Stone Mounting Block beside the Destrier Warhorse
	var mb := Node3D.new()
	mb.name = "StoneMountingBlock"
	mb.position = MOUNTING_BLOCK_WORLD
	_forge_props_root.add_child(mb)
	_add_box(mb, "StepLow", Vector3(0.0, 0.14, 0.20), Vector3(0.56, 0.28, 0.36), mat_stone)
	_add_box(mb, "StepHigh", Vector3(0.0, 0.28, -0.14), Vector3(0.56, 0.56, 0.38), mat_stone)

	# Racked Cavalry Ashwood Lance with Steel Tip & Blue-Gold Swallowtail Pennon
	var lance := Node3D.new()
	lance.name = "CavalryLance"
	lance.position = MOUNTING_BLOCK_WORLD + Vector3(-0.34, 0.0, -0.26)
	lance.rotation.z = deg_to_rad(-11.0)
	_forge_props_root.add_child(lance)
	_add_box(lance, "LanceShaft", Vector3(0.0, 1.38, 0.0), Vector3(0.055, 2.76, 0.055), mat_ash)
	_add_box(lance, "LanceVamplate", Vector3(0.0, 0.86, 0.0), Vector3(0.16, 0.07, 0.16), mat_steel)
	_add_box(lance, "LanceTip", Vector3(0.0, 2.86, 0.0), Vector3(0.07, 0.28, 0.07), mat_steel)
	_add_box(lance, "PennonBlue", Vector3(0.24, 2.48, 0.0), Vector3(0.46, 0.20, 0.02), mat_blue)
	_add_box(lance, "PennonGold", Vector3(0.24, 2.48, 0.0), Vector3(0.46, 0.05, 0.025), mat_gold)

	# Timber Saddlebag Cargo Rack & Oat Sacks
	var cr := Node3D.new()
	cr.name = "SaddlebagCargoRack"
	cr.position = CARGO_RACK_WORLD
	cr.rotation.y = deg_to_rad(-28.0)
	_forge_props_root.add_child(cr)
	_add_box(cr, "LegL", Vector3(-0.36, 0.44, 0.0), Vector3(0.08, 0.88, 0.46), mat_oak)
	_add_box(cr, "LegR", Vector3(0.36, 0.44, 0.0), Vector3(0.08, 0.88, 0.46), mat_oak)
	_add_box(cr, "TopRail", Vector3(0.0, 0.84, 0.0), Vector3(0.84, 0.10, 0.16), mat_oak)
	_add_box(cr, "RackPannierL", Vector3(-0.14, 0.72, 0.14), Vector3(0.30, 0.34, 0.16), mat_leather)
	_add_box(cr, "RackPannierR", Vector3(0.16, 0.72, -0.14), Vector3(0.30, 0.34, 0.16), mat_leather)
	_add_box(cr, "OatSack1", Vector3(-0.56, 0.22, 0.12), Vector3(0.34, 0.44, 0.30), mat_sack)
	_add_box(cr, "OatSack2", Vector3(-0.48, 0.18, -0.22), Vector3(0.32, 0.36, 0.28), mat_sack)


# ==============================================================================
# 6. Farrier Forge Lights, Sculpted Flames, Rising Sparks & Quench Steam VFX
# ==============================================================================

func _build_forge_lights_and_vfx() -> void:
	_forge_light_main = OmniLight3D.new()
	_forge_light_main.name = "FarrierForgeHearthLight"
	_forge_light_main.position = FORGE_HEARTH_WORLD + Vector3(-0.15, 0.42, 0.12)
	_forge_light_main.light_color = Color("#ff8a2e")
	_forge_light_main.light_energy = 5.2 if forge_lit else 0.0
	_forge_light_main.omni_range = 7.5
	_forge_light_main.omni_attenuation = 1.45
	_forge_light_main.shadow_enabled = true
	_lights_root.add_child(_forge_light_main)

	_forge_light_anvil = OmniLight3D.new()
	_forge_light_anvil.name = "HotHorseshoeGlowLight"
	_forge_light_anvil.position = ANVIL_WORLD + Vector3(0.0, 0.96, 0.0)
	_forge_light_anvil.light_color = Color("#ff6222")
	_forge_light_anvil.light_energy = 1.75 if forge_lit else 0.0
	_forge_light_anvil.omni_range = 2.8
	_forge_light_anvil.omni_attenuation = 1.6
	_lights_root.add_child(_forge_light_anvil)

	_lantern_light = OmniLight3D.new()
	_lantern_light.name = "StablePorchLanternLight"
	_lantern_light.position = Vector3(-0.82, 1.38, -0.62)
	_lantern_light.light_color = Color("#ffd078")
	_lantern_light.light_energy = 1.65
	_lantern_light.omni_range = 5.4
	_lantern_light.omni_attenuation = 1.5
	_lights_root.add_child(_lantern_light)

	# Sculpted blazing forge flame tongues
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color("#ffb836")
	flame_mat.emission_enabled = true
	flame_mat.emission = Color("#ff7e1a")
	flame_mat.emission_energy_multiplier = 3.8
	flame_mat.roughness = 0.25

	var flame_offsets := [
		Vector3(0.0, 0.14, 0.0),
		Vector3(-0.14, 0.10, 0.06),
		Vector3(0.12, 0.11, -0.05),
		Vector3(0.02, 0.18, -0.08),
	]
	for fi in flame_offsets.size():
		var fm := _add_box(_vfx_root, "ForgeFlame_%d" % fi, FORGE_HEARTH_WORLD + (flame_offsets[fi] as Vector3), Vector3(0.12, 0.26, 0.12), flame_mat)
		_flame_tongues.append(fm)

	# 20 deterministic rising forge sparks (ZERO raw RNG)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color("#ffe278")
	spark_mat.emission_enabled = true
	spark_mat.emission = Color("#ff9624")
	spark_mat.emission_energy_multiplier = 4.4

	for si in 20:
		var ph := float(RealmRng.draw_int_range(stables_seed, si + 101, RealmRng.STREAM_FIRE_SPREAD, 3, 0, 0, 999)) / 1000.0
		var spd := 0.32 + float(RealmRng.draw_int_range(stables_seed, si + 201, RealmRng.STREAM_FIRE_SPREAD, 4, 0, 0, 240)) / 1000.0
		var rad := 0.08 + float(RealmRng.draw_int_range(stables_seed, si + 301, RealmRng.STREAM_FIRE_SPREAD, 5, 0, 0, 180)) / 1000.0
		var sm := _add_box(_vfx_root, "ForgeSpark_%d" % si, FORGE_HEARTH_WORLD, Vector3(0.032, 0.032, 0.032), spark_mat)
		_spark_entries.append({
			"node": sm,
			"base_pos": FORGE_HEARTH_WORLD + Vector3(0.0, 0.12, 0.0),
			"speed": spd,
			"phase": ph,
			"radius": rad,
		})

	# 12 deterministic rising soft quench-tub steam wisps (SphereMesh for organic steam puffs)
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_color = Color(0.92, 0.94, 0.98, 0.22)
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.roughness = 0.96

	var steam_sphere := SphereMesh.new()
	steam_sphere.radius = 0.075
	steam_sphere.height = 0.13
	steam_sphere.radial_segments = 10
	steam_sphere.rings = 6

	var tub_world := ANVIL_WORLD + Vector3(-0.50, 0.52, -0.34)
	for sti in 12:
		var ph := float(RealmRng.draw_int_range(stables_seed, sti + 401, RealmRng.STREAM_FIRE_SPREAD, 9, 0, 0, 999)) / 1000.0
		var spd := 0.24 + float(RealmRng.draw_int_range(stables_seed, sti + 501, RealmRng.STREAM_FIRE_SPREAD, 10, 0, 0, 160)) / 1000.0
		var stm := MeshInstance3D.new()
		stm.name = "QuenchSteam_%d" % sti
		stm.mesh = steam_sphere
		stm.material_override = steam_mat
		stm.position = tub_world
		_vfx_root.add_child(stm)
		_steam_entries.append({
			"node": stm,
			"base_pos": tub_world,
			"speed": spd,
			"phase": ph,
		})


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


static func _solid_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _add_box(
	parent: Node3D,
	node_name: String,
	pos: Vector3,
	sz: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi
