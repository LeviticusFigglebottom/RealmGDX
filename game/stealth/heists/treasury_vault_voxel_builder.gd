class_name TreasuryVaultVoxelBuilder
extends Node3D
## Atmospheric Barony-Scale (1/16 m) 3D Midnight Medieval Noble's Treasury Vault Builder (`RealmGDX`).
##
## Features:
##   - Ribbed Gothic limestone vaulted gallery built with `VoxelVolume` + `VoxelPalette`:
##     dark oak parquet floor, royal crimson velvet runner carpet (matte `Surface.CLOTH` §3.4),
##     iron-barred treasury bullion alcove, octagonal limestone pillars casting deep indigo shadows,
##     creaking oak flank & broken glass shards, and flickering brass wall sconces casting warm
##     amber chiaroscuro light pools.
##   - Carved oak & ashlar pedestal holding an iron-banded gilded guild strongbox with gleaming
##     brass lockplate, plus a coiled floor tripwire & miniature crossbow trap rigged beside it.
##   - Articulated hooded rogue crouched low in pillar shadow working the strongbox lock with a
##     glowing 3D radial lockpick tension ring & pin-tumbler arc.
##   - Articulated patrolling halberd watchman with brass lantern, translucent geometric amber
##     sight-cone wedge, and concentric acoustic sound-ripple rings across the floor.
##   - Procedural 3D G-33 colour-blind-safe stealth glyph meshes (`closed_crescent_hidden`,
##     `half_diamond_caution`, `open_eye_spotted`, `concentric_ear_heard`, `warning_triangle_trap`).
##   - 100% deterministic (`RealmRng` only, ZERO raw engine RNG); clean `clear_vault()` teardown
##     with 0 leaked orphan nodes.

const VOX_SCALE := 1.0 / 16.0
const LOT_W := 144
const LOT_H := 76
const LOT_D := 128
const GROUND_Y := 6

const PEDESTAL_WORLD := Vector3(-0.74, 0.0, -0.18)
const ROGUE_WORLD := Vector3(-1.44, 0.0, 0.14)
const WATCHMAN_WORLD := Vector3(1.26, 0.0, -0.46)
const TRAP_CROSSBOW_WORLD := Vector3(0.46, 0.0, 0.62)
const TRAP_ANCHOR_WORLD := Vector3(-0.34, 0.0, 0.78)

