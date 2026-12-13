class_name CombatFeelVfxArena
extends Node3D
## 3D Medieval Voxel Dueling Courtyard & Procedural Tactile Combat VFX Arena (`RealmGDX`).
##
## Features:
##   - Authentic Barony-scale (1/16 m) voxel dueling courtyard built via `VoxelVolume` + `VoxelPalette`:
##     cobblestone arena floor with inlaid dueling compass ring, sharpened timber palisade walls,
##     stone archway backdrop with matte non-swaying heraldic banners (§3.4), 4 wrought-iron
##     standing fire braziers with live glow + `OmniLight3D`s, and a timber medieval weapon rack.
##   - Two articulated plate-armoured medieval knights in matte heraldic surcoats (Azure & Gold
##     Defender vs Crimson & Iron Attacker) locked in a dynamic mid-parry steel clash.
##   - Procedural 3D VFX meshes:
##       * Directional guard telegraph floor/shield arc wedges (`HIGH`, `LEFT`, `RIGHT`, `THRUST`,
##         `UNBLOCKABLE_HEAVY`, `SPELL_CAST`)
##       * Colour-blind-safe floating 3D geometric badges (`triangle_up`, `chevron_left`,
##         `chevron_right`, `diamond_thrust`, `octagon_unblockable`, `star_arcane`)
##       * Golden steel-on-plate parry spark burst & expanding shockwave ring
##       * Poise / stagger shock halo & swept curved weapon-trail ribbons
##   - 100% deterministic (`RealmRng` only, ZERO raw engine RNG); cleans up with 0 orphan nodes.

const VOX_SCALE := 1.0 / 16.0
const LOT_W := 128
const LOT_H := 56
const LOT_D := 112
const GROUND_Y := 6

const CLASH_POINT := Vector3(0.05, 1.56, 0.04)