const VAULT_PALETTE := [
	[&"limestone",      ["#686c78", "#585c68", "#787c86", "#4c505c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"rib_stone",      ["#84868e", "#72747c", "#94969e"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"shadow_stone",   ["#2e3240", "#242734", "#3a3f4e"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"mortar",         ["#1d1f28", "#151720"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"dark_oak",       ["#4c3220", "#3c2617", "#5c3d28", "#301d11"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"walnut",         ["#382214", "#2b1a0f", "#462c1a"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"creak_oak",      ["#724c2a", "#5f3e20", "#825832"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"velvet_crimson", ["#781c26", "#8c2430", "#62141c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"velvet_gold",    ["#c69a34", "#d8ae46", "#a47c24"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"banner_indigo",  ["#1c2852", "#26366a", "#141c3c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"iron",           ["#343942", "#262a32", "#464c58"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",          ["#cfa036", "#b28626", "#e4b84e"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"gold_bullion",   ["#f0c448", "#d8aa30", "#ffe078"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"silver_stack",   ["#bcc8d6", "#9aa8b8", "#dce6f2"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"water_gutter",   ["#1a3244", "#24445c"],                       0.0, false, VoxelPalette.Surface.STONE],
	[&"glass_shard",    ["#9ce0f4", "#c8f2ff", "#6cb8d4"],            0.0, true,  VoxelPalette.Surface.STONE],
	[&"sconce_ember",   ["#ff8422", "#ffaa30", "#ffe46c"],            0.0, true,  VoxelPalette.Surface.STONE],
	[&"sconce_flame",   ["#ffc642", "#fff298", "#ff7218"],            0.0, true,  VoxelPalette.Surface.STONE],
]

var vault_seed: int = 86068606
var is_built: bool = false
var elapsed_s: float = 0.0

var _use_voxel_shaders: bool = false
var _voxel_mat: Material = null
var _voxel_glow_mat: Material = null

var _arch_root: Node3D = null
var _props_root: Node3D = null
var _actors_root: Node3D = null
var _vfx_root: Node3D = null

var _rogue_rig: Node3D = null
var _watchman_rig: Node3D = null
var _strongbox_node: Node3D = null
var _tripwire_node: Node3D = null
var _lock_ring_root: Node3D = null
var _sight_cone_node: Node3D = null
var _trap_badge_node: Node3D = null

var _sconce_lights: Array[Dictionary] = []      # {light: OmniLight3D, base_energy: float, phase: float}
var _sound_ripples: Array[Dictionary] = []      # {mesh: MeshInstance3D, base_r: float, max_r: float, phase: float}


func build_vault(p_seed: int = 86068606, config: Dictionary = {}) -> Dictionary:
	clear_vault()
	vault_seed = p_seed
	elapsed_s = 0.0
	_use_voxel_shaders = bool(config.get("use_voxel_shaders", false))

	_prepare_voxel_materials()

	_arch_root = Node3D.new()
	_arch_root.name = "VaultArchitectureRoot"
	add_child(_arch_root)

	_props_root = Node3D.new()
	_props_root.name = "VaultPropsRoot"
	add_child(_props_root)

	_actors_root = Node3D.new()
	_actors_root.name = "VaultActorsRoot"
	add_child(_actors_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "VaultStealthVfxRoot"
	add_child(_vfx_root)

	var vox_stats := _build_voxel_treasury_hall()
	_build_pedestal_and_gilded_strongbox()
	_build_tripwire_crossbow_trap()
	_build_hooded_rogue()
	_build_patrolling_halberd_watchman()
	_build_lockpick_tension_ring_3d()
	_build_watchman_sight_cone_3d()
	_build_acoustic_sound_ripples_3d()

	is_built = true
	return {
		"ok": true,
		"seed": vault_seed,
		"vault_chunks": int(vox_stats["chunks"]),
		"sconce_lights": _sconce_lights.size(),
		"sound_ripples": _sound_ripples.size(),
		"total_nodes": count_subtree_nodes(),
		"pedestal_pos": PEDESTAL_WORLD,
		"rogue_pos": ROGUE_WORLD,
		"watchman_pos": WATCHMAN_WORLD,
	}


func step_fx(delta: float) -> void:
	if not is_built or not is_finite(delta) or delta <= 0.0:
		return
	elapsed_s += delta

	# Deterministic flickering amber sconces
	for s: Dictionary in _sconce_lights:
		var ol: OmniLight3D = s["light"]
		if is_instance_valid(ol):
			var ph := float(s["phase"])
			var base_e := float(s["base_energy"])
			var flick := 1.0 + 0.09 * sin(elapsed_s * 7.4 + ph) + 0.05 * cos(elapsed_s * 13.1 + ph * 1.7)
			ol.light_energy = base_e * flick

	# Subtle rotational pulse on 3D radial lockpick tension ring
	if is_instance_valid(_lock_ring_root):
		_lock_ring_root.rotation.z = sin(elapsed_s * 2.2) * 0.14

	# Gentle bob on floating trap warning triangle badge
	if is_instance_valid(_trap_badge_node):
		_trap_badge_node.position.y = 0.44 + 0.03 * sin(elapsed_s * 3.1)

	# Concentric acoustic sound ripple ring subtle breathing
	for r: Dictionary in _sound_ripples:
		var mi: MeshInstance3D = r["mesh"]
		if is_instance_valid(mi):
			var ph := float(r["phase"])
			var cycle := fposmod(elapsed_s * 0.45 + ph, 1.0)
			var sc := lerpf(0.82, 1.18, cycle)
			mi.scale = Vector3(sc, 1.0, sc)


func clear_vault() -> void:
	_sconce_lights.clear()
	_sound_ripples.clear()
	_arch_root = null
	_props_root = null
	_actors_root = null
	_vfx_root = null
	_rogue_rig = null
	_watchman_rig = null
	_strongbox_node = null
	_tripwire_node = null
	_lock_ring_root = null
	_sight_cone_node = null
	_trap_badge_node = null
	_voxel_mat = null
	_voxel_glow_mat = null

	var kids := get_children()
	for ch: Node in kids:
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
		sm.set_shader_parameter(&"sky_floor", 0.18)   # Deep midnight vault shadows!
		_voxel_mat = sm
	else:
		var std := StandardMaterial3D.new()
		std.vertex_color_use_as_albedo = true
		std.roughness = 0.86
		std.metallic = 0.05
		_voxel_mat = std

	if _use_voxel_shaders and ResourceLoader.exists("res://shaders/voxel_glow.gdshader"):
		var gm := ShaderMaterial.new()
		gm.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader")
		gm.set_shader_parameter(&"energy", 2.15)
		_voxel_glow_mat = gm
	else:
		var gstd := StandardMaterial3D.new()
		gstd.vertex_color_use_as_albedo = true
		gstd.emission_enabled = true
		gstd.emission = Color("#ffa834")
		gstd.emission_energy_multiplier = 2.6
		gstd.roughness = 0.42
		_voxel_glow_mat = gstd


# ==============================================================================
# 1. Ribbed Limestone Vaulted Gallery, Parquet Floor, Runner & Wall Sconces
# ==============================================================================

func _build_voxel_treasury_hall() -> Dictionary:
	var pal := VoxelPalette.new(&"empty")
	for row: Array in VAULT_PALETTE:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))

	var vol := VoxelVolume.new()
	vol.create(Vector3i(LOT_W, LOT_H, LOT_D))
	pal.apply_to(vol)

	var cx := LOT_W / 2
	var cz := LOT_D / 2

	# 1. Subfloor + Herringbone Dark Oak Parquet + Crimson Velvet Runner Carpet + Acoustic Patches!
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(LOT_W - 1, GROUND_Y - 2, LOT_D - 1), _pick_pal(pal, &"mortar", 0))
	for z in LOT_D:
		for x in LOT_W:
			var h := RealmRng.draw_int_range(vault_seed, x * 193 + z * 829, RealmRng.STREAM_CNT_INTERIOR, 17, 0, 0, 99)
			var dx := x - cx
			var mat_id: int
			# Outer ashlar stone wall perimeter strip
			if x <= 14 or x >= LOT_W - 15 or z <= 14:
				mat_id = _pick_pal(pal, &"shadow_stone" if ((x + z) % 5 == 0) else &"limestone", h)
			# Shallow drainage stone channel on far right gallery border
			elif x >= LOT_W - 22 and x <= LOT_W - 16 and z >= 18 and z <= LOT_D - 14:
				mat_id = _pick_pal(pal, &"water_gutter", h)
			# Royal crimson velvet runner carpet down the central vault nave (with gold border)
			elif absi(dx) <= 13 and z >= 18 and z <= LOT_D - 10:
				if absi(dx) >= 12 or ((absi(dx) == 10) and ((z / 3) & 1) == 0):
					mat_id = _pick_pal(pal, &"velvet_gold", h)
				else:
					mat_id = _pick_pal(pal, &"velvet_crimson", h)
			# Weathered creaking oak flank patch on left-front floor
			elif x >= 24 and x <= 42 and z >= 82 and z <= 104:
				var seam := (x % 4 == 0)
				mat_id = _pick_pal(pal, &"mortar", 0) if seam else _pick_pal(pal, &"creak_oak", h)
			else:
				# Alternating herringbone dark oak & walnut parquet tiles
				var tile_x := x / 6
				var tile_z := z / 6
				var is_seam := (x % 6 == 0) or (z % 6 == 0)
				if is_seam:
					mat_id = _pick_pal(pal, &"mortar", h)
				elif ((tile_x + tile_z) & 1) == 0:
					mat_id = _pick_pal(pal, &"dark_oak", h)
				else:
					mat_id = _pick_pal(pal, &"walnut", h)
			vol.set_voxel(x, GROUND_Y - 1, z, mat_id)

	# Scatter glistening broken glass shards on left-front flank (visual acoustic tell!)
	for gi in 18:
		var gx := RealmRng.draw_int_range(vault_seed, 500 + gi, RealmRng.STREAM_CNT_INTERIOR, 31, 0, 26, 44)
		var gz := RealmRng.draw_int_range(vault_seed, 600 + gi, RealmRng.STREAM_CNT_INTERIOR, 32, 0, 84, 102)
		vol.set_voxel(gx, GROUND_Y, gz, _pick_pal(pal, &"glass_shard", gi))

	# 2. Rear Ashlar Treasury Wall + Grand Iron-Barred Bullion Vault Alcove
	vol.fill_box(Vector3i(6, GROUND_Y, 6), Vector3i(LOT_W - 7, GROUND_Y + 58, 12), _pick_pal(pal, &"shadow_stone", 0))
	# Carve recessed treasury vault niche in rear center
	vol.fill_box(Vector3i(cx - 24, GROUND_Y, 8), Vector3i(cx + 24, GROUND_Y + 34, 12), 0)
	# Rear alcove back stone wall with alternating limestone masonry
	for y in range(GROUND_Y, GROUND_Y + 36):
		for x in range(cx - 24, cx + 25):
			var ash := ((x / 5 + y / 3) & 1) == 0
			vol.set_voxel(x, y, 7, _pick_pal(pal, &"limestone" if ash else &"shadow_stone", x + y))
	# Carved Gothic pointed arch frame over treasury vault niche
	for x in range(cx - 26, cx + 27):
		var dx := absi(x - cx)
		var arch_y := GROUND_Y + 36 - int((float(dx * dx) / 676.0) * 12.0)
		vol.fill_box(Vector3i(x, arch_y, 11), Vector3i(x, GROUND_Y + 42, 13), _pick_pal(pal, &"rib_stone", x))
	# Heavy wrought-iron portcullis vault bars guarding the rear bullion stacks
	for bx in range(cx - 21, cx + 22, 5):
		vol.fill_box(Vector3i(bx, GROUND_Y, 12), Vector3i(bx, GROUND_Y + 33, 12), _pick_pal(pal, &"iron", bx))
	for by in [GROUND_Y + 10, GROUND_Y + 22]:
		vol.fill_box(Vector3i(cx - 23, by, 12), Vector3i(cx + 23, by, 12), _pick_pal(pal, &"iron", by))

	# Stacked Gold Bullion Pyramids, Silver Bars & Secondary Vault Coffers inside the rear alcove!
	_stamp_bullion_pile(vol, pal, Vector3i(cx - 14, GROUND_Y, 9), &"gold_bullion")
	_stamp_bullion_pile(vol, pal, Vector3i(cx, GROUND_Y, 9), &"gold_bullion")
	_stamp_bullion_pile(vol, pal, Vector3i(cx + 14, GROUND_Y, 9), &"silver_stack")

	# 3. Side Limestone Gallery Walls with Pointed Blind Arcades & Matte Noble Banners (§3.4)
	for side: int in [-1, 1]:
		var wx_in := 12 if side < 0 else LOT_W - 13
		var wx_out := 6 if side < 0 else LOT_W - 7
		var x0 := mini(wx_in, wx_out)
		var x1 := maxi(wx_in, wx_out)
		vol.fill_box(Vector3i(x0, GROUND_Y, 12), Vector3i(x1, GROUND_Y + 58, LOT_D - 18), _pick_pal(pal, &"shadow_stone", side + 2))
		# Chamfered stone wainscoting ledge
		var wain_x := wx_in + (1 if side < 0 else -1)
		vol.fill_box(Vector3i(wain_x, GROUND_Y, 13), Vector3i(wain_x, GROUND_Y + 10, LOT_D - 19), _pick_pal(pal, &"limestone", 1))
		# Vertical wall pilasters at z = 28, 54, 80, 102
		for pz: int in [28, 54, 80, 102]:
			vol.fill_box(Vector3i(wain_x, GROUND_Y, pz - 2), Vector3i(wain_x + (2 if side < 0 else -2), GROUND_Y + 48, pz + 2), _pick_pal(pal, &"rib_stone", pz))
		# Matte non-swaying noble indigo & gold house banners hanging between pilasters
		for bz: int in [41, 67]:
			var bx := wx_in + (2 if side < 0 else -2)
			vol.fill_box(Vector3i(bx, GROUND_Y + 34, bz - 5), Vector3i(bx, GROUND_Y + 34, bz + 5), _pick_pal(pal, &"brass", 0))
			for by in range(GROUND_Y + 15, GROUND_Y + 34):
				for dz in range(-4, 5):
					var trim := (absi(dz) == 4) or (by == GROUND_Y + 15) or (absi(dz) <= 1 and by >= GROUND_Y + 23 and by <= GROUND_Y + 28)
					if by == GROUND_Y + 15 and dz == 0:
						continue
					vol.set_voxel(bx, by, bz + dz, _pick_pal(pal, &"velvet_gold" if trim else &"banner_indigo", by + dz))

	# 4. Towering Octagonal Limestone Pillars (4 pillars creating dramatic chiaroscuro cover!)
	# Left-front pillar at vx=32, vz=66 (-2.50m, +0.12m) casts indigo shadow directly over rogue!
	var pillar_voxels := [
		Vector3i(32, GROUND_Y, 34),
		Vector3i(LOT_W - 33, GROUND_Y, 34),
		Vector3i(32, GROUND_Y, 68),
		Vector3i(LOT_W - 33, GROUND_Y, 68),
	]
	for pp: Vector3i in pillar_voxels:
		_stamp_octagonal_pillar(vol, pal, pp, 48)

	# 5. Ribbed Gothic Vault Arches Overhead (at z = 34 and z = 68, plus rear cornice z = 14)
	for rz: int in [14, 34, 68]:
		_stamp_vault_rib_arch(vol, pal, rz, cx)
	# Longitudinal vaulted ceiling ridge beam connecting rear to mid bay (leaves front open for camera!)
	vol.fill_box(Vector3i(cx - 3, GROUND_Y + 60, 12), Vector3i(cx + 3, GROUND_Y + 65, 72), _pick_pal(pal, &"rib_stone", 2))
	# Dark arched vault ceiling web over rear-to-mid bay
	for z in range(12, 72):
		for x in range(12, LOT_W - 12):
			var dx := float(x - cx) / float(cx - 12)
			var arch_h := GROUND_Y + 46 + int(round((1.0 - dx * dx) * 16.0))
			vol.fill_box(Vector3i(x, arch_h, z), Vector3i(x, mini(LOT_H - 1, arch_h + 2), z), _pick_pal(pal, &"shadow_stone", x + z))

	# 6. Raised Carved Stone Dais under the Guild Strongbox Pedestal (center-left)
	var ped_vx := int(round(PEDESTAL_WORLD.x / VOX_SCALE)) + cx
	var ped_vz := int(round(PEDESTAL_WORLD.z / VOX_SCALE)) + cz
	vol.fill_box(Vector3i(ped_vx - 11, GROUND_Y, ped_vz - 10), Vector3i(ped_vx + 11, GROUND_Y + 1, ped_vz + 10), _pick_pal(pal, &"limestone", 0))
	vol.fill_box(Vector3i(ped_vx - 9, GROUND_Y + 2, ped_vz - 8), Vector3i(ped_vx + 9, GROUND_Y + 2, ped_vz + 8), _pick_pal(pal, &"rib_stone", 1))

	# 7. Flickering Brass Wall & Pillar Sconces (warm amber pools vs midnight indigo shadow!)
	# Deliberately keep left-front pillar (32, 68) unlit so the rogue crouches in rich indigo shadow!
	var sconce_specs := [
		# Right-front pillar sconce (illuminates patrolling halberd watchman & sight-cone carpet!)
		{"vox": Vector3i(LOT_W - 38, GROUND_Y + 29, 68), "dir": Vector3i(-1, 0, 0), "energy": 2.35, "range": 6.2, "shadow": true, "phase": 0.4},
		# Rear-right pillar sconce (warm highlight across watchman's back & rear vault bars)
		{"vox": Vector3i(LOT_W - 38, GROUND_Y + 29, 34), "dir": Vector3i(-1, 0, 0), "energy": 1.95, "range": 6.0, "shadow": true, "phase": 1.8},
		# Rear-left pillar sconce (raking golden rim light on gilded strongbox & vault arches)
		{"vox": Vector3i(37, GROUND_Y + 29, 34), "dir": Vector3i(1, 0, 0), "energy": 1.75, "range": 5.8, "shadow": true, "phase": 3.2},
		# Right gallery wall sconce (mid-front warm amber fill)
		{"vox": Vector3i(LOT_W - 15, GROUND_Y + 28, 52), "dir": Vector3i(-1, 0, 0), "energy": 1.65, "range": 5.2, "shadow": false, "phase": 4.9},
	]
	for si in sconce_specs.size():
		var ss: Dictionary = sconce_specs[si]
		var sv: Vector3i = ss["vox"]
		var sdir: Vector3i = ss["dir"]
		_stamp_brass_sconce(vol, pal, sv, sdir)
		var wpos := _vox_to_world(Vector3(sv.x + sdir.x * 2, sv.y + 6, sv.z))
		var ol := OmniLight3D.new()
		ol.name = "BrassSconceLight_%d" % si
		ol.position = wpos
		ol.light_color = Color("#ff9836")
		ol.light_energy = float(ss["energy"])
		ol.omni_range = float(ss["range"])
		ol.omni_attenuation = 1.65
		ol.shadow_enabled = bool(ss["shadow"])
		ol.shadow_bias = 0.05
		_arch_root.add_child(ol)
		_sconce_lights.append({
			"light": ol,
			"base_energy": float(ss["energy"]),
			"phase": float(ss["phase"]),
		})

	# Cool midnight indigo rim light tucked high on the left (chiaroscuro shadow sculpting on rogue & stone ribs!)
	var moon_fill := OmniLight3D.new()
	moon_fill.name = "MidnightIndigoShadowRim"
	moon_fill.position = Vector3(-3.3, 3.2, 2.4)
	moon_fill.light_color = Color("#5886dc")
	moon_fill.light_energy = 1.65
	moon_fill.omni_range = 8.4
	moon_fill.omni_attenuation = 1.20
	moon_fill.shadow_enabled = false
	_arch_root.add_child(moon_fill)

	# Focused gentle amber key highlight on gilded strongbox lockplate & tripwire crossbow
	var lock_spot := OmniLight3D.new()
	lock_spot.name = "StrongboxLockGlimmer"
	lock_spot.position = PEDESTAL_WORLD + Vector3(0.60, 1.45, 0.95)
	lock_spot.light_color = Color("#ffc870")
	lock_spot.light_energy = 0.72
	lock_spot.omni_range = 3.4
	lock_spot.omni_attenuation = 1.60
	lock_spot.shadow_enabled = false
	_arch_root.add_child(lock_spot)

	vol.bake_sky()

	var offset := Vector3(-float(cx), -float(GROUND_Y), -float(cz))
	var chunks := vol.build_chunks(64, VOX_SCALE, offset, false)
	var mesh_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.name = "VaultChunk_%d" % mesh_count
			mi.mesh = m
			for si in m.get_surface_count():
				var sname := m.surface_get_name(si)
				mi.set_surface_override_material(si, _voxel_glow_mat if sname == "glow" else _voxel_mat)
			_arch_root.add_child(mi)
			mesh_count += 1

	return {"chunks": mesh_count}


func _stamp_octagonal_pillar(vol: VoxelVolume, pal: VoxelPalette, bp: Vector3i, h: int) -> void:
	# Moulded plinth base
	vol.fill_box(Vector3i(bp.x - 5, bp.y, bp.z - 5), Vector3i(bp.x + 5, bp.y + 4, bp.z + 5), _pick_pal(pal, &"limestone", 0))
	vol.fill_box(Vector3i(bp.x - 4, bp.y + 5, bp.z - 4), Vector3i(bp.x + 4, bp.y + 7, bp.z + 4), _pick_pal(pal, &"rib_stone", 1))
	# Octagonal fluted shaft
	for y in range(bp.y + 8, bp.y + h - 5):
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				if absi(dx) + absi(dz) <= 6:
					var col_g := &"rib_stone" if ((dx == 0 or dz == 0) and (y % 6 != 0)) else &"limestone"
					vol.set_voxel(bp.x + dx, y, bp.z + dz, _pick_pal(pal, col_g, y + dx))
	# Carved capital cornice
	vol.fill_box(Vector3i(bp.x - 5, bp.y + h - 5, bp.z - 5), Vector3i(bp.x + 5, bp.y + h, bp.z + 5), _pick_pal(pal, &"rib_stone", 2))


func _stamp_vault_rib_arch(vol: VoxelVolume, pal: VoxelPalette, rz: int, cx: int) -> void:
	for x in range(12, LOT_W - 12):
		var dx := float(x - cx) / float(cx - 12)
		var arch_y := GROUND_Y + 42 + int(round((1.0 - dx * dx) * 18.0))
		vol.fill_box(Vector3i(x, arch_y, rz - 2), Vector3i(x, mini(LOT_H - 1, arch_y + 4), rz + 2), _pick_pal(pal, &"rib_stone", x))