const COURTYARD_PALETTE := [
	[&"cobble",        ["#7b756d", "#69635b", "#8d877e", "#58534c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",        ["#a39b8e", "#91897d", "#b5ada0", "#7e776b"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"limestone",     ["#cfc4ae", "#bdb19a", "#dfd5c0"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",        ["#48433d", "#3a3631"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"ring_gold",     ["#c69a42", "#b08430", "#d9b058"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"oak",           ["#6f4c2e", "#5b3d24", "#482f1b", "#815a38"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"dark_oak",      ["#3e2817", "#2f1d10", "#4f341f"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"iron",          ["#3d424a", "#2e3239", "#525862"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",         ["#b6c4d4", "#92a3b6", "#d8e4f0"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",         ["#d8ab3c", "#b88c24", "#ecc45e"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"banner_azure",  ["#1d4482", "#2b569c", "#143060"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_crimson",["#9c2228", "#b83238", "#74161b"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_gold",   ["#d4a638", "#e8be54", "#a87e20"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_cream",  ["#e8dec8", "#d4c8b0"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"ember_glow",    ["#ff7820", "#ffaa30", "#ffe068"],            0.0, true,  VoxelPalette.Surface.STONE],
	[&"flame_glow",    ["#ffbb38", "#ffea84", "#ff6818"],            0.0, true,  VoxelPalette.Surface.STONE],
]

var arena_seed: int = 74047404
var is_built: bool = false
var elapsed_s: float = 0.0
var hitstop_freeze_s: float = 0.0
var parry_intensity: float = 1.0
var active_telegraph_arc: String = "HIGH"
var active_guard_arc: String = "LEFT"
var colour_blind_enabled: bool = true

var _courtyard_root: Node3D = null
var _actors_root: Node3D = null
var _vfx_root: Node3D = null
var _defender_rig: Node3D = null
var _attacker_rig: Node3D = null
var _spark_root: Node3D = null
var _shockwave_ring: MeshInstance3D = null
var _shockwave_ring_outer: MeshInstance3D = null
var _parry_core: MeshInstance3D = null
var _parry_light: OmniLight3D = null
var _poise_halo_root: Node3D = null
var _telegraph_root: Node3D = null
var _trail_root: Node3D = null
var _badge_defender: MeshInstance3D = null
var _badge_attacker: MeshInstance3D = null

var _spark_entries: Array[Dictionary] = []  # {node, base_pos, vel, phase}
var _brazier_lights: Array[OmniLight3D] = []
var _use_voxel_shaders: bool = false
var _voxel_mat: Material = null
var _voxel_glow_mat: Material = null


func build_arena(p_seed: int = 74047404, config: Dictionary = {}) -> Dictionary:
	clear_arena()
	arena_seed = p_seed
	elapsed_s = 0.0
	hitstop_freeze_s = 0.0
	parry_intensity = float(config.get("parry_intensity", 1.0))
	active_telegraph_arc = String(config.get("telegraph_arc", "HIGH"))
	active_guard_arc = String(config.get("guard_arc", "LEFT"))
	colour_blind_enabled = bool(config.get("colour_blind_cues", true))
	_use_voxel_shaders = bool(config.get("use_voxel_shaders", false))

	_prepare_voxel_materials()

	_courtyard_root = Node3D.new()
	_courtyard_root.name = "CourtyardVoxelRoot"
	add_child(_courtyard_root)

	_actors_root = Node3D.new()
	_actors_root.name = "CombatantsRoot"
	add_child(_actors_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "CombatFeelVfxRoot"
	add_child(_vfx_root)

	var vox_stats := _build_voxel_courtyard()
	_build_articulated_knights()
	_build_directional_telegraph_arcs()
	_build_parry_spark_burst()
	_build_poise_stagger_halo()
	_build_weapon_trail_ribbons()

	is_built = true
	return {
		"ok": true,
		"seed": arena_seed,
		"courtyard_chunks": int(vox_stats["chunks"]),
		"brazier_lights": _brazier_lights.size(),
		"spark_count": _spark_entries.size(),
		"total_nodes": count_subtree_nodes(),
		"clash_point": CLASH_POINT,
	}


func clear_arena() -> void:
	_spark_entries.clear()
	_brazier_lights.clear()
	_courtyard_root = null
	_actors_root = null
	_vfx_root = null
	_defender_rig = null
	_attacker_rig = null
	_spark_root = null
	_shockwave_ring = null
	_shockwave_ring_outer = null
	_parry_core = null
	_parry_light = null
	_poise_halo_root = null
	_telegraph_root = null
	_trail_root = null
	_badge_defender = null
	_badge_attacker = null
	_voxel_mat = null
	_voxel_glow_mat = null

	var children := get_children()
	for ch: Node in children:
		remove_child(ch)
		ch.free()
	is_built = false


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
		sm.set_shader_parameter(&"sky_floor", 0.42)
		_voxel_mat = sm
	else:
		var std := StandardMaterial3D.new()
		std.vertex_color_use_as_albedo = true
		std.roughness = 0.84
		std.metallic = 0.06
		_voxel_mat = std

	if _use_voxel_shaders and ResourceLoader.exists("res://shaders/voxel_glow.gdshader"):
		var gm := ShaderMaterial.new()
		gm.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader")
		gm.set_shader_parameter(&"energy", 1.55)
		_voxel_glow_mat = gm
	else:
		var gstd := StandardMaterial3D.new()
		gstd.vertex_color_use_as_albedo = true
		gstd.emission_enabled = true
		gstd.emission = Color("#ffaa38")
		gstd.emission_energy_multiplier = 2.4
		gstd.roughness = 0.45
		_voxel_glow_mat = gstd


# ==============================================================================
# 1. Medieval Voxel Dueling Courtyard (Cobbles, Palisade, Arch, Braziers, Rack)
# ==============================================================================

func _build_voxel_courtyard() -> Dictionary:
	var pal := VoxelPalette.new(&"empty")
	for row: Array in COURTYARD_PALETTE:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))

	var vol := VoxelVolume.new()
	vol.create(Vector3i(LOT_W, LOT_H, LOT_D))
	pal.apply_to(vol)

	var cx := LOT_W / 2
	var cz := LOT_D / 2

	# 1. Ground slab + textured multi-tone cobblestone floor + inlaid golden-limestone dueling ring
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(LOT_W - 1, GROUND_Y - 2, LOT_D - 1), _pick_pal(pal, &"mortar", 0))
	for z in LOT_D:
		for x in LOT_W:
			var dx := x - cx
			var dz := z - cz
			var dist2 := dx * dx + dz * dz
			var h := RealmRng.draw_int_range(arena_seed, x * 131 + z * 977, RealmRng.STREAM_CNT_SETTLEMENT_PLAN, 11, 0, 0, 99)
			var mat_id: int
			# Outer border stones
			if x <= 4 or x >= LOT_W - 5 or z <= 4 or z >= LOT_D - 5:
				mat_id = _pick_pal(pal, &"ashlar", h)
			# Concentric dueling circle inlaid at R = 36..39 voxels (2.25..2.44 m)
			elif dist2 >= 1260 and dist2 <= 1521:
				mat_id = _pick_pal(pal, &"ring_gold" if ((x + z) & 1) == 0 else &"limestone", h)
			# Inner combat compass ring at R = 16..18 voxels
			elif dist2 >= 250 and dist2 <= 324:
				mat_id = _pick_pal(pal, &"limestone", h)
			# Cardinal dueling axis lines inside ring
			elif dist2 < 1260 and (absi(dx) <= 1 or absi(dz) <= 1) and ((x + z) % 3 != 0):
				mat_id = _pick_pal(pal, &"ashlar", h)
			else:
				# Cobblestone masonry offset grid with mortar lines
				var row_off := ((z / 4) & 1) * 3
				var is_mortar := (z % 4 == 0) or ((x + row_off) % 6 == 0)
				mat_id = _pick_pal(pal, &"mortar", h) if is_mortar else _pick_pal(pal, &"cobble", h)
			vol.set_voxel(x, GROUND_Y - 1, z, mat_id)

	# 2. Timber Palisade Wall along back (z = 6..9) and flanking sides (x = 6..9 and x = LOT_W-10..LOT_W-7)
	# Leave front open for unobstructed dramatic camera framing!
	for x in range(6, LOT_W - 6):
		# Leave central stone archway opening at x in [cx - 18, cx + 18]
		if absi(x - cx) <= 18:
			continue
		var post_seed := RealmRng.draw_int_range(arena_seed, x, RealmRng.STREAM_CNT_BUILDING_PLAN, 21, 0, 0, 4)
		var post_h := 24 + (post_seed % 4)
		var is_post := (x % 4 == 0)
		var h_top := GROUND_Y + (post_h + 3 if is_post else post_h)
		var wood_id := _pick_pal(pal, &"oak" if ((x / 4) & 1) == 0 else &"dark_oak", x)
		vol.fill_box(Vector3i(x, GROUND_Y, 7), Vector3i(x, h_top, 9), wood_id)
		# Tapered stake tip
		if is_post:
			vol.fill_box(Vector3i(x, h_top + 1, 8), Vector3i(x, h_top + 3, 8), wood_id)

	# Horizontal timber rails & iron bands on back palisade
	for rail_y: int in [GROUND_Y + 7, GROUND_Y + 18]:
		vol.fill_box(Vector3i(6, rail_y, 10), Vector3i(cx - 19, rail_y + 2, 11), _pick_pal(pal, &"dark_oak", rail_y))
		vol.fill_box(Vector3i(cx + 19, rail_y, 10), Vector3i(LOT_W - 7, rail_y + 2, 11), _pick_pal(pal, &"dark_oak", rail_y + 1))

	# Side palisades (left & right, extending two-thirds forward)
	for side: int in [-1, 1]:
		var px := 7 if side < 0 else LOT_W - 10
		for z in range(10, LOT_D - 28):
			var post_h := 22 + ((z * 7 + (1 if side > 0 else 0)) % 4)
			var is_post := (z % 4 == 0)
			var h_top := GROUND_Y + (post_h + 3 if is_post else post_h)
			var wood_id := _pick_pal(pal, &"oak" if ((z / 4) & 1) == 0 else &"dark_oak", z)
			vol.fill_box(Vector3i(px, GROUND_Y, z), Vector3i(px + 2, h_top, z), wood_id)
			if is_post:
				vol.fill_box(Vector3i(px + 1, h_top + 1, z), Vector3i(px + 1, h_top + 3, z), wood_id)
		var rail_x := px + 3 if side < 0 else px - 1
		vol.fill_box(Vector3i(rail_x, GROUND_Y + 7, 10), Vector3i(rail_x, GROUND_Y + 9, LOT_D - 29), _pick_pal(pal, &"dark_oak", 3))
		vol.fill_box(Vector3i(rail_x, GROUND_Y + 17, 10), Vector3i(rail_x, GROUND_Y + 19, LOT_D - 29), _pick_pal(pal, &"dark_oak", 4))

	# 3. Carved Ashlar Medieval Courtyard Archway at Rear Center
	for side: int in [-1, 1]:
		var ax := (cx - 19) if side < 0 else (cx + 13)
		vol.fill_box(Vector3i(ax, GROUND_Y, 5), Vector3i(ax + 6, GROUND_Y + 34, 12), _pick_pal(pal, &"ashlar", side + 2))
		# Plinth base & capital cornice
		vol.fill_box(Vector3i(ax - 1, GROUND_Y, 4), Vector3i(ax + 7, GROUND_Y + 4, 13), _pick_pal(pal, &"limestone", side + 3))
		vol.fill_box(Vector3i(ax - 1, GROUND_Y + 33, 4), Vector3i(ax + 7, GROUND_Y + 36, 13), _pick_pal(pal, &"limestone", side + 4))
	# Arch lintel & battlements
	vol.fill_box(Vector3i(cx - 20, GROUND_Y + 34, 5), Vector3i(cx + 20, GROUND_Y + 40, 12), _pick_pal(pal, &"ashlar", 5))
	for mx in range(cx - 20, cx + 21, 6):
		vol.fill_box(Vector3i(mx, GROUND_Y + 41, 5), Vector3i(mini(cx + 20, mx + 3), GROUND_Y + 45, 12), _pick_pal(pal, &"limestone", mx))
	# Curved stone arch voussoirs
	for x in range(cx - 12, cx + 13):
		var dx := x - cx
		var arch_y := GROUND_Y + 26 + int(round(sqrt(maxf(0.0, 169.0 - float(dx * dx))) * 0.52))
		vol.fill_box(Vector3i(x, arch_y, 6), Vector3i(x, GROUND_Y + 34, 11), _pick_pal(pal, &"limestone" if ((x & 1) == 0) else &"ashlar", x))
	# Wrought-iron portcullis teeth under archway
	for gx in range(cx - 10, cx + 11, 4):
		vol.fill_box(Vector3i(gx, GROUND_Y + 22, 8), Vector3i(gx, GROUND_Y + 31, 9), _pick_pal(pal, &"iron", gx))
	vol.fill_box(Vector3i(cx - 12, GROUND_Y + 25, 8), Vector3i(cx + 12, GROUND_Y + 26, 9), _pick_pal(pal, &"iron", 7))

	# 4. Two Matte Heraldic Banners flanking the Archway (Azure-Gold left, Crimson-Cream right)
	for bside: int in [-1, 1]:
		var bx := (cx - 16) if bside < 0 else (cx + 16)
		var primary_g := &"banner_azure" if bside < 0 else &"banner_crimson"
		var trim_g := &"banner_gold" if bside < 0 else &"banner_cream"
		# Banner crossbar
		vol.fill_box(Vector3i(bx - 3, GROUND_Y + 31, 13), Vector3i(bx + 3, GROUND_Y + 31, 14), _pick_pal(pal, &"brass", 0))
		# Hanging matte cloth banner
		for by in range(GROUND_Y + 12, GROUND_Y + 31):
			for dx in range(-3, 4):
				var is_trim := (absi(dx) == 3) or (by == GROUND_Y + 12) or (absi(dx) <= 1 and by >= GROUND_Y + 19 and by <= GROUND_Y + 24)
				if by == GROUND_Y + 12 and absi(dx) == 0:
					continue
				vol.set_voxel(bx + dx, by, 13, _pick_pal(pal, trim_g if is_trim else primary_g, by + dx))

	# 5. Medieval Oak Weapon Rack on the Left-Rear Courtyard Edge (longswords, halberd, mace, heater shield)
	var rx := 22
	var rz := 22
	# A-frame timber rack
	vol.fill_box(Vector3i(rx, GROUND_Y, rz), Vector3i(rx + 2, GROUND_Y + 15, rz + 2), _pick_pal(pal, &"oak", 0))
	vol.fill_box(Vector3i(rx + 18, GROUND_Y, rz), Vector3i(rx + 20, GROUND_Y + 15, rz + 2), _pick_pal(pal, &"oak", 1))
	vol.fill_box(Vector3i(rx, GROUND_Y + 4, rz + 1), Vector3i(rx + 20, GROUND_Y + 5, rz + 2), _pick_pal(pal, &"dark_oak", 2))
	vol.fill_box(Vector3i(rx, GROUND_Y + 12, rz + 1), Vector3i(rx + 20, GROUND_Y + 13, rz + 2), _pick_pal(pal, &"dark_oak", 3))
	# Leaning steel longswords & polearm
	for si in 3:
		var sx := rx + 4 + si * 4
		vol.fill_box(Vector3i(sx, GROUND_Y + 1, rz + 2), Vector3i(sx, GROUND_Y + 16, rz + 2), _pick_pal(pal, &"steel", si))
		vol.fill_box(Vector3i(sx - 1, GROUND_Y + 14, rz + 2), Vector3i(sx + 1, GROUND_Y + 14, rz + 2), _pick_pal(pal, &"brass", si))
		vol.fill_box(Vector3i(sx, GROUND_Y + 17, rz + 2), Vector3i(sx, GROUND_Y + 19, rz + 2), _pick_pal(pal, &"dark_oak", si))
	# Tall halberd shaft + axe head
	vol.fill_box(Vector3i(rx + 16, GROUND_Y, rz + 2), Vector3i(rx + 16, GROUND_Y + 24, rz + 2), _pick_pal(pal, &"oak", 5))
	vol.fill_box(Vector3i(rx + 15, GROUND_Y + 21, rz + 2), Vector3i(rx + 18, GROUND_Y + 25, rz + 2), _pick_pal(pal, &"steel", 2))
	# Painted heraldic kite shield leaning against rack right side
	for sy in range(GROUND_Y + 1, GROUND_Y + 11):
		var sw := 3 if sy >= GROUND_Y + 4 else (2 if sy >= GROUND_Y + 2 else 1)
		for dx in range(-sw, sw + 1):
			var col_g := &"banner_gold" if (absi(dx) == sw or sy == GROUND_Y + 10) else &"banner_azure"
			vol.set_voxel(rx + 23 + dx, sy, rz + 2, _pick_pal(pal, col_g, sy + dx))

	# 6. Training Pell & Shield Post on Right-Rear Courtyard Edge
	var tx := LOT_W - 26
	var tz := 24
	vol.fill_box(Vector3i(tx - 2, GROUND_Y, tz - 2), Vector3i(tx + 2, GROUND_Y + 2, tz + 2), _pick_pal(pal, &"ashlar", 0))
	vol.fill_box(Vector3i(tx - 1, GROUND_Y + 3, tz - 1), Vector3i(tx + 1, GROUND_Y + 22, tz + 1), _pick_pal(pal, &"oak", 2))
	vol.fill_box(Vector3i(tx - 4, GROUND_Y + 16, tz), Vector3i(tx + 4, GROUND_Y + 17, tz), _pick_pal(pal, &"dark_oak", 1))
	vol.fill_box(Vector3i(tx - 1, GROUND_Y + 10, tz - 1), Vector3i(tx + 1, GROUND_Y + 11, tz + 1), _pick_pal(pal, &"iron", 0))

	# 7. Four Wrought-Iron Standing Braziers with Glowing Coals, Flames & OmniLight3Ds!
	var brazier_coords := [
		Vector3i(cx - 26, GROUND_Y, 18),
		Vector3i(cx + 26, GROUND_Y, 18),
		Vector3i(cx - 42, GROUND_Y, cz + 14),
		Vector3i(cx + 42, GROUND_Y, cz + 14),
	]
	for bi in brazier_coords.size():
		var bp: Vector3i = brazier_coords[bi]
		_stamp_brazier(vol, pal, bp)
		var world_p := _vox_to_world(Vector3(bp.x, bp.y + 18, bp.z))
		var ol := OmniLight3D.new()
		ol.name = "BrazierLight_%d" % bi
		ol.position = world_p
		ol.light_color = Color("#ff9c3c")
		ol.light_energy = 2.65
		ol.omni_range = 8.5
		ol.omni_attenuation = 1.45
		ol.shadow_enabled = (bi < 2)
		_courtyard_root.add_child(ol)
		_brazier_lights.append(ol)

	vol.bake_sky()

	var offset := Vector3(-float(cx), -float(GROUND_Y), -float(cz))
	var chunks := vol.build_chunks(64, VOX_SCALE, offset, false)
	var mesh_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.name = "CourtyardChunk_%d" % mesh_count
			mi.mesh = m
			for si in m.get_surface_count():
				var sname := m.surface_get_name(si)
				mi.set_surface_override_material(si, _voxel_glow_mat if sname == "glow" else _voxel_mat)
			_courtyard_root.add_child(mi)
			mesh_count += 1

	return {"chunks": mesh_count}


func _stamp_brazier(vol: VoxelVolume, pal: VoxelPalette, bp: Vector3i) -> void:
	var iron := _pick_pal(pal, &"iron", 0)
	var brass := _pick_pal(pal, &"brass", 0)
	# Heavy stone plinth
	vol.fill_box(Vector3i(bp.x - 3, bp.y, bp.z - 3), Vector3i(bp.x + 3, bp.y + 2, bp.z + 3), _pick_pal(pal, &"ashlar", 1))
	# Tripod iron stand
	vol.fill_box(Vector3i(bp.x - 1, bp.y + 3, bp.z - 1), Vector3i(bp.x + 1, bp.y + 11, bp.z + 1), iron)
	vol.fill_box(Vector3i(bp.x - 2, bp.y + 3, bp.z - 2), Vector3i(bp.x + 2, bp.y + 4, bp.z + 2), iron)
	# Iron fire bowl
	vol.fill_box(Vector3i(bp.x - 3, bp.y + 11, bp.z - 3), Vector3i(bp.x + 3, bp.y + 13, bp.z + 3), iron)
	vol.fill_box(Vector3i(bp.x - 4, bp.y + 13, bp.z - 4), Vector3i(bp.x + 4, bp.y + 15, bp.z + 4), iron)
	# Rim brass accents
	vol.set_voxel(bp.x - 4, bp.y + 15, bp.z - 4, brass)
	vol.set_voxel(bp.x + 4, bp.y + 15, bp.z - 4, brass)
	vol.set_voxel(bp.x - 4, bp.y + 15, bp.z + 4, brass)
	vol.set_voxel(bp.x + 4, bp.y + 15, bp.z + 4, brass)
	# Hollow glowing ember bed + crisp stepped fire tongue
	vol.fill_box(Vector3i(bp.x - 3, bp.y + 14, bp.z - 3), Vector3i(bp.x + 3, bp.y + 15, bp.z + 3), _pick_pal(pal, &"ember_glow", 0))
	vol.fill_box(Vector3i(bp.x - 2, bp.y + 16, bp.z - 2), Vector3i(bp.x + 2, bp.y + 17, bp.z + 2), _pick_pal(pal, &"flame_glow", 0))
	vol.fill_box(Vector3i(bp.x - 1, bp.y + 18, bp.z - 1), Vector3i(bp.x + 1, bp.y + 20, bp.z + 1), _pick_pal(pal, &"flame_glow", 1))
	vol.set_voxel(bp.x, bp.y + 21, bp.z, _pick_pal(pal, &"flame_glow", 1))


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


# ==============================================================================
# 2. Articulated Medieval Plate Knights Locked in Mid-Parry Steel Clash
# ==============================================================================

func _build_articulated_knights() -> void:
	# Defender ("Sir Alaric"): Left side, Azure & Gold heraldic surcoat, bright steel plate, high-left parry!
	_defender_rig = _make_knight_rig(
		"DefenderKnight",
		Color("#b8c8d8"),    # polished fluted steel
		Color("#1f4a8e"),    # matte royal azure surcoat
		Color("#e0b23c"),    # gold heraldic trim & crest
		Color("#744a26"),    # leather straps
		true                 # defender parry stance
	)
	_defender_rig.position = Vector3(-0.74, 0.0, 0.14)
	_defender_rig.rotation_degrees = Vector3(0.0, 72.0, 0.0)
	_actors_root.add_child(_defender_rig)

	# Attacker ("Sergeant Vane"): Right side, Crimson & Ivory surcoat, darkened gothic steel, overhead cleave!
	_attacker_rig = _make_knight_rig(
		"AttackerKnight",
		Color("#687484"),    # blackened gothic plate
		Color("#9e242a"),    # matte crimson surcoat
		Color("#e8dec6"),    # argent/ivory heraldic cross
		Color("#4a2d18"),    # dark leather
		false                # attacker overhead cleave stance
	)
	_attacker_rig.position = Vector3(0.78, 0.0, 0.02)
	_attacker_rig.rotation_degrees = Vector3(0.0, -76.0, 0.0)
	_actors_root.add_child(_attacker_rig)


func _make_knight_rig(
	rig_name: String,
	steel_col: Color,
	cloth_col: Color,
	trim_col: Color,
	leather_col: Color,
	is_defender: bool
) -> Node3D:
	var root_n := Node3D.new()
	root_n.name = rig_name

	var mat_steel := _pbr_mat(steel_col, 0.24, 0.88)
	var mat_dark_steel := _pbr_mat(steel_col.darkened(0.32), 0.34, 0.80)
	var mat_cloth := _pbr_mat(cloth_col, 0.92, 0.0)    # STRICT matte non-metallic cloth (§3.4)
	var mat_trim := _pbr_mat(trim_col, 0.22, 0.86)
	var mat_leather := _pbr_mat(leather_col, 0.78, 0.05)
	var mat_visor := _pbr_mat(Color("#121418"), 0.40, 0.20)
	var mat_blade := _pbr_mat(Color("#e2ecf6"), 0.14, 0.96)

	# Legs (wide grounded dueling stance!)
	var leg_l := Node3D.new()
	leg_l.name = "LegLeft"
	leg_l.position = Vector3(-0.15, 0.86, 0.0)
	leg_l.rotation_degrees = Vector3(-16.0 if is_defender else -22.0, 0.0, 7.0)
	root_n.add_child(leg_l)
	_add_box(leg_l, "CuisseL", Vector3(0.18, 0.42, 0.18), Vector3(0.0, -0.21, 0.0), mat_steel)
	_add_box(leg_l, "PoleynL", Vector3(0.20, 0.12, 0.21), Vector3(0.0, -0.42, 0.03), mat_trim)
	_add_box(leg_l, "GreaveL", Vector3(0.16, 0.42, 0.17), Vector3(0.0, -0.64, -0.02), mat_steel)
	_add_box(leg_l, "SabatonL", Vector3(0.18, 0.11, 0.28), Vector3(0.0, -0.84, 0.05), mat_dark_steel)

	var leg_r := Node3D.new()
	leg_r.name = "LegRight"
	leg_r.position = Vector3(0.15, 0.86, 0.0)
	leg_r.rotation_degrees = Vector3(18.0 if is_defender else 24.0, 0.0, -7.0)
	root_n.add_child(leg_r)
	_add_box(leg_r, "CuisseR", Vector3(0.18, 0.42, 0.18), Vector3(0.0, -0.21, 0.0), mat_steel)
	_add_box(leg_r, "PoleynR", Vector3(0.20, 0.12, 0.21), Vector3(0.0, -0.42, 0.03), mat_trim)
	_add_box(leg_r, "GreaveR", Vector3(0.16, 0.42, 0.17), Vector3(0.0, -0.64, -0.02), mat_steel)
	_add_box(leg_r, "SabatonR", Vector3(0.18, 0.11, 0.28), Vector3(0.0, -0.84, 0.05), mat_dark_steel)

	# Torso & Heraldic Surcoat
	var torso := Node3D.new()
	torso.name = "Torso"
	torso.position = Vector3(0.0, 0.88, 0.0)
	torso.rotation_degrees = Vector3(8.0 if is_defender else 15.0, -14.0 if is_defender else 18.0, 0.0)
	root_n.add_child(torso)

	_add_box(torso, "CuirassSteel", Vector3(0.46, 0.56, 0.28), Vector3(0.0, 0.30, 0.0), mat_steel)
	_add_box(torso, "SurcoatCloth", Vector3(0.48, 0.48, 0.30), Vector3(0.0, 0.26, 0.0), mat_cloth)
	# Heraldic chest stripe / cross badge
	_add_box(torso, "HeraldicStripeV", Vector3(0.10, 0.44, 0.32), Vector3(0.0, 0.26, 0.0), mat_trim)
	_add_box(torso, "HeraldicStripeH", Vector3(0.36, 0.09, 0.32), Vector3(0.0, 0.32, 0.0), mat_trim)
	# Leather war-belt & brass buckle
	_add_box(torso, "WarBelt", Vector3(0.50, 0.09, 0.32), Vector3(0.0, 0.06, 0.0), mat_leather)
	_add_box(torso, "BeltBuckle", Vector3(0.11, 0.10, 0.34), Vector3(0.0, 0.06, 0.02), mat_trim)
	# Flowing matte surcoat skirts & back mantle
	_add_box(torso, "SurcoatFront", Vector3(0.34, 0.32, 0.05), Vector3(0.0, -0.14, 0.14), mat_cloth)
	_add_box(torso, "SurcoatBack", Vector3(0.42, 0.56, 0.05), Vector3(0.0, -0.02, -0.17), mat_cloth)
	_add_box(torso, "Gorget", Vector3(0.28, 0.10, 0.24), Vector3(0.0, 0.60, 0.0), mat_dark_steel)

	# Visored Sallet / Bascinet Helm + Heraldic Crest Plume
	var head := Node3D.new()
	head.name = "Helm"
	head.position = Vector3(0.0, 0.66, 0.02)
	head.rotation_degrees = Vector3(-4.0 if is_defender else 6.0, 12.0 if is_defender else -14.0, 0.0)
	torso.add_child(head)
	_add_box(head, "HelmBowl", Vector3(0.30, 0.32, 0.32), Vector3(0.0, 0.16, 0.0), mat_steel)
	_add_box(head, "HelmVisor", Vector3(0.26, 0.16, 0.12), Vector3(0.0, 0.13, 0.15), mat_dark_steel)
	_add_box(head, "VisorSlit", Vector3(0.22, 0.04, 0.04), Vector3(0.0, 0.17, 0.20), mat_visor)
	_add_box(head, "HelmCrownRim", Vector3(0.32, 0.05, 0.34), Vector3(0.0, 0.27, 0.0), mat_trim)
	# Crest plume
	_add_box(head, "PlumeBase", Vector3(0.08, 0.12, 0.26), Vector3(0.0, 0.36, -0.03), mat_cloth)
	_add_box(head, "PlumeTail", Vector3(0.07, 0.16, 0.20), Vector3(0.0, 0.32, -0.18), mat_cloth)

	# Pauldrons & Arms posed cleanly for the exact mid-parry blade-on-blade X-clash!
	var arm_r := Node3D.new()
	arm_r.name = "SwordArm"
	arm_r.position = Vector3(0.31, 0.50, 0.02)
	if is_defender:
		# Raised forward-and-up to catch the attacker's overhead cleave!
		arm_r.rotation_degrees = Vector3(-104.0, 14.0, -14.0)
	else:
		# Committed overhead cleave driving down onto defender's parrying blade!
		arm_r.rotation_degrees = Vector3(-116.0, -14.0, 12.0)
	torso.add_child(arm_r)
	_add_box(arm_r, "PauldronR", Vector3(0.22, 0.20, 0.24), Vector3(0.04, 0.02, 0.0), mat_steel)
	_add_box(arm_r, "PauldronTrimR", Vector3(0.23, 0.05, 0.25), Vector3(0.04, -0.06, 0.0), mat_trim)
	_add_box(arm_r, "RerebraceR", Vector3(0.15, 0.30, 0.15), Vector3(0.02, -0.18, 0.0), mat_steel)
	_add_box(arm_r, "VambraceR", Vector3(0.14, 0.30, 0.14), Vector3(0.02, -0.44, 0.06), mat_dark_steel)
	_add_box(arm_r, "GauntletR", Vector3(0.14, 0.14, 0.15), Vector3(0.02, -0.62, 0.09), mat_trim)

	# Medieval Cross-Hilted Sword angled forward-and-up so both blades meet in a crisp X-cross!
	var sword := Node3D.new()
	sword.name = "Sword"
	sword.position = Vector3(0.02, -0.64, 0.11)
	if is_defender:
		sword.rotation_degrees = Vector3(148.0, 8.0, 22.0)
	else:
		sword.rotation_degrees = Vector3(166.0, -10.0, -24.0)
	arm_r.add_child(sword)
	var blade_len := 0.96 if is_defender else 1.12
	_add_box(sword, "Pommel", Vector3(0.07, 0.07, 0.07), Vector3(0.0, -0.18, 0.0), mat_trim)
	_add_box(sword, "Grip", Vector3(0.045, 0.18, 0.045), Vector3(0.0, -0.08, 0.0), mat_leather)
	_add_box(sword, "Crossguard", Vector3(0.26, 0.045, 0.055), Vector3(0.0, 0.02, 0.0), mat_trim)
	_add_box(sword, "BladeCore", Vector3(0.065, blade_len, 0.022), Vector3(0.0, 0.04 + blade_len * 0.5, 0.0), mat_blade)
	_add_box(sword, "BladeTip", Vector3(0.042, 0.14, 0.018), Vector3(0.0, 0.04 + blade_len + 0.06, 0.0), mat_blade)

	# Off-hand Arm (Defender raises heater shield / buckler; Attacker braces forward)
	var arm_l := Node3D.new()
	arm_l.name = "OffArm"
	arm_l.position = Vector3(-0.31, 0.50, 0.02)
	if is_defender:
		arm_l.rotation_degrees = Vector3(-68.0, -34.0, 18.0)
	else:
		arm_l.rotation_degrees = Vector3(-92.0, 42.0, -12.0)
	torso.add_child(arm_l)
	_add_box(arm_l, "PauldronL", Vector3(0.22, 0.20, 0.24), Vector3(-0.04, 0.02, 0.0), mat_steel)
	_add_box(arm_l, "PauldronTrimL", Vector3(0.23, 0.05, 0.25), Vector3(-0.04, -0.06, 0.0), mat_trim)
	_add_box(arm_l, "RerebraceL", Vector3(0.15, 0.30, 0.15), Vector3(-0.02, -0.18, 0.0), mat_steel)
	_add_box(arm_l, "VambraceL", Vector3(0.14, 0.30, 0.14), Vector3(-0.02, -0.44, 0.05), mat_dark_steel)
	_add_box(arm_l, "GauntletL", Vector3(0.14, 0.14, 0.15), Vector3(-0.02, -0.62, 0.08), mat_trim)

	if is_defender:
		var shield := Node3D.new()
		shield.name = "HeaterShield"
		shield.position = Vector3(-0.08, -0.46, 0.12)
		shield.rotation_degrees = Vector3(12.0, -32.0, 14.0)
		arm_l.add_child(shield)
		_add_box(shield, "ShieldBody", Vector3(0.42, 0.54, 0.055), Vector3.ZERO, mat_cloth)
		_add_box(shield, "ShieldRimTop", Vector3(0.45, 0.05, 0.068), Vector3(0.0, 0.25, 0.0), mat_trim)
		_add_box(shield, "ShieldRimBot", Vector3(0.32, 0.10, 0.068), Vector3(0.0, -0.26, 0.0), mat_trim)
		_add_box(shield, "ShieldBoss", Vector3(0.13, 0.13, 0.09), Vector3(0.0, 0.04, 0.03), mat_trim)

	return root_n


static func _pbr_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _emissive_mat(col: Color, energy: float, alpha: float = 1.0, double_sided: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.roughness = 0.2
	m.metallic = 0.0
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	if double_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _add_box(parent: Node3D, node_name: String, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


# ==============================================================================
# 3. Procedural 3D Directional Guard Telegraph Arcs & Colour-Blind Badges
# ==============================================================================

func _build_directional_telegraph_arcs() -> void:
	_telegraph_root = Node3D.new()
	_telegraph_root.name = "DirectionalTelegraphRoot"
	_vfx_root.add_child(_telegraph_root)

	# Defender floor directional guard arc wedge (LEFT / PARRY READY — cyan-blue + gold highlight)
	var def_wedge := MeshInstance3D.new()
	def_wedge.name = "DefenderGuardFloorArc"
	def_wedge.mesh = _build_arc_wedge_mesh(0.56, 0.88, -0.82, 0.82, 20, 0.022)
	def_wedge.position = Vector3(-0.74, 0.03, 0.14)
	def_wedge.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	def_wedge.material_override = _emissive_mat(Color("#56c4f8"), 1.35, 0.68)
	_telegraph_root.add_child(def_wedge)

	# Defender raised vertical parry shield-arc ring
	var shield_arc := MeshInstance3D.new()
	shield_arc.name = "DefenderParryShieldArc"
	shield_arc.mesh = _build_arc_wedge_mesh(0.32, 0.39, -0.95, 0.95, 22, 0.022)
	shield_arc.position = Vector3(-0.18, 1.36, 0.10)
	shield_arc.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	shield_arc.material_override = _emissive_mat(Color("#ffd966"), 1.65, 0.72)
	_telegraph_root.add_child(shield_arc)

	# Attacker floor directional telegraph arc wedge (HIGH OVERHEAD — warm amber-orange)
	var atk_wedge := MeshInstance3D.new()
	atk_wedge.name = "AttackerTelegraphFloorArc"
	atk_wedge.mesh = _build_arc_wedge_mesh(0.56, 0.90, -0.78, 0.78, 20, 0.022)
	atk_wedge.position = Vector3(0.78, 0.03, 0.02)
	atk_wedge.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	atk_wedge.material_override = _emissive_mat(Color("#f48c36"), 1.45, 0.68)
	_telegraph_root.add_child(atk_wedge)

	# Colour-blind-safe floating 3D geometric badges cleanly framed above each knight's helm!
	_badge_defender = MeshInstance3D.new()
	_badge_defender.name = "DefenderShapeBadge"
	_badge_defender.mesh = build_shape_badge_mesh("chevron_left", 0.135, 0.032)
	_badge_defender.position = Vector3(-0.92, 2.08, 0.14)
	_badge_defender.material_override = _emissive_mat(Color("#56d0ff"), 1.35, 0.94)
	_telegraph_root.add_child(_badge_defender)

	_badge_attacker = MeshInstance3D.new()
	_badge_attacker.name = "AttackerShapeBadge"
	_badge_attacker.mesh = build_shape_badge_mesh("triangle_up", 0.14, 0.032)
	_badge_attacker.position = Vector3(0.96, 2.10, 0.02)
	_badge_attacker.material_override = _emissive_mat(Color("#ffd166"), 1.40, 0.95)
	_telegraph_root.add_child(_badge_attacker)


static func _build_arc_wedge_mesh(
	r_inner: float,
	r_outer: float,
	angle_start: float,
	angle_end: float,
	segments: int,
	thickness: float
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := maxi(4, segments)
	var half_t := thickness * 0.5
	for i in segs:
		var a0 := lerpf(angle_start, angle_end, float(i) / float(segs))
		var a1 := lerpf(angle_start, angle_end, float(i + 1) / float(segs))
		var p00 := Vector3(sin(a0) * r_inner, half_t, cos(a0) * r_inner)
		var p01 := Vector3(sin(a0) * r_outer, half_t, cos(a0) * r_outer)
		var p10 := Vector3(sin(a1) * r_inner, half_t, cos(a1) * r_inner)
		var p11 := Vector3(sin(a1) * r_outer, half_t, cos(a1) * r_outer)
		# Top face
		st.set_normal(Vector3.UP)
		st.add_vertex(p00); st.add_vertex(p01); st.add_vertex(p11)
		st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p10)
		# Outer rim face
		var b01 := Vector3(p01.x, -half_t, p01.z)
		var b11 := Vector3(p11.x, -half_t, p11.z)
		var nrm := Vector3(sin((a0 + a1) * 0.5), 0.0, cos((a0 + a1) * 0.5)).normalized()
		st.set_normal(nrm)
		st.add_vertex(p01); st.add_vertex(b01); st.add_vertex(b11)
		st.add_vertex(p01); st.add_vertex(b11); st.add_vertex(p11)
	return st.commit()


## Builds a crisp extruded 3D geometric badge mesh for every G-33 colour-blind telegraph glyph.
static func build_shape_badge_mesh(shape_glyph: String, radius: float = 0.22, depth: float = 0.04) -> ArrayMesh:
	var poly := PackedVector2Array()
	match shape_glyph:
		"triangle_up":
			poly = PackedVector2Array([
				Vector2(0.0, radius),
				Vector2(-radius * 0.92, -radius * 0.72),
				Vector2(radius * 0.92, -radius * 0.72),
			])
		"chevron_left":
			poly = PackedVector2Array([
				Vector2(-radius, 0.0),
				Vector2(radius * 0.35, radius * 0.92),
				Vector2(radius * 0.85, radius * 0.92),
				Vector2(-radius * 0.15, 0.0),
				Vector2(radius * 0.85, -radius * 0.92),
				Vector2(radius * 0.35, -radius * 0.92),
			])
		"chevron_right":
			poly = PackedVector2Array([
				Vector2(radius, 0.0),
				Vector2(-radius * 0.35, -radius * 0.92),
				Vector2(-radius * 0.85, -radius * 0.92),
				Vector2(radius * 0.15, 0.0),
				Vector2(-radius * 0.85, radius * 0.92),
				Vector2(-radius * 0.35, radius * 0.92),
			])
		"diamond_thrust":
			poly = PackedVector2Array([
				Vector2(0.0, radius * 1.12),
				Vector2(radius * 0.74, 0.0),
				Vector2(0.0, -radius * 1.12),
				Vector2(-radius * 0.74, 0.0),
			])
		"octagon_unblockable":
			for i in 8:
				var a := (float(i) + 0.5) * TAU / 8.0
				poly.append(Vector2(cos(a) * radius, sin(a) * radius))
		"star_arcane":
			for i in 12:
				var a := float(i) * TAU / 12.0
				var r := radius * (1.08 if (i & 1) == 0 else 0.48)
				poly.append(Vector2(cos(a) * r, sin(a) * r))
		_:
			poly = PackedVector2Array([
				Vector2(0.0, radius),
				Vector2(-radius * 0.85, -radius * 0.75),
				Vector2(radius * 0.85, -radius * 0.75),
			])

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := depth * 0.5
	var n := poly.size()
	var indices := Geometry2D.triangulate_polygon(poly)
	if indices.size() >= 3:
		for ti in range(0, indices.size(), 3):
			var p0 := poly[indices[ti]]
			var p1 := poly[indices[ti + 1]]
			var p2 := poly[indices[ti + 2]]
			st.set_normal(Vector3(0.0, 0.0, 1.0))
			st.add_vertex(Vector3(p0.x, p0.y, hz))
			st.add_vertex(Vector3(p1.x, p1.y, hz))
			st.add_vertex(Vector3(p2.x, p2.y, hz))
			st.set_normal(Vector3(0.0, 0.0, -1.0))
			st.add_vertex(Vector3(p0.x, p0.y, -hz))
			st.add_vertex(Vector3(p2.x, p2.y, -hz))
			st.add_vertex(Vector3(p1.x, p1.y, -hz))

	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var edge := (b - a).normalized()
		var nrm := Vector3(edge.y, -edge.x, 0.0).normalized()
		st.set_normal(nrm)
		var f0 := Vector3(a.x, a.y, hz)
		var f1 := Vector3(b.x, b.y, hz)
		var k0 := Vector3(a.x, a.y, -hz)
		var k1 := Vector3(b.x, b.y, -hz)
		st.add_vertex(f0); st.add_vertex(k0); st.add_vertex(k1)
		st.add_vertex(f0); st.add_vertex(k1); st.add_vertex(f1)

	return st.commit()


# ==============================================================================
# 4. Golden Steel-on-Plate Parry Spark Burst & Shockwave Ring
# ==============================================================================

func _build_parry_spark_burst() -> void:
	_spark_root = Node3D.new()
	_spark_root.name = "ParrySparkBurstRoot"
	_spark_root.position = CLASH_POINT
	_vfx_root.add_child(_spark_root)

	# White-gold impact flash core
	_parry_core = MeshInstance3D.new()
	_parry_core.name = "ParryFlashCore"
	var core_sphere := SphereMesh.new()
	core_sphere.radius = 0.055
	core_sphere.height = 0.11
	core_sphere.radial_segments = 16
	core_sphere.rings = 10
	_parry_core.mesh = core_sphere
	_parry_core.material_override = _emissive_mat(Color("#fff9d2"), 2.8, 0.94)
	_spark_root.add_child(_parry_core)

	# Dynamic golden clash point light illuminating both knights' steel armour!
	_parry_light = OmniLight3D.new()
	_parry_light.name = "ParryClashLight"
	_parry_light.light_color = Color("#ffd56a")
	_parry_light.light_energy = 2.4
	_parry_light.omni_range = 3.8
	_parry_light.omni_attenuation = 1.6
	_spark_root.add_child(_parry_light)

	# Concentric expanding golden shockwave rings perpendicular to camera/clash plane
	_shockwave_ring = MeshInstance3D.new()
	_shockwave_ring.name = "ParryShockwaveRingInner"
	_shockwave_ring.mesh = _build_ring_mesh(0.18, 0.215, 36, 0.015)
	_shockwave_ring.rotation_degrees = Vector3(84.0, 8.0, 0.0)
	_shockwave_ring.material_override = _emissive_mat(Color("#ffe584"), 2.1, 0.78)
	_spark_root.add_child(_shockwave_ring)

	_shockwave_ring_outer = MeshInstance3D.new()
	_shockwave_ring_outer.name = "ParryShockwaveRingOuter"
	_shockwave_ring_outer.mesh = _build_ring_mesh(0.33, 0.355, 42, 0.012)
	_shockwave_ring_outer.rotation_degrees = Vector3(84.0, 8.0, 0.0)
	_shockwave_ring_outer.material_override = _emissive_mat(Color("#ff9d36"), 1.65, 0.54)
	_spark_root.add_child(_shockwave_ring_outer)

	# 40 deterministic radial steel-on-plate spark needles (RealmRng only!)
	var spark_mesh := _build_spark_shard_mesh()
	var mat_gold := _emissive_mat(Color("#ffec8c"), 2.8, 0.95)
	var mat_amber := _emissive_mat(Color("#ff9b2e"), 2.4, 0.88)
	var mat_white := _emissive_mat(Color("#ffffff"), 3.2, 0.96)

	for i in 40:
		var u_az := RealmRng.draw_f01(arena_seed, i, RealmRng.STREAM_POL_BATTLE, 701, 0)
		var u_el := RealmRng.draw_f01(arena_seed, i, RealmRng.STREAM_POL_BATTLE, 702, 0)
		var u_rad := RealmRng.draw_f01(arena_seed, i, RealmRng.STREAM_POL_BATTLE, 703, 0)
		var u_len := RealmRng.draw_f01(arena_seed, i, RealmRng.STREAM_POL_BATTLE, 704, 0)

		var az := u_az * TAU
		var el := -0.35 + u_el * 1.45
		var dir := Vector3(cos(el) * cos(az), sin(el), cos(el) * sin(az)).normalized()
		var dist := 0.10 + u_rad * 0.52

		var sp := MeshInstance3D.new()
		sp.name = "ParrySpark_%d" % i
		sp.mesh = spark_mesh
		var up_v := Vector3.UP if (not dir.is_equal_approx(Vector3.UP) and not dir.is_equal_approx(Vector3.DOWN)) else Vector3.RIGHT
		var b := Basis.looking_at(dir, up_v).scaled(Vector3(0.65 + u_len * 0.45, 0.65 + u_len * 0.45, 0.55 + u_len * 1.25))
		sp.transform = Transform3D(b, dir * dist)
		sp.material_override = mat_white if (i % 5 == 0) else (mat_gold if (i % 2 == 0) else mat_amber)
		_spark_root.add_child(sp)

		_spark_entries.append({
			"node": sp,
			"base_pos": dir * dist,
			"dir": dir,
			"speed": 0.45 + u_rad * 1.15,
			"phase": u_az,
		})


static func _build_ring_mesh(r_in: float, r_out: float, segs: int, thick: float) -> ArrayMesh:
	return _build_arc_wedge_mesh(r_in, r_out, 0.0, TAU, segs, thick)


static func _build_spark_shard_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(0.0, 0.0, -0.14)
	var tail := Vector3(0.0, 0.0, 0.08)
	var w := 0.015
	var m0 := Vector3(w, 0.0, 0.0)
	var m1 := Vector3(0.0, w, 0.0)
	var m2 := Vector3(-w, 0.0, 0.0)
	var m3 := Vector3(0.0, -w, 0.0)
	var ring := [m0, m1, m2, m3]
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		st.set_normal((a + b).normalized())
		st.add_vertex(tip); st.add_vertex(a); st.add_vertex(b)
		st.add_vertex(tail); st.add_vertex(b); st.add_vertex(a)
	return st.commit()


# ==============================================================================
# 5. Poise / Stagger Shock Halo & Swept Curved Weapon Trail Ribbons
# ==============================================================================

func _build_poise_stagger_halo() -> void:
	_poise_halo_root = Node3D.new()
	_poise_halo_root.name = "PoiseStaggerHaloRoot"
	_poise_halo_root.position = Vector3(0.78, 1.88, 0.02)
	_vfx_root.add_child(_poise_halo_root)

	# Three fractured stagger arcs orbiting the parried attacker's helm
	var mat_halo := _emissive_mat(Color("#ffbb44"), 1.8, 0.82)
	for i in 3:
		var a0 := float(i) * (TAU / 3.0) + 0.14
		var a1 := a0 + (TAU / 3.0) - 0.34
		var arc := MeshInstance3D.new()
		arc.name = "PoiseArc_%d" % i
		arc.mesh = _build_arc_wedge_mesh(0.28, 0.36, a0, a1, 12, 0.026)
		arc.material_override = mat_halo
		_poise_halo_root.add_child(arc)

	# Small floating shatter diamonds signifying exposed riposte window
	var shard_m := build_shape_badge_mesh("diamond_thrust", 0.055, 0.025)
	var mat_diamond := _emissive_mat(Color("#ffe888"), 3.2, 0.92)
	for j in 3:
		var ang := float(j) * (TAU / 3.0) + 0.6
		var sh := MeshInstance3D.new()
		sh.name = "StaggerDiamond_%d" % j
		sh.mesh = shard_m
		sh.position = Vector3(sin(ang) * 0.39, 0.04, cos(ang) * 0.39)
		sh.material_override = mat_diamond
		_poise_halo_root.add_child(sh)


func _build_weapon_trail_ribbons() -> void:
	_trail_root = Node3D.new()
	_trail_root.name = "WeaponTrailRibbonsRoot"
	_vfx_root.add_child(_trail_root)

	# Attacker sleek translucent overhead cleave ribbon curving gracefully into the clash
	var atk_trail := MeshInstance3D.new()
	atk_trail.name = "AttackerCleaveRibbon"
	atk_trail.mesh = _build_swept_ribbon_mesh(
		Vector3(0.28, 1.32, 0.04),
		0.56,
		0.68,
		0.20,
		1.65,
		22,
		Color("#ff9038", 0.42),
		Color("#ffcf68", 0.03)
	)
	atk_trail.rotation_degrees = Vector3(6.0, -14.0, 12.0)
	atk_trail.material_override = _vertex_alpha_emissive_mat(1.0)
	_trail_root.add_child(atk_trail)

	# Defender crisp translucent silver-cyan counter-parry arc sweeping up into the clash
	var def_trail := MeshInstance3D.new()
	def_trail.name = "DefenderParryRibbon"
	def_trail.mesh = _build_swept_ribbon_mesh(
		Vector3(-0.28, 1.18, 0.12),
		0.46,
		0.57,
		-0.75,
		0.65,
		20,
		Color("#68d0ff", 0.40),
		Color("#d8f4ff", 0.03)
	)
	def_trail.rotation_degrees = Vector3(-6.0, 16.0, -10.0)
	def_trail.material_override = _vertex_alpha_emissive_mat(1.0)
	_trail_root.add_child(def_trail)


static func _build_swept_ribbon_mesh(
	origin: Vector3,
	r_in: float,
	r_out: float,
	a_start: float,
	a_end: float,
	segs: int,
	col_head: Color,
	col_tail: Color
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := lerpf(a_start, a_end, t0)
		var a1 := lerpf(a_start, a_end, t1)
		var c0 := col_tail.lerp(col_head, t0)
		var c1 := col_tail.lerp(col_head, t1)
		var p00 := origin + Vector3(cos(a0) * r_in, sin(a0) * r_in, 0.0)
		var p01 := origin + Vector3(cos(a0) * r_out, sin(a0) * r_out, 0.0)
		var p10 := origin + Vector3(cos(a1) * r_in, sin(a1) * r_in, 0.0)
		var p11 := origin + Vector3(cos(a1) * r_out, sin(a1) * r_out, 0.0)
		st.set_normal(Vector3(0.0, 0.0, 1.0))
		st.set_color(c0); st.add_vertex(p00)
		st.set_color(c0); st.add_vertex(p01)
		st.set_color(c1); st.add_vertex(p11)
		st.set_color(c0); st.add_vertex(p00)
		st.set_color(c1); st.add_vertex(p11)
		st.set_color(c1); st.add_vertex(p10)
	return st.commit()


static func _vertex_alpha_emissive_mat(energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(energy, energy, energy, 1.0)
	return m


# ==============================================================================
# 6. Dynamic State Sync & Deterministic VFX Step
# ==============================================================================

func apply_combat_state(clash_result: Dictionary, attacker_desc: Dictionary = {}, defender_guard_arc: String = "LEFT") -> void:
	if not is_built:
		return
	var outcome := String(clash_result.get("outcome", "PERFECT_PARRY"))
	var hitstop_t := int(clash_result.get("hitstop_ticks", 0))
	hitstop_freeze_s = float(hitstop_t) / 60.0

	if not attacker_desc.is_empty():
		var glyph := String(attacker_desc.get("shape_glyph", "triangle_up"))
		if glyph != "" and is_instance_valid(_badge_attacker):
			_badge_attacker.mesh = build_shape_badge_mesh(glyph, 0.15, 0.035)
			var col := Color.html(String(attacker_desc.get("accent_hex", "#ffd166")))
			_badge_attacker.material_override = _emissive_mat(col, 1.50, 0.95)
		active_telegraph_arc = String(attacker_desc.get("arc", active_telegraph_arc))

	var def_spec: Dictionary = CombatFeelDirector.TELEGRAPH_SPECS.get(defender_guard_arc, {})
	if not def_spec.is_empty() and is_instance_valid(_badge_defender):
		_badge_defender.mesh = build_shape_badge_mesh(String(def_spec["shape_glyph"]), 0.14, 0.035)
		active_guard_arc = defender_guard_arc

	var is_parry := (outcome == "PERFECT_PARRY")
	var is_break := (outcome == "GUARD_BREAK") or bool(clash_result.get("poise_broken", false))
	parry_intensity = 1.15 if is_parry else (1.0 if is_break else 0.72)

	if is_instance_valid(_poise_halo_root):
		_poise_halo_root.visible = is_parry or is_break
	if is_instance_valid(_parry_light):
		_parry_light.light_energy = 2.4 * parry_intensity


func step_vfx(delta: float) -> void:
	if not is_built or delta <= 0.0 or not is_finite(delta):
		return
	elapsed_s += delta

	# Warm deterministic firelight flicker on courtyard braziers
	for bi in _brazier_lights.size():
		var ol := _brazier_lights[bi]
		if is_instance_valid(ol):
			var wave := sin(elapsed_s * 7.5 + float(bi) * 1.7) * 0.18 + cos(elapsed_s * 11.3 + float(bi)) * 0.10
			ol.light_energy = 2.65 + wave

	if hitstop_freeze_s > 0.0:
		hitstop_freeze_s = maxf(0.0, hitstop_freeze_s - delta)
		return

	if is_instance_valid(_poise_halo_root):
		_poise_halo_root.rotation.y = elapsed_s * 1.45

	if is_instance_valid(_shockwave_ring):
		var s := 1.0 + 0.12 * sin(elapsed_s * 4.2)
		_shockwave_ring.scale = Vector3(s, s, s)
	if is_instance_valid(_shockwave_ring_outer):
		var so := 1.0 + 0.18 * sin(elapsed_s * 3.1 + 0.9)
		_shockwave_ring_outer.scale = Vector3(so, so, so)

	for entry: Dictionary in _spark_entries:
		var sp: MeshInstance3D = entry["node"]
		if is_instance_valid(sp):
			var dir: Vector3 = entry["dir"]
			var base_p: Vector3 = entry["base_pos"]
			var spd: float = float(entry["speed"])
			var ph: float = float(entry["phase"])
			var pulse := fmod(elapsed_s * spd + ph, 1.0)
			sp.position = base_p + dir * (pulse * 0.24) + Vector3(0.0, -0.14 * pulse * pulse, 0.0)