func _stamp_brass_sconce(vol: VoxelVolume, pal: VoxelPalette, bp: Vector3i, dir: Vector3i) -> void:
	var brass := _pick_pal(pal, &"brass", 0)
	var iron := _pick_pal(pal, &"iron", 0)
	# Wall mounting plate
	vol.fill_box(Vector3i(bp.x, bp.y - 2, bp.z - 1), Vector3i(bp.x, bp.y + 3, bp.z + 1), iron)
	# Brass curved arm
	var arm_x := bp.x + dir.x * 2
	vol.fill_box(Vector3i(mini(bp.x, arm_x), bp.y, bp.z), Vector3i(maxi(bp.x, arm_x), bp.y + 1, bp.z), brass)
	# Torch cup & glowing amber flame tongue
	vol.fill_box(Vector3i(arm_x - 1, bp.y + 1, bp.z - 1), Vector3i(arm_x + 1, bp.y + 3, bp.z + 1), brass)
	vol.fill_box(Vector3i(arm_x - 1, bp.y + 4, bp.z - 1), Vector3i(arm_x + 1, bp.y + 5, bp.z + 1), _pick_pal(pal, &"sconce_ember", 0))
	vol.fill_box(Vector3i(arm_x, bp.y + 6, bp.z), Vector3i(arm_x, bp.y + 8, bp.z), _pick_pal(pal, &"sconce_flame", 1))


func _stamp_bullion_pile(vol: VoxelVolume, pal: VoxelPalette, bp: Vector3i, group: StringName) -> void:
	vol.fill_box(Vector3i(bp.x - 4, bp.y, bp.z - 1), Vector3i(bp.x + 4, bp.y + 3, bp.z + 1), _pick_pal(pal, group, 0))
	vol.fill_box(Vector3i(bp.x - 3, bp.y + 4, bp.z - 1), Vector3i(bp.x + 3, bp.y + 6, bp.z + 1), _pick_pal(pal, group, 1))
	vol.fill_box(Vector3i(bp.x - 1, bp.y + 7, bp.z), Vector3i(bp.x + 1, bp.y + 8, bp.z), _pick_pal(pal, group, 2))


# ==============================================================================
# 2. Carved Oak Pedestal & Iron-Banded Gilded Guild Strongbox
# ==============================================================================

func _build_pedestal_and_gilded_strongbox() -> void:
	_strongbox_node = Node3D.new()
	_strongbox_node.name = "GildedStrongboxPedestal"
	_strongbox_node.position = PEDESTAL_WORLD + Vector3(0.0, 3.0 * VOX_SCALE, 0.0)
	_strongbox_node.rotation_degrees = Vector3(0.0, 22.0, 0.0)
	_props_root.add_child(_strongbox_node)

	var mat_oak := _pbr_mat(Color("#54361e"), 0.78, 0.04)
	var mat_dark_oak := _pbr_mat(Color("#321f11"), 0.82, 0.04)
	var mat_iron := _pbr_mat(Color("#363c46"), 0.34, 0.86)
	var mat_gold := _pbr_mat(Color("#e8bc44"), 0.18, 0.92)
	var mat_brass := _pbr_mat(Color("#c69430"), 0.24, 0.88)
	var mat_velvet := _pbr_mat(Color("#7a1824"), 0.94, 0.0)   # Strict matte cloth (§3.4)
	var mat_keyhole := _pbr_mat(Color("#0c0c10"), 0.60, 0.10)

	# Carved oak pedestal plinth
	_add_box(_strongbox_node, "PedBase", Vector3(0.92, 0.14, 0.70), Vector3(0.0, 0.07, 0.0), mat_dark_oak)
	_add_box(_strongbox_node, "PedShaft", Vector3(0.74, 0.56, 0.54), Vector3(0.0, 0.42, 0.0), mat_oak)
	_add_box(_strongbox_node, "PedTrim", Vector3(0.84, 0.08, 0.62), Vector3(0.0, 0.72, 0.0), mat_dark_oak)
	_add_box(_strongbox_node, "VelvetCushion", Vector3(0.80, 0.04, 0.58), Vector3(0.0, 0.78, 0.0), mat_velvet)

	# Iron-banded gilded guild strongbox body & arched lid
	var chest_y := 0.80
	_add_box(_strongbox_node, "ChestBody", Vector3(0.72, 0.36, 0.46), Vector3(0.0, chest_y + 0.18, 0.0), mat_dark_oak)
	_add_box(_strongbox_node, "ChestLid", Vector3(0.74, 0.14, 0.48), Vector3(0.0, chest_y + 0.42, 0.0), mat_oak)
	_add_box(_strongbox_node, "ChestCrown", Vector3(0.68, 0.06, 0.36), Vector3(0.0, chest_y + 0.50, 0.0), mat_gold)

	# Heavy wrought-iron reinforcing straps + gilded corner bosses
	for sx: float in [-0.30, -0.14, 0.14, 0.30]:
		_add_box(_strongbox_node, "IronStrap_%d" % int(sx * 100), Vector3(0.055, 0.50, 0.50), Vector3(sx, chest_y + 0.25, 0.0), mat_iron)
	for cx_s: float in [-0.36, 0.36]:
		for cz_s: float in [-0.23, 0.23]:
			_add_box(_strongbox_node, "GoldBoss_%d_%d" % [int(cx_s * 10), int(cz_s * 10)], Vector3(0.06, 0.09, 0.06), Vector3(cx_s, chest_y + 0.36, cz_s), mat_gold)

	# Ornate gilded brass wardlock escutcheon & dark keyhole on front face
	_add_box(_strongbox_node, "BrassLockplate", Vector3(0.18, 0.22, 0.04), Vector3(0.0, chest_y + 0.28, 0.24), mat_gold)
	_add_box(_strongbox_node, "LockRim", Vector3(0.14, 0.18, 0.05), Vector3(0.0, chest_y + 0.28, 0.245), mat_brass)
	_add_box(_strongbox_node, "KeyholeSlot", Vector3(0.032, 0.085, 0.06), Vector3(0.0, chest_y + 0.28, 0.252), mat_keyhole)
	# Brass side carry handles
	for hside: float in [-1.0, 1.0]:
		_add_box(_strongbox_node, "CarryHandle_%d" % int(hside), Vector3(0.04, 0.10, 0.16), Vector3(hside * 0.38, chest_y + 0.22, 0.0), mat_brass)


# ==============================================================================
# 3. Coiled Floor Tripwire & Miniature Crossbow Trap + G-33 Warning Triangle
# ==============================================================================

func _build_tripwire_crossbow_trap() -> void:
	_tripwire_node = Node3D.new()
	_tripwire_node.name = "TripwireCrossbowTrap"
	_props_root.add_child(_tripwire_node)

	var mat_oak := _pbr_mat(Color("#58381d"), 0.76, 0.05)
	var mat_iron := _pbr_mat(Color("#3a404a"), 0.30, 0.88)
	var mat_steel := _pbr_mat(Color("#c4d2e0"), 0.18, 0.94)
	var mat_brass := _pbr_mat(Color("#dcb03e"), 0.22, 0.88)
	var mat_wire := _glow_mat(Color("#ff9c42"), 1.65, 0.92)

	# Miniature floor-mounted crossbow turret on iron tripod bracket
	var xb := Node3D.new()
	xb.name = "MiniCrossbowTurret"
	xb.position = TRAP_CROSSBOW_WORLD
	xb.rotation_degrees = Vector3(0.0, -76.0, 0.0)
	_tripwire_node.add_child(xb)

	_add_box(xb, "BracketBase", Vector3(0.32, 0.05, 0.28), Vector3(0.0, 0.025, 0.0), mat_iron)
	_add_box(xb, "PivotPost", Vector3(0.08, 0.22, 0.08), Vector3(0.0, 0.14, 0.0), mat_iron)
	_add_box(xb, "CrossbowStock", Vector3(0.10, 0.09, 0.48), Vector3(0.0, 0.27, 0.02), mat_oak)
	_add_box(xb, "SteelProd", Vector3(0.58, 0.045, 0.06), Vector3(0.0, 0.28, -0.18), mat_steel)
	_add_box(xb, "TriggerLatch", Vector3(0.09, 0.07, 0.09), Vector3(0.0, 0.26, 0.18), mat_brass)
	# Loaded quarrell bolt with steel tip & crimson fletching
	_add_box(xb, "BoltShaft", Vector3(0.03, 0.03, 0.42), Vector3(0.0, 0.33, -0.04), mat_oak)
	_add_box(xb, "BoltHead", Vector3(0.045, 0.045, 0.09), Vector3(0.0, 0.33, -0.26), mat_steel)

	# Anchor peg & coiled tripwire spool on left side of carpet
	var peg := Node3D.new()
	peg.name = "TripwireAnchorPeg"
	peg.position = TRAP_ANCHOR_WORLD
	_tripwire_node.add_child(peg)
	_add_box(peg, "AnchorBase", Vector3(0.14, 0.05, 0.14), Vector3(0.0, 0.025, 0.0), mat_iron)
	_add_box(peg, "AnchorPin", Vector3(0.05, 0.24, 0.05), Vector3(0.0, 0.14, 0.0), mat_brass)
	# Coiled brass spring beside anchor
	var coil := MeshInstance3D.new()
	coil.name = "TripwireSpringCoil"
	var cm := TorusMesh.new()
	cm.inner_radius = 0.045
	cm.outer_radius = 0.075
	coil.mesh = cm
	coil.position = Vector3(0.08, 0.05, 0.06)
	coil.material_override = mat_brass
	peg.add_child(coil)

	# Taut glowing amber tripwire line stretched between crossbow trigger and anchor peg
	var p0 := TRAP_CROSSBOW_WORLD + Vector3(-0.04, 0.20, 0.04)
	var p1 := TRAP_ANCHOR_WORLD + Vector3(0.0, 0.20, 0.0)
	var mid := (p0 + p1) * 0.5
	var wire_len := p0.distance_to(p1)
	var wire_mi := MeshInstance3D.new()
	wire_mi.name = "TautTripwireLine"
	var wm := BoxMesh.new()
	wm.size = Vector3(0.018, 0.018, wire_len)
	wire_mi.mesh = wm
	wire_mi.material_override = mat_wire
	wire_mi.position = mid
	_tripwire_node.add_child(wire_mi)
	wire_mi.look_at(p1, Vector3.UP)

	# Floating G-33 colour-blind-safe `warning_triangle_trap` 3D signifier above tripwire!
	_trap_badge_node = MeshInstance3D.new()
	_trap_badge_node.name = "TrapWarningTriangleBadge"
	_trap_badge_node.mesh = build_stealth_glyph_mesh("warning_triangle_trap")
	_trap_badge_node.material_override = _glow_mat(Color("#e690ff"), 1.35, 0.86)
	_trap_badge_node.position = mid + Vector3(0.0, 0.34, 0.0)
	_trap_badge_node.scale = Vector3.ONE * 0.24
	_vfx_root.add_child(_trap_badge_node)


# ==============================================================================
# 4. Hooded Rogue Crouched in Pillar Shadow Picking the Strongbox
# ==============================================================================

func _build_hooded_rogue() -> void:
	_rogue_rig = Node3D.new()
	_rogue_rig.name = "HoodedBurglarRogue"
	_rogue_rig.position = ROGUE_WORLD
	_rogue_rig.rotation_degrees = Vector3(0.0, 72.0, 0.0)
	_actors_root.add_child(_rogue_rig)

	var mat_cloak := _pbr_mat(Color("#1c243a"), 0.94, 0.0)     # Midnight indigo matte cloak (§3.4)
	var mat_tunic := _pbr_mat(Color("#2a2c38"), 0.92, 0.0)     # Dark slate matte tunic
	var mat_leather := _pbr_mat(Color("#4c301c"), 0.78, 0.04)  # Boiled leather belt & boots
	var mat_brass := _pbr_mat(Color("#cca038"), 0.26, 0.84)    # Buckle & lockpick roll clasps
	var mat_steel := _pbr_mat(Color("#dce8f4"), 0.14, 0.96)    # Gleaming spring-steel pick & tension wrench
	var mat_skin := _pbr_mat(Color("#c49676"), 0.82, 0.0)

	# Crouched kneeling legs (left knee bent forward, right knee low in shadow!)
	_add_box(_rogue_rig, "BootL", Vector3(0.16, 0.12, 0.26), Vector3(-0.14, 0.06, 0.16), mat_leather)
	_add_box(_rogue_rig, "ShinL", Vector3(0.15, 0.36, 0.15), Vector3(-0.14, 0.28, 0.12), mat_tunic)
	_add_box(_rogue_rig, "ThighL", Vector3(0.17, 0.18, 0.36), Vector3(-0.14, 0.46, -0.02), mat_tunic)

	_add_box(_rogue_rig, "BootR", Vector3(0.16, 0.12, 0.26), Vector3(0.15, 0.06, -0.22), mat_leather)
	_add_box(_rogue_rig, "ShinR", Vector3(0.15, 0.16, 0.36), Vector3(0.15, 0.14, -0.04), mat_tunic)
	_add_box(_rogue_rig, "ThighR", Vector3(0.17, 0.34, 0.18), Vector3(0.15, 0.34, 0.04), mat_tunic)

	# Forward-leaning crouched torso + sweeping matte hooded mantle
	var torso := Node3D.new()
	torso.name = "RogueTorso"
	torso.position = Vector3(0.0, 0.48, 0.02)
	torso.rotation_degrees = Vector3(26.0, 6.0, 0.0)
	_rogue_rig.add_child(torso)

	_add_box(torso, "TunicBody", Vector3(0.42, 0.50, 0.26), Vector3(0.0, 0.25, 0.0), mat_tunic)
	_add_box(torso, "LeatherBelt", Vector3(0.45, 0.08, 0.29), Vector3(0.0, 0.08, 0.0), mat_leather)
	_add_box(torso, "BeltBuckle", Vector3(0.09, 0.08, 0.31), Vector3(0.0, 0.08, 0.02), mat_brass)
	_add_box(torso, "PickSatchel", Vector3(0.12, 0.18, 0.18), Vector3(-0.24, 0.06, -0.02), mat_leather)
	_add_box(torso, "CloakBack", Vector3(0.48, 0.62, 0.08), Vector3(0.0, 0.16, -0.17), mat_cloak)
	_add_box(torso, "CloakShoulders", Vector3(0.52, 0.14, 0.34), Vector3(0.0, 0.46, -0.02), mat_cloak)

	# Deep pointed medieval thief's hood & shadowed visage
	var head := Node3D.new()
	head.name = "RogueHoodHead"
	head.position = Vector3(0.0, 0.56, 0.06)
	head.rotation_degrees = Vector3(-14.0, 0.0, 0.0)
	torso.add_child(head)
	_add_box(head, "FaceShadow", Vector3(0.22, 0.24, 0.22), Vector3(0.0, 0.13, 0.02), mat_skin)
	_add_box(head, "HoodCrown", Vector3(0.30, 0.30, 0.32), Vector3(0.0, 0.16, -0.03), mat_cloak)
	_add_box(head, "HoodPeak", Vector3(0.22, 0.16, 0.18), Vector3(0.0, 0.26, -0.18), mat_cloak)

	# Extended forearms reaching straight to the strongbox keyhole with lockpick & tension wrench!
	var arm_r := Node3D.new()
	arm_r.name = "RogueRightArm"
	arm_r.position = Vector3(0.24, 0.42, 0.06)
	arm_r.rotation_degrees = Vector3(-68.0, -14.0, 0.0)
	torso.add_child(arm_r)
	_add_box(arm_r, "SleeveR", Vector3(0.13, 0.38, 0.13), Vector3(0.0, -0.18, 0.0), mat_tunic)
	_add_box(arm_r, "GloveR", Vector3(0.11, 0.12, 0.11), Vector3(0.0, -0.40, 0.0), mat_leather)
	_add_box(arm_r, "SpringSteelPick", Vector3(0.018, 0.26, 0.018), Vector3(0.0, -0.54, 0.02), mat_steel)

	var arm_l := Node3D.new()
	arm_l.name = "RogueLeftArm"
	arm_l.position = Vector3(-0.24, 0.42, 0.06)
	arm_l.rotation_degrees = Vector3(-64.0, 16.0, 0.0)
	torso.add_child(arm_l)
	_add_box(arm_l, "SleeveL", Vector3(0.13, 0.38, 0.13), Vector3(0.0, -0.18, 0.0), mat_tunic)
	_add_box(arm_l, "GloveL", Vector3(0.11, 0.12, 0.11), Vector3(0.0, -0.40, 0.0), mat_leather)
	_add_box(arm_l, "TensionWrench", Vector3(0.024, 0.20, 0.024), Vector3(0.0, -0.50, 0.02), mat_brass)


# ==============================================================================
# 5. Patrolling Halberd Watchman with Kettle Helm, Lantern & Steel Halberd
# ==============================================================================

func _build_patrolling_halberd_watchman() -> void:
	_watchman_rig = Node3D.new()
	_watchman_rig.name = "PatrollingHalberdWatchman"
	_watchman_rig.position = WATCHMAN_WORLD
	# Facing diagonally forward-left across the velvet runner carpet
	_watchman_rig.rotation_degrees = Vector3(0.0, -42.0, 0.0)
	_actors_root.add_child(_watchman_rig)

	var mat_steel := _pbr_mat(Color("#a8b8ca"), 0.24, 0.88)
	var mat_mail := _pbr_mat(Color("#6a7482"), 0.36, 0.80)
	var mat_gambeson := _pbr_mat(Color("#8c2824"), 0.92, 0.0)   # Matte crimson watch tabard (§3.4)
	var mat_gold := _pbr_mat(Color("#d8ac3c"), 0.24, 0.86)
	var mat_leather := _pbr_mat(Color("#4a2d18"), 0.78, 0.05)
	var mat_haft := _pbr_mat(Color("#664224"), 0.78, 0.04)
	var mat_skin := _pbr_mat(Color("#d0a282"), 0.82, 0.0)
	var mat_lantern_glow := _glow_mat(Color("#ffc854"), 2.4, 0.96)

	# Mid-stride patrol legs
	var leg_l := Node3D.new()
	leg_l.name = "GuardLegL"
	leg_l.position = Vector3(-0.14, 0.88, 0.0)
	leg_l.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	_watchman_rig.add_child(leg_l)
	_add_box(leg_l, "ThighL", Vector3(0.18, 0.44, 0.18), Vector3(0.0, -0.22, 0.0), mat_mail)
	_add_box(leg_l, "GreaveL", Vector3(0.17, 0.42, 0.17), Vector3(0.0, -0.64, 0.0), mat_steel)
	_add_box(leg_l, "BootL", Vector3(0.18, 0.12, 0.28), Vector3(0.0, -0.84, 0.05), mat_leather)

	var leg_r := Node3D.new()
	leg_r.name = "GuardLegR"
	leg_r.position = Vector3(0.14, 0.88, 0.0)
	leg_r.rotation_degrees = Vector3(18.0, 0.0, 0.0)
	_watchman_rig.add_child(leg_r)
	_add_box(leg_r, "ThighR", Vector3(0.18, 0.44, 0.18), Vector3(0.0, -0.22, 0.0), mat_mail)
	_add_box(leg_r, "GreaveR", Vector3(0.17, 0.42, 0.17), Vector3(0.0, -0.64, 0.0), mat_steel)
	_add_box(leg_r, "BootR", Vector3(0.18, 0.12, 0.28), Vector3(0.0, -0.84, 0.05), mat_leather)

	# Armoured torso & crimson house watch surcoat
	var torso := Node3D.new()
	torso.name = "GuardTorso"
	torso.position = Vector3(0.0, 0.90, 0.0)
	torso.rotation_degrees = Vector3(4.0, -8.0, 0.0)
	_watchman_rig.add_child(torso)
	_add_box(torso, "MailHauberk", Vector3(0.46, 0.56, 0.28), Vector3(0.0, 0.30, 0.0), mat_mail)
	_add_box(torso, "WatchTabard", Vector3(0.48, 0.48, 0.30), Vector3(0.0, 0.26, 0.0), mat_gambeson)
	_add_box(torso, "TabardTrim", Vector3(0.10, 0.44, 0.32), Vector3(0.0, 0.26, 0.0), mat_gold)
	_add_box(torso, "GuardBelt", Vector3(0.50, 0.09, 0.32), Vector3(0.0, 0.08, 0.0), mat_leather)
	_add_box(torso, "ShoulderPadL", Vector3(0.18, 0.16, 0.24), Vector3(-0.30, 0.50, 0.0), mat_steel)
	_add_box(torso, "ShoulderPadR", Vector3(0.18, 0.16, 0.24), Vector3(0.30, 0.50, 0.0), mat_steel)

	# Head & Wide-Brimmed Medieval Iron Kettle Helm
	var head := Node3D.new()
	head.name = "GuardHead"
	head.position = Vector3(0.0, 0.64, 0.02)
	torso.add_child(head)
	_add_box(head, "Face", Vector3(0.24, 0.24, 0.24), Vector3(0.0, 0.12, 0.0), mat_skin)
	_add_box(head, "KettleCrown", Vector3(0.30, 0.20, 0.30), Vector3(0.0, 0.26, 0.0), mat_steel)
	_add_box(head, "KettleBrim", Vector3(0.48, 0.045, 0.48), Vector3(0.0, 0.18, 0.0), mat_steel)

	# Right arm gripping tall steel halberd cleanly out to the watchman's right!
	var arm_r := Node3D.new()
	arm_r.name = "GuardHalberdArm"
	arm_r.position = Vector3(0.32, 0.46, 0.06)
	arm_r.rotation_degrees = Vector3(-26.0, 0.0, -14.0)
	torso.add_child(arm_r)
	_add_box(arm_r, "ArmMailR", Vector3(0.15, 0.42, 0.15), Vector3(0.0, -0.20, 0.0), mat_mail)
	_add_box(arm_r, "GauntletR", Vector3(0.13, 0.14, 0.13), Vector3(0.0, -0.42, 0.02), mat_steel)
	# Tall halberd shaft + crescent axe blade + spike + rear fluke
	var halberd := Node3D.new()
	halberd.name = "WatchHalberd"
	halberd.position = Vector3(0.08, -0.40, 0.06)
	halberd.rotation_degrees = Vector3(18.0, 12.0, -6.0)
	arm_r.add_child(halberd)
	_add_box(halberd, "HalberdHaft", Vector3(0.055, 2.20, 0.055), Vector3(0.0, 0.36, 0.0), mat_haft)
	_add_box(halberd, "HalberdSpike", Vector3(0.045, 0.34, 0.045), Vector3(0.0, 1.58, 0.0), mat_steel)
	_add_box(halberd, "HalberdAxe", Vector3(0.035, 0.30, 0.24), Vector3(0.0, 1.36, 0.14), mat_steel)
	_add_box(halberd, "HalberdFluke", Vector3(0.035, 0.14, 0.16), Vector3(0.0, 1.38, -0.10), mat_steel)

	# Left arm holding glowing brass watchman's lantern cleanly out to his left!
	var arm_l := Node3D.new()
	arm_l.name = "GuardLanternArm"
	arm_l.position = Vector3(-0.34, 0.46, 0.08)
	arm_l.rotation_degrees = Vector3(-44.0, 26.0, 34.0)
	torso.add_child(arm_l)
	_add_box(arm_l, "ArmMailL", Vector3(0.15, 0.42, 0.15), Vector3(0.0, -0.20, 0.0), mat_mail)
	_add_box(arm_l, "GauntletL", Vector3(0.13, 0.14, 0.13), Vector3(0.0, -0.42, 0.02), mat_steel)
	_add_box(arm_l, "LanternFrame", Vector3(0.18, 0.24, 0.18), Vector3(-0.04, -0.60, 0.04), mat_gold)
	_add_box(arm_l, "LanternGlass", Vector3(0.12, 0.16, 0.12), Vector3(-0.04, -0.60, 0.04), mat_lantern_glow)
	var lan_light := OmniLight3D.new()
	lan_light.name = "WatchLanternLight"
	lan_light.position = Vector3(-0.04, -0.60, 0.04)
	lan_light.light_color = Color("#ffba4c")
	lan_light.light_energy = 1.65
	lan_light.omni_range = 4.4
	lan_light.omni_attenuation = 1.55
	lan_light.shadow_enabled = false
	arm_l.add_child(lan_light)
	_sconce_lights.append({"light": lan_light, "base_energy": 1.65, "phase": 2.4})


# ==============================================================================
# 6. 3D Stealth Telemetry Overlays: Lockpick Tension Ring, Sight Cone & Sound Ripples
# ==============================================================================

func _build_lockpick_tension_ring_3d() -> void:
	_lock_ring_root = Node3D.new()
	_lock_ring_root.name = "RadialLockpickTensionRing"
	# Hover crisply right in front of the strongbox keyhole facing the camera!
	_lock_ring_root.position = PEDESTAL_WORLD + Vector3(0.12, 1.26, 0.56)
	_lock_ring_root.rotation_degrees = Vector3(-8.0, 22.0, 0.0)
	_vfx_root.add_child(_lock_ring_root)

	var mat_ring := _glow_mat(Color("#ffd25c"), 2.1, 0.90)
	var mat_sweet := _glow_mat(Color("#54e8a4"), 2.4, 0.94)
	var mat_stress := _glow_mat(Color("#ff7c3a"), 1.9, 0.86)

	var outer := MeshInstance3D.new()
	outer.name = "OuterTensionTorus"
	var tm := TorusMesh.new()
	tm.inner_radius = 0.25
	tm.outer_radius = 0.285
	tm.rings = 36
	tm.ring_segments = 12
	outer.mesh = tm
	outer.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	outer.material_override = mat_ring
	_lock_ring_root.add_child(outer)

	# 5 radial tumbler pin ticks around the upper arc (3 set emerald-gold, 1 active binding amber, 1 unset)
	for pi in 5:
		var ang := deg_to_rad(-64.0 + float(pi) * 32.0)
		var tick_mi := MeshInstance3D.new()
		tick_mi.name = "PinTick_%d" % pi
		var bm := BoxMesh.new()
		bm.size = Vector3(0.032, 0.095, 0.025)
		tick_mi.mesh = bm
		tick_mi.position = Vector3(sin(ang) * 0.27, cos(ang) * 0.27, 0.01)
		tick_mi.rotation.z = -ang
		tick_mi.material_override = mat_sweet if pi < 3 else (mat_stress if pi == 3 else mat_ring)
		_lock_ring_root.add_child(tick_mi)


func _build_watchman_sight_cone_3d() -> void:
	_sight_cone_node = Node3D.new()
	_sight_cone_node.name = "WatchmanSightCone"
	_sight_cone_node.position = WATCHMAN_WORLD + Vector3(0.0, 0.055, 0.0)
	# Watchman sight cone angled forward-left across the velvet runner toward the tripwire & shadow border!
	_sight_cone_node.rotation_degrees = Vector3(0.0, -42.0, 0.0)
	_vfx_root.add_child(_sight_cone_node)

	var cone_mesh := _build_flat_sector_mesh(3.15, 50.0, 20)
	var cone_mat := StandardMaterial3D.new()
	cone_mat.albedo_color = Color(1.0, 0.72, 0.24, 0.24)
	cone_mat.emission_enabled = true
	cone_mat.emission = Color("#ffaa32")
	cone_mat.emission_energy_multiplier = 1.05
	cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var cone_mi := MeshInstance3D.new()
	cone_mi.name = "SightConeWedgeFill"
	cone_mi.mesh = cone_mesh
	cone_mi.material_override = cone_mat
	_sight_cone_node.add_child(cone_mi)

	# Crisp geometric outer boundary arc & side rays so sight-cone edge reads with razor precision
	var rim_mesh := _build_sector_rim_mesh(3.15, 50.0, 20, 0.042)
	var rim_mi := MeshInstance3D.new()
	rim_mi.name = "SightConeWedgeRim"
	rim_mi.mesh = rim_mesh
	rim_mi.position = Vector3(0.0, 0.01, 0.0)
	rim_mi.material_override = _glow_mat(Color("#ffd062"), 1.85, 0.78)
	_sight_cone_node.add_child(rim_mi)


func _build_acoustic_sound_ripples_3d() -> void:
	# Concentric acoustic sound-ripple rings around watchman footsteps & strongbox tension zone!
	var ripple_specs := [
		{"origin": WATCHMAN_WORLD + Vector3(0.0, 0.045, 0.0), "r": 0.65, "col": Color("#6ee4ff"), "phase": 0.0},
		{"origin": WATCHMAN_WORLD + Vector3(0.0, 0.045, 0.0), "r": 1.15, "col": Color("#48c6ec"), "phase": 0.35},
		{"origin": WATCHMAN_WORLD + Vector3(0.0, 0.045, 0.0), "r": 1.65, "col": Color("#329cc8"), "phase": 0.70},
		{"origin": PEDESTAL_WORLD + Vector3(0.0, 0.045, 0.12), "r": 0.72, "col": Color("#70f0b4"), "phase": 0.20},
		{"origin": PEDESTAL_WORLD + Vector3(0.0, 0.045, 0.12), "r": 1.18, "col": Color("#46c890"), "phase": 0.60},
	]
	for i in ripple_specs.size():
		var rs: Dictionary = ripple_specs[i]
		var r_m := float(rs["r"])
		var mi := MeshInstance3D.new()
		mi.name = "AcousticSoundRipple_%d" % i
		mi.mesh = _build_ring_mesh(r_m - 0.032, r_m, 36)
		mi.position = rs["origin"] as Vector3
		mi.material_override = _glow_mat(rs["col"] as Color, 1.55, 0.62)
		_vfx_root.add_child(mi)
		_sound_ripples.append({
			"mesh": mi,
			"base_r": r_m,
			"max_r": r_m * 1.25,
			"phase": float(rs["phase"]),
		})


# ==============================================================================
# 7. Procedural 3D Meshes (Sight-Cone Sector, Sound Rings, G-33 Stealth Glyphs)
# ==============================================================================

static func build_stealth_glyph_mesh(glyph_id: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = []
	match glyph_id:
		"closed_crescent_hidden":
			# Crescent moon arc (8-step polygon approximation)
			for i in 9:
				var a := deg_to_rad(-110.0 + float(i) * 27.5)
				pts.append(Vector2(cos(a) * 0.5, sin(a) * 0.5))
			for i in range(8, -1, -1):
				var a := deg_to_rad(-110.0 + float(i) * 27.5)
				pts.append(Vector2(cos(a) * 0.30 + 0.16, sin(a) * 0.34))
			for i in 8:
				var a0 := pts[i]
				var a1 := pts[i + 1]
				var b1 := pts[16 - i]
				var b0 := pts[17 - i]
				_emit_quad_2d(st, a0, a1, b1, b0)
		"half_diamond_caution":
			_emit_tri_2d(st, Vector2(0.0, 0.52), Vector2(0.46, 0.0), Vector2(-0.46, 0.0))
			_emit_tri_2d(st, Vector2(-0.34, -0.08), Vector2(0.34, -0.08), Vector2(0.0, -0.44))
		"open_eye_spotted":
			# Almond eye outer rim + diamond iris center
			_emit_tri_2d(st, Vector2(-0.56, 0.0), Vector2(0.0, 0.36), Vector2(0.56, 0.0))
			_emit_tri_2d(st, Vector2(0.56, 0.0), Vector2(0.0, -0.36), Vector2(-0.56, 0.0))
			_emit_tri_2d(st, Vector2(0.0, 0.22), Vector2(0.18, 0.0), Vector2(-0.18, 0.0))
		"concentric_ear_heard":
			# Twin concentric acoustic sound-wave arcs
			for ring_i in 2:
				var r_in := 0.22 + float(ring_i) * 0.18
				var r_out := r_in + 0.08
				for s in 8:
					var a0 := deg_to_rad(-72.0 + float(s) * 18.0)
					var a1 := deg_to_rad(-72.0 + float(s + 1) * 18.0)
					_emit_quad_2d(
						st,
						Vector2(cos(a0) * r_in, sin(a0) * r_in),
						Vector2(cos(a0) * r_out, sin(a0) * r_out),
						Vector2(cos(a1) * r_out, sin(a1) * r_out),
						Vector2(cos(a1) * r_in, sin(a1) * r_in)
					)
		_:
			# warning_triangle_trap (bold equilateral warning triangle)
			_emit_tri_2d(st, Vector2(0.0, 0.54), Vector2(0.50, -0.40), Vector2(-0.50, -0.40))
	st.generate_normals()
	return st.commit()


static func _emit_tri_2d(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2) -> void:
	st.add_vertex(Vector3(a.x, a.y, 0.0))
	st.add_vertex(Vector3(b.x, b.y, 0.0))
	st.add_vertex(Vector3(c.x, c.y, 0.0))


static func _emit_quad_2d(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	_emit_tri_2d(st, a, b, c)
	_emit_tri_2d(st, a, c, d)


static func _build_flat_sector_mesh(radius: float, fov_deg: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_rad := deg_to_rad(fov_deg * 0.5)
	for i in segs:
		var a0 := -half_rad + (float(i) / float(segs)) * half_rad * 2.0
		var a1 := -half_rad + (float(i + 1) / float(segs)) * half_rad * 2.0
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(sin(a0) * radius, 0.0, cos(a0) * radius))
		st.add_vertex(Vector3(sin(a1) * radius, 0.0, cos(a1) * radius))
	st.generate_normals()
	return st.commit()


static func _build_sector_rim_mesh(radius: float, fov_deg: float, segs: int, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_rad := deg_to_rad(fov_deg * 0.5)
	var r_in := maxf(0.05, radius - width)
	for i in segs:
		var a0 := -half_rad + (float(i) / float(segs)) * half_rad * 2.0
		var a1 := -half_rad + (float(i + 1) / float(segs)) * half_rad * 2.0
		var p0 := Vector3(sin(a0) * r_in, 0.0, cos(a0) * r_in)
		var p1 := Vector3(sin(a0) * radius, 0.0, cos(a0) * radius)
		var p2 := Vector3(sin(a1) * radius, 0.0, cos(a1) * radius)
		var p3 := Vector3(sin(a1) * r_in, 0.0, cos(a1) * r_in)
		st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(p2)
		st.add_vertex(p0); st.add_vertex(p2); st.add_vertex(p3)
	# Two side boundary rays from origin to outer edge
	for side_a: float in [-half_rad, half_rad]:
		var dir := Vector3(sin(side_a), 0.0, cos(side_a))
		var perp := Vector3(cos(side_a), 0.0, -sin(side_a)) * (width * 0.5)
		var q0 := -perp
		var q1 := perp
		var q2 := dir * radius + perp
		var q3 := dir * radius - perp
		st.add_vertex(q0); st.add_vertex(q1); st.add_vertex(q2)
		st.add_vertex(q0); st.add_vertex(q2); st.add_vertex(q3)
	st.generate_normals()
	return st.commit()


static func _build_ring_mesh(r_in: float, r_out: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var p0 := Vector3(cos(a0) * r_in, 0.0, sin(a0) * r_in)
		var p1 := Vector3(cos(a0) * r_out, 0.0, sin(a0) * r_out)
		var p2 := Vector3(cos(a1) * r_out, 0.0, sin(a1) * r_out)
		var p3 := Vector3(cos(a1) * r_in, 0.0, sin(a1) * r_in)
		st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(p2)
		st.add_vertex(p0); st.add_vertex(p2); st.add_vertex(p3)
	st.generate_normals()
	return st.commit()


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


static func _pbr_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _glow_mat(col: Color, energy: float, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
