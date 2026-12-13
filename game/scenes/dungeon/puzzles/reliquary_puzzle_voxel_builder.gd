class_name ReliquaryPuzzleVoxelBuilder
extends Node3D
## Dramatic Barony-Scale (1/16 m) 3D Subterranean Sunken Reliquary Puzzle Vault Builder
## for REALM: Living World (`RealmGDX`).
##
## Builds all 5 Dungeon Environmental Puzzle Mechanisms + Secret Reliquary Vault Door:
##   1. Mossy vaulted ashlar stonework, buttressed Gothic ribbed arches & crystal sconces
##      casting cool subterranean sapphire/teal shafts.
##   2. Concentric carved rotating Rune Dial Obelisk pillar with 3 rotatable stone drums,
##      bronze gear-tooth collars & glowing etched G-33 geometric relief bands.
##   3. Flooded teal sluice canal with translucent reflective water, brass spoked wheel-valve,
##      raised floating lashed-oak timber raft, and rising MatterSim steam wisps from a
##      quenched iron oil-fire grate sump.
##   4. Ignited sacred bronze brazier + 3 rotatable angled bronze mirror pedestals projecting
##      a crisp golden volumetric light-beam directly onto the ornate iron-bound secret
##      reliquary vault door's melted crimson-gold wax clasp.
##   5. Hanging iron-chain counterweight portcullis with overhead bronze pulley sheaves,
##      stone counterweight blocks, ashlar ballast crates & dual recessed pressure plates.
##   6. Four engraved musical floor flagstones with glowing G-33 geometric relief symbols.
##
## Guarantees:
##   - 100% deterministic (`RealmRng` only; ZERO `randf()`/`randi()`/`RandomNumberGenerator`).
##   - Clean `clear_vault()` teardown releasing all child nodes (`0` leaked orphan nodes).

const VOX_SCALE := 1.0 / 16.0
const LOT_W := 160
const LOT_H := 88
const LOT_D := 144
const GROUND_Y := 14

## Curated subterranean reliquary voxel palette (< 40 entries; crisp Barony-scale shading).
const VAULT_PALETTE := [
	# Vaulted ashlar stonework, damp flagstones, mossy seams & dark dungeon slate
	[&"ashlar_stone",    ["#4d525b", "#40454e", "#5b616c", "#363b43"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar_dark",     ["#2c3038", "#23272e", "#353a44"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar_moss",     ["#384c3c", "#445c46", "#2c3d30", "#4f684e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"flagstone",       ["#444950", "#3a3f46", "#50565f", "#31363d"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"carved_trim",     ["#6e6b62", "#7e7a70", "#5d5a52"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"canal_bed",       ["#162c32", "#1c383f", "#112228"],            0.0, false, VoxelPalette.Surface.STONE],
	[&"slate_dark",      ["#22262d", "#2a2f38", "#1a1e24"],            0.0, false, VoxelPalette.Surface.STONE],
	# Ancient vault timber, raft logs & rope lashings
	[&"vault_oak",       ["#4c3320", "#3d2818", "#5b3e28"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"raft_timber",     ["#7e5834", "#926840", "#684729"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"hemp_rope",       ["#b89c68", "#a48a58", "#cab07c"],            0.0, false, VoxelPalette.Surface.CLOTH],
	# Metals: wrought iron, gilded bronze, burnished brass & crimson wax
	[&"wrought_iron",    ["#23262d", "#31353f", "#181a20"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"bronze_gilt",     ["#c89634", "#dea944", "#a47824"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"brass_bright",    ["#ddb048", "#eec462", "#b98e30"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"wax_crimson",     ["#9c2224", "#b82e30", "#76181a"],            0.0, false, VoxelPalette.Surface.SKIN],
	# Small light-bearing cores ONLY (crystal sconces, rune etchings, embers, flames, teal water glow)
	[&"crystal_cyan",    ["#48e4f0", "#7cf4ff", "#2ec4d8"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"rune_gold",       ["#ffd25a", "#ffe68c", "#f4b430"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"ember_core",      ["#ff5c18", "#ff8a24", "#ffb83c"],            0.0, true,  VoxelPalette.Surface.STONE],
	[&"flame_core",      ["#ffd450", "#fff09c", "#ff881c"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"teal_caustic",    ["#1fa6ad", "#2bc4cc", "#16828a"],            0.0, true,  VoxelPalette.Surface.GLASS],
]

var vault_seed: int = 77317731
var is_built: bool = false
var elapsed_s: float = 0.0

var brazier_lit: bool = true
var beam_active: bool = true
var wax_melted: bool = true
var fire_quenched: bool = true
var vault_unlocked: bool = true
var canal_water_level_m: float = 0.24
var portcullis_lift_frac: float = 0.72
var obelisk_ring_angles: Array[float] = [0.0, 1.047, 2.094]

var _voxel_root: Node3D = null
var _mechanisms_root: Node3D = null
var _vfx_root: Node3D = null
var _lights_root: Node3D = null

var _obelisk_rings: Array[Node3D] = []
var _raft_node: Node3D = null
var _raft_base_y: float = 0.24
var _water_plane: MeshInstance3D = null
var _portcullis_gate_node: Node3D = null
var _portcullis_base_y: float = 0.04
var _mirror_heads: Array[Node3D] = []
var _beam_nodes: Array[Node3D] = []
var _flagstone_glow_mats: Array[StandardMaterial3D] = []
var _vault_seal_ring: MeshInstance3D = null

var _brazier_light: OmniLight3D = null
var _canal_light: OmniLight3D = null
var _beam_clasp_light: OmniLight3D = null
var _obelisk_light: OmniLight3D = null
var _sconce_lights: Array[OmniLight3D] = []
var _flame_tongues: Array[MeshInstance3D] = []
var _steam_entries: Array[Dictionary] = []
var _spark_entries: Array[Dictionary] = []
var _mote_entries: Array[Dictionary] = []

var _use_voxel_shaders: bool = false
var _voxel_mat: Material = null
var _voxel_glow_mat: Material = null


func build_vault(p_seed: int = 77317731, config: Dictionary = {}) -> Dictionary:
	clear_vault()
	vault_seed = p_seed
	elapsed_s = 0.0
	_use_voxel_shaders = bool(config.get("use_voxel_shaders", false))
	brazier_lit = bool(config.get("brazier_lit", true))
	beam_active = bool(config.get("beam_active", true))
	wax_melted = bool(config.get("wax_melted", true))
	fire_quenched = bool(config.get("fire_quenched", true))
	vault_unlocked = bool(config.get("vault_unlocked", true))
	portcullis_lift_frac = clampf(float(config.get("portcullis_lift_frac", 0.72)), 0.0, 1.0)
	canal_water_level_m = clampf(float(config.get("canal_water_level_m", 0.24)), 0.04, 0.34)

	_prepare_voxel_materials()

	_voxel_root = Node3D.new()
	_voxel_root.name = "ReliquaryVoxelArchitecture"
	add_child(_voxel_root)

	_mechanisms_root = Node3D.new()
	_mechanisms_root.name = "ReliquaryMechanismsRoot"
	add_child(_mechanisms_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "ReliquaryVfxRoot"
	add_child(_vfx_root)

	_lights_root = Node3D.new()
	_lights_root.name = "ReliquaryLightsRoot"
	add_child(_lights_root)

	var vox_stats := _build_voxel_vault_hall()
	_build_rotating_rune_obelisk()
	_build_floodgate_sluice_canal_and_raft()
	_build_counterweight_portcullis_rig()
	_build_brazier_mirrors_and_volumetric_beam()
	_build_ornate_vault_door_medallion()
	_build_acoustic_bell_flagstones()
	_build_lights_and_atmospheric_vfx()

	is_built = true
	return {
		"ok": true,
		"seed": vault_seed,
		"voxel_chunks": int(vox_stats["chunks"]),
		"gothic_arches": int(vox_stats["arches"]),
		"obelisk_rings": _obelisk_rings.size(),
		"mirror_pedestals": _mirror_heads.size(),
		"beam_segments": _beam_nodes.size(),
		"steam_wisps": _steam_entries.size(),
		"ember_sparks": _spark_entries.size(),
		"beam_motes": _mote_entries.size(),
		"light_count": _lights_root.get_child_count(),
		"total_nodes": count_subtree_nodes(),
	}


func apply_puzzle_state(telemetry: Dictionary) -> void:
	if not is_built or telemetry.is_empty():
		return
	var mechs: Dictionary = telemetry.get("mechanisms", {})
	if mechs.has("rune_dial_obelisk"):
		var ob: Dictionary = mechs["rune_dial_obelisk"]
		var rings: Array = ob.get("rings", [0, 0, 0])
		for i in mini(3, rings.size()):
			obelisk_ring_angles[i] = float(int(rings[i])) * (TAU / 6.0)
			if i < _obelisk_rings.size() and is_instance_valid(_obelisk_rings[i]):
				_obelisk_rings[i].rotation.y = obelisk_ring_angles[i]

	if mechs.has("counterweight_portcullis"):
		var pc: Dictionary = mechs["counterweight_portcullis"]
		portcullis_lift_frac = clampf(float(int(pc.get("lift_pct_milli", 720))) / 1000.0, 0.0, 1.0)
		if is_instance_valid(_portcullis_gate_node):
			_portcullis_gate_node.position.y = _portcullis_base_y + portcullis_lift_frac * 1.18

	if mechs.has("floodgate_sluice_cistern"):
		var fl: Dictionary = mechs["floodgate_sluice_cistern"]
		var canal_mm := int((fl.get("heights_mm", {}) as Dictionary).get("cistern_canal", 1500))
		canal_water_level_m = clampf(0.06 + (float(canal_mm) / 2600.0) * 0.28, 0.05, 0.34)
		fire_quenched = bool(fl.get("fire_quenched", true))
		_raft_base_y = canal_water_level_m + 0.04
		if is_instance_valid(_water_plane):
			_water_plane.position.y = canal_water_level_m
		if is_instance_valid(_raft_node):
			_raft_node.position.y = _raft_base_y

	if mechs.has("brazier_mirror_relay"):
		var bm: Dictionary = mechs["brazier_mirror_relay"]
		brazier_lit = bool(bm.get("brazier_lit", true))
		wax_melted = bool(bm.get("wax_seal_melted", true))
		beam_active = brazier_lit and (bm.get("beam_segments", []) as Array).size() > 0
		for bn: Node3D in _beam_nodes:
			if is_instance_valid(bn):
				bn.visible = beam_active

	var vault_d: Dictionary = telemetry.get("vault", {})
	vault_unlocked = bool(vault_d.get("vault_unlocked", true))


func clear_vault() -> void:
	_obelisk_rings.clear()
	_mirror_heads.clear()
	_beam_nodes.clear()
	_flagstone_glow_mats.clear()
	_sconce_lights.clear()
	_flame_tongues.clear()
	_steam_entries.clear()
	_spark_entries.clear()
	_mote_entries.clear()
	_raft_node = null
	_water_plane = null
	_portcullis_gate_node = null
	_vault_seal_ring = null
	_brazier_light = null
	_canal_light = null
	_beam_clasp_light = null
	_obelisk_light = null
	_voxel_root = null
	_mechanisms_root = null
	_vfx_root = null
	_lights_root = null
	_voxel_mat = null
	_voxel_glow_mat = null

	var children := get_children()
	for ch: Node in children:
		remove_child(ch)
		ch.free()
	is_built = false


func step_vault(delta: float) -> void:
	if not is_built or delta <= 0.0 or not is_finite(delta):
		return
	elapsed_s += delta
	var t := elapsed_s

	# Flickering sacred brazier light & flame tongues
	if is_instance_valid(_brazier_light):
		var flk := 1.0 + 0.09 * sin(t * 7.8) + 0.05 * cos(t * 14.3)
		_brazier_light.light_energy = (3.2 * flk) if brazier_lit else 0.0
	for fi in _flame_tongues.size():
		var fm: MeshInstance3D = _flame_tongues[fi]
		if is_instance_valid(fm):
			fm.visible = brazier_lit
			fm.scale = Vector3(1.0, 0.90 + 0.16 * sin(t * (9.2 + float(fi) * 1.9) + float(fi)), 1.0)

	# Shimmering flooded teal sluice glow & gently bobbing timber raft
	if is_instance_valid(_canal_light):
		_canal_light.light_energy = 2.35 + 0.18 * sin(t * 2.8)
	if is_instance_valid(_raft_node):
		_raft_node.position.y = _raft_base_y + 0.015 * sin(t * 2.3)
		_raft_node.rotation.z = 0.018 * sin(t * 1.9 + 0.4)

	# Gentle pulse on Rune Obelisk & Vault Seal Clasp light
	if is_instance_valid(_obelisk_light):
		_obelisk_light.light_energy = 1.55 + 0.18 * sin(t * 3.1)
	if is_instance_valid(_beam_clasp_light):
		_beam_clasp_light.light_energy = (2.15 + 0.22 * sin(t * 5.2)) if beam_active else 0.30
	if is_instance_valid(_vault_seal_ring):
		_vault_seal_ring.rotation.z = t * 0.22 if vault_unlocked else 0.0

	# Rising MatterSim steam wisps above the quenched fire-grate sump
	for st: Dictionary in _steam_entries:
		var sn: MeshInstance3D = st["node"]
		if not is_instance_valid(sn):
			continue
		sn.visible = fire_quenched
		var cyc := fposmod(t * float(st["speed"]) + float(st["phase"]), 1.0)
		var base: Vector3 = st["base_pos"]
		sn.position = Vector3(
			base.x + sin(t * 1.5 + float(st["phase"]) * 6.28) * 0.12 + float(st["drift_x"]) * cyc,
			base.y + cyc * 1.38,
			base.z + cos(t * 1.2 + float(st["phase"]) * 5.0) * 0.10 + float(st["drift_z"]) * cyc
		)
		var sc := 0.55 + cyc * 1.35
		sn.scale = Vector3(sc, sc * 0.84, sc)

	# Rising sacred brazier ember sparks
	for sp: Dictionary in _spark_entries:
		var node: MeshInstance3D = sp["node"]
		if not is_instance_valid(node):
			continue
		node.visible = brazier_lit
		var cyc := fposmod(t * float(sp["speed"]) + float(sp["phase"]), 1.0)
		var base: Vector3 = sp["base_pos"]
		var ang := t * 2.1 + float(sp["phase"]) * TAU
		var rad := float(sp["radius"]) * (0.4 + cyc * 1.2)
		node.position = Vector3(base.x + cos(ang) * rad, base.y + cyc * 1.65, base.z + sin(ang) * rad)
		node.scale = Vector3.ONE * maxf(0.18, 1.0 - cyc * 0.72)

	# Illuminated golden dust motes drifting along the mirror-relayed light beam
	for mt: Dictionary in _mote_entries:
		var mn: MeshInstance3D = mt["node"]
		if not is_instance_valid(mn):
			continue
		mn.visible = beam_active
		var p0: Vector3 = mt["p0"]
		var p1: Vector3 = mt["p1"]
		var frac := fposmod(t * float(mt["speed"]) + float(mt["phase"]), 1.0)
		var pos := p0.lerp(p1, frac)
		pos.y += 0.03 * sin(t * 3.4 + float(mt["phase"]) * TAU)
		mn.position = pos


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
		sm.set_shader_parameter(&"sky_floor", 0.24)
		_voxel_mat = sm
	else:
		var std := StandardMaterial3D.new()
		std.vertex_color_use_as_albedo = true
		std.roughness = 0.86
		std.metallic = 0.08
		_voxel_mat = std

	if _use_voxel_shaders and ResourceLoader.exists("res://shaders/voxel_glow.gdshader"):
		var gm := ShaderMaterial.new()
		gm.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader")
		gm.set_shader_parameter(&"energy", 1.45)
		_voxel_glow_mat = gm
	else:
		var gstd := StandardMaterial3D.new()
		gstd.vertex_color_use_as_albedo = true
		gstd.emission_enabled = true
		gstd.emission = Color("#74e8ff")
		gstd.emission_energy_multiplier = 2.6
		gstd.roughness = 0.35
		_voxel_glow_mat = gstd


# ==============================================================================
# 1. Subterranean Vaulted Ashlar Stonework, Gothic Ribbed Arches & Sluice Basin
# ==============================================================================

func _build_voxel_vault_hall() -> Dictionary:
	var pal := VoxelPalette.new(&"empty")
	for row: Array in VAULT_PALETTE:
		pal.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))

	var vol := VoxelVolume.new()
	vol.create(Vector3i(LOT_W, LOT_H, LOT_D))
	pal.apply_to(vol)

	var cx := LOT_W / 2     # 80
	var cz := LOT_D / 2     # 72

	# 1. Solid dungeon flagstone floor slab (y = 0..GROUND_Y-1) with mossy seams
	vol.fill_box(Vector3i(12, 0, 12), Vector3i(LOT_W - 13, GROUND_Y - 5, LOT_D - 13), _pick_pal(pal, &"ashlar_dark", 0))
	for z in range(14, LOT_D - 14):
		for x in range(14, LOT_W - 14):
			var h := RealmRng.draw_int_range(vault_seed, x * 211 + z * 673, RealmRng.STREAM_CNT_DUNGEON_PLAN, 11, 0, 0, 99)
			var is_seam := (x % 8 == 0) or (z % 8 == 0)
			var grp := &"flagstone"
			if is_seam and h > 52:
				grp = &"ashlar_moss"
			elif is_seam:
				grp = &"ashlar_dark"
			elif h > 92:
				grp = &"ashlar_moss"
			for y in range(GROUND_Y - 4, GROUND_Y):
				vol.set_voxel(x, y, z, _pick_pal(pal, grp, h + y))

	# 2. Carve Flooded Sluice Canal Trench (front-left x = cx - 28 .. cx - 6, z = cz - 6 .. cz + 26)
	var canal_x0 := cx - 28
	var canal_x1 := cx - 6
	var canal_z0 := cz - 6
	var canal_z1 := cz + 26
	# Carve water basin 8 voxels deep (y = GROUND_Y - 8 .. GROUND_Y - 1)
	vol.fill_box(Vector3i(canal_x0, GROUND_Y - 8, canal_z0), Vector3i(canal_x1, GROUND_Y - 1, canal_z1), 0)
	# Dark wet canal floor + luminous teal caustic inlay strips
	for z in range(canal_z0, canal_z1 + 1):
		for x in range(canal_x0, canal_x1 + 1):
			var ch := RealmRng.draw_int_range(vault_seed, x * 31 + z * 97, RealmRng.STREAM_CNT_DUNGEON_PLAN, 17, 0, 0, 15)
			var g_bed := &"teal_caustic" if (ch == 0 or (x == (canal_x0 + canal_x1) / 2 and z % 4 == 0)) else &"canal_bed"
			vol.set_voxel(x, GROUND_Y - 9, z, _pick_pal(pal, g_bed, ch))
	# Stone canal kerb coping rim & upper vault ledge steps on far-left edge
	vol.fill_box(Vector3i(canal_x0 - 3, GROUND_Y, canal_z0 - 2), Vector3i(canal_x0 - 1, GROUND_Y + 5, canal_z1 + 2), _pick_pal(pal, &"carved_trim", 0))
	vol.fill_box(Vector3i(canal_x0 - 10, GROUND_Y, canal_z0 - 2), Vector3i(canal_x0 - 4, GROUND_Y + 8, canal_z1 - 4), _pick_pal(pal, &"ashlar_stone", 1))
	vol.fill_box(Vector3i(canal_x0 - 10, GROUND_Y + 9, canal_z0 - 2), Vector3i(canal_x0 - 4, GROUND_Y + 9, canal_z1 - 4), _pick_pal(pal, &"ashlar_moss", 0))
	# Right kerb of canal
	vol.fill_box(Vector3i(canal_x1 + 1, GROUND_Y, canal_z0), Vector3i(canal_x1 + 2, GROUND_Y + 1, canal_z1), _pick_pal(pal, &"carved_trim", 1))
	# Recessed Fire-Grate Sump pit at the rear end of the canal (z = canal_z0 - 8 .. canal_z0 - 1)
	vol.fill_box(Vector3i(canal_x0 + 3, GROUND_Y - 4, canal_z0 - 9), Vector3i(canal_x1 - 3, GROUND_Y - 1, canal_z0 - 1), 0)
	vol.fill_box(Vector3i(canal_x0 + 3, GROUND_Y - 5, canal_z0 - 9), Vector3i(canal_x1 - 3, GROUND_Y - 4, canal_z0 - 1), _pick_pal(pal, &"slate_dark", 0))
	# Iron grate bars spanning the quenched oil-fire pit + dying ember specks
	for gx in range(canal_x0 + 4, canal_x1 - 3, 3):
		vol.fill_box(Vector3i(gx, GROUND_Y - 1, canal_z0 - 9), Vector3i(gx, GROUND_Y - 1, canal_z0 - 1), _pick_pal(pal, &"wrought_iron", gx))
	for gz in range(canal_z0 - 8, canal_z0 - 1, 3):
		vol.fill_box(Vector3i(canal_x0 + 4, GROUND_Y - 1, gz), Vector3i(canal_x1 - 4, GROUND_Y - 1, gz), _pick_pal(pal, &"wrought_iron", gz))
	vol.fill_box(Vector3i(canal_x0 + 7, GROUND_Y - 3, canal_z0 - 6), Vector3i(canal_x1 - 7, GROUND_Y - 3, canal_z0 - 4), _pick_pal(pal, &"ember_core", 0))

	# 3. Rear Sanctuary Back Wall (z = cz - 46 .. cz - 40) + Stepped Dais + Ornate Secret Vault Door
	var back_z := cz - 42
	for y in range(GROUND_Y, GROUND_Y + 62):
		for x in range(cx - 56, cx + 57):
			var bh := RealmRng.draw_int_range(vault_seed, x * 59 + y * 131, RealmRng.STREAM_CNT_DUNGEON_PLAN, 23, 0, 0, 31)
			var is_course := (y % 6 == 0) or ((x + (y / 6) * 5) % 10 == 0)
			var bg := &"ashlar_dark" if is_course else (&"ashlar_moss" if (bh >= 25 and y < GROUND_Y + 34) else &"ashlar_stone")
			vol.fill_box(Vector3i(x, y, back_z - 4), Vector3i(x, y, back_z), _pick_pal(pal, bg, bh))

	# Raised Sanctuary Dais Steps before the Vault Door (z = back_z + 1 .. back_z + 12)
	vol.fill_box(Vector3i(cx - 24, GROUND_Y, back_z + 1), Vector3i(cx + 24, GROUND_Y + 3, back_z + 8), _pick_pal(pal, &"carved_trim", 0))
	vol.fill_box(Vector3i(cx - 28, GROUND_Y, back_z + 9), Vector3i(cx + 28, GROUND_Y + 1, back_z + 13), _pick_pal(pal, &"flagstone", 1))

	# Recessed Ornate Iron-Bound Secret Reliquary Vault Door (center x = cx - 14 .. cx + 14, y = GROUND_Y + 4 .. GROUND_Y + 42)
	_stamp_reliquary_vault_door(vol, pal, cx, GROUND_Y + 4, back_z)

	# 4. Left & Right Buttressed Ashlar Side Walls + Crystal Sconce Alcoves (x = cx - 54 and cx + 54)
	for side: int in [-1, 1]:
		var wx := cx + side * 52
		for z in range(back_z - 2, cz + 44):
			for y in range(GROUND_Y, GROUND_Y + 60):
				var sh := RealmRng.draw_int_range(vault_seed, z * 41 + y * 83 + side * 19, RealmRng.STREAM_CNT_DUNGEON_PLAN, 29, 0, 0, 31)
				var sg := &"ashlar_moss" if (sh >= 24 and y < GROUND_Y + 30) else (&"ashlar_dark" if (y % 7 == 0) else &"ashlar_stone")
				var x0 := wx if side > 0 else wx - 4
				var x1 := wx + 4 if side > 0 else wx
				vol.fill_box(Vector3i(x0, y, z), Vector3i(x1, y, z), _pick_pal(pal, sg, sh))

	# 5. Four Soaring Carved Gothic Ribbed Stone Arches + Buttress Pilasters & Crystal Sconces
	var arch_z_list: Array[int] = [cz - 34, cz - 14, cz + 8, cz + 28]
	for az: int in arch_z_list:
		_stamp_gothic_ribbed_arch(vol, pal, cx, az)

	# 6. Counterweight Portcullis Gothic Alcove Archway (right-rear wing x = cx + 22, z = cz - 28)
	_stamp_portcullis_stone_arch(vol, pal, cx + 24, cz - 28)

	# 7. Obelisk Stepped Octagonal Stone Plinth (mid-left x = cx - 24, z = cz - 18)
	_stamp_obelisk_plinth(vol, pal, cx - 24, cz - 18)

	# 8. Three Carved Stone Pedestal Bases for the Bronze Mirrors + Sacred Brazier Plinth
	_stamp_mirror_column_base(vol, pal, cx + 23, cz - 7)    # Mirror 1 (mid-right)
	_stamp_mirror_column_base(vol, pal, cx - 12, cz - 10)   # Mirror 2 (mid-left-center)
	_stamp_mirror_column_base(vol, pal, cx + 10, cz - 22)   # Mirror 3 (rear-right-center)
	_stamp_brazier_plinth(vol, pal, cx + 18, cz + 18)       # Sacred Oil Brazier (front-right)

	# 9. Counterweight Ashlar Ballast Crates resting beside Pressure Plates (right-mid)
	_stamp_stone_ballast_crate(vol, pal, cx + 29, GROUND_Y, cz - 14)
	_stamp_stone_ballast_crate(vol, pal, cx + 33, GROUND_Y, cz - 10)

	# 10. Overhead dark vaulted stone ceiling ribs closing the subterranean cavern cleanly
	vol.fill_box(Vector3i(cx - 56, GROUND_Y + 60, back_z - 4), Vector3i(cx + 56, GROUND_Y + 64, cz + 44), _pick_pal(pal, &"ashlar_dark", 1))

	vol.bake_sky()

	var offset := Vector3(-float(cx), -float(GROUND_Y), -float(cz))
	var chunks := vol.build_chunks(64, VOX_SCALE, offset, false)
	var mesh_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.name = "VaultVoxelChunk_%d" % mesh_count
			mi.mesh = m
			for si in m.get_surface_count():
				var sname := m.surface_get_name(si)
				mi.set_surface_override_material(si, _voxel_glow_mat if sname == "glow" else _voxel_mat)
			_voxel_root.add_child(mi)
			mesh_count += 1

	return {"chunks": mesh_count, "arches": arch_z_list.size()}


func _stamp_reliquary_vault_door(vol: VoxelVolume, pal: VoxelPalette, cx: int, base_y: int, back_z: int) -> void:
	var half_w := 14
	var arch_spring := 22
	var door_top := 36
	# Carved Gothic stone archivolt surround protruding forward (back_z + 1 .. back_z + 3)
	for dy in range(0, door_top + 6):
		var y := base_y + dy
		var span := half_w + 4
		if dy > arch_spring:
			var frac := float(dy - arch_spring) / float(door_top + 6 - arch_spring)
			span = maxi(3, int(round(float(half_w + 4) * sqrt(maxf(0.0, 1.0 - frac * frac)))))
		for dx in range(-span, span + 1):
			var inner_span := maxi(0, span - 4)
			if absi(dx) >= inner_span or dy >= door_top + 2:
				var g_arch := &"bronze_gilt" if (dy == door_top + 4 and absi(dx) <= 2) else &"carved_trim"
				vol.fill_box(Vector3i(cx + dx, y, back_z + 1), Vector3i(cx + dx, y, back_z + 3), _pick_pal(pal, g_arch, dx + dy))
			else:
				# Heavy iron-bound dark-oak vault door leaves
				var is_iron_band := (dy % 8 == 0) or (absi(dx) <= 1) or (absi(dx) == inner_span - 1)
				var is_gold_seam := vault_unlocked and (absi(dx) == 0 and dy > 3 and dy < door_top - 3)
				var dg := &"rune_gold" if is_gold_seam else (&"wrought_iron" if is_iron_band else &"vault_oak")
				vol.set_voxel(cx + dx, y, back_z + 1, _pick_pal(pal, dg, dx * 3 + dy))
				if is_iron_band and (dx % 4 == 0):
					vol.set_voxel(cx + dx, y, back_z + 2, _pick_pal(pal, &"brass_bright", dx + dy))


func _stamp_gothic_ribbed_arch(vol: VoxelVolume, pal: VoxelPalette, cx: int, az: int) -> void:
	var half_span := 48
	var spring_y := GROUND_Y + 30
	var crown_y := GROUND_Y + 59
	# Left and right stepped stone pilasters + glowing crystal sconce brackets
	for side: int in [-1, 1]:
		var px := cx + side * half_span
		vol.fill_box(Vector3i(px - 3, GROUND_Y, az - 3), Vector3i(px + 3, spring_y, az + 3), _pick_pal(pal, &"carved_trim", az))
		vol.fill_box(Vector3i(px - 4, GROUND_Y, az - 4), Vector3i(px + 4, GROUND_Y + 4, az + 4), _pick_pal(pal, &"ashlar_moss", az + side))
		# Wall-mounted crystal sconce lantern facing inward toward nave
		var sx := px - side * 4
		vol.fill_box(Vector3i(sx - 1, GROUND_Y + 18, az - 1), Vector3i(sx + 1, GROUND_Y + 19, az + 1), _pick_pal(pal, &"wrought_iron", 0))
		vol.fill_box(Vector3i(sx - 1, GROUND_Y + 20, az - 1), Vector3i(sx + 1, GROUND_Y + 24, az + 1), _pick_pal(pal, &"crystal_cyan", az))
		vol.fill_box(Vector3i(sx - 1, GROUND_Y + 25, az - 1), Vector3i(sx + 1, GROUND_Y + 25, az + 1), _pick_pal(pal, &"bronze_gilt", 0))

	# Pointed Gothic stone ceiling rib curving from spring_y up to crown_y
	for step in range(0, half_span + 1):
		var frac := float(step) / float(half_span)
		var ry := spring_y + int(round(float(crown_y - spring_y) * sin(frac * PI * 0.5)))
		for side: int in [-1, 1]:
			var rx := cx + side * (half_span - step)
			var rg := &"bronze_gilt" if step >= half_span - 2 else (&"carved_trim" if step % 6 != 0 else &"ashlar_moss")
			vol.fill_box(Vector3i(rx, ry, az - 2), Vector3i(rx, mini(LOT_H - 1, ry + 3), az + 2), _pick_pal(pal, rg, step))


func _stamp_portcullis_stone_arch(vol: VoxelVolume, pal: VoxelPalette, px: int, pz: int) -> void:
	# Massive carved stone archway framing the hanging iron-chain counterweight portcullis
	var half_w := 11
	var top_y := GROUND_Y + 34
	for side: int in [-1, 1]:
		var x0 := px + side * half_w - 2
		var x1 := px + side * half_w + 2
		vol.fill_box(Vector3i(x0, GROUND_Y, pz - 3), Vector3i(x1, top_y, pz + 3), _pick_pal(pal, &"ashlar_stone", side))
	vol.fill_box(Vector3i(px - half_w - 2, top_y - 4, pz - 3), Vector3i(px + half_w + 2, top_y + 2, pz + 3), _pick_pal(pal, &"carved_trim", 0))
	# Recessed dark passage behind the portcullis archway
	vol.fill_box(Vector3i(px - half_w + 3, GROUND_Y, pz - 9), Vector3i(px + half_w - 3, top_y - 5, pz - 4), _pick_pal(pal, &"slate_dark", 0))


func _stamp_obelisk_plinth(vol: VoxelVolume, pal: VoxelPalette, ox: int, oz: int) -> void:
	vol.fill_box(Vector3i(ox - 8, GROUND_Y, oz - 8), Vector3i(ox + 8, GROUND_Y + 2, oz + 8), _pick_pal(pal, &"ashlar_stone", 0))
	vol.fill_box(Vector3i(ox - 6, GROUND_Y + 3, oz - 6), Vector3i(ox + 6, GROUND_Y + 6, oz + 6), _pick_pal(pal, &"carved_trim", 1))
	vol.fill_box(Vector3i(ox - 5, GROUND_Y + 7, oz - 5), Vector3i(ox + 5, GROUND_Y + 7, oz + 5), _pick_pal(pal, &"bronze_gilt", 0))


func _stamp_mirror_column_base(vol: VoxelVolume, pal: VoxelPalette, mx: int, mz: int) -> void:
	vol.fill_box(Vector3i(mx - 4, GROUND_Y, mz - 4), Vector3i(mx + 4, GROUND_Y + 2, mz + 4), _pick_pal(pal, &"carved_trim", mx))
	vol.fill_box(Vector3i(mx - 3, GROUND_Y + 3, mz - 3), Vector3i(mx + 3, GROUND_Y + 14, mz + 3), _pick_pal(pal, &"ashlar_stone", mz))
	vol.fill_box(Vector3i(mx - 4, GROUND_Y + 15, mz - 4), Vector3i(mx + 4, GROUND_Y + 16, mz + 4), _pick_pal(pal, &"bronze_gilt", mx + mz))


func _stamp_brazier_plinth(vol: VoxelVolume, pal: VoxelPalette, bx: int, bz: int) -> void:
	vol.fill_box(Vector3i(bx - 6, GROUND_Y, bz - 6), Vector3i(bx + 6, GROUND_Y + 2, bz + 6), _pick_pal(pal, &"carved_trim", 2))
	vol.fill_box(Vector3i(bx - 4, GROUND_Y + 3, bz - 4), Vector3i(bx + 4, GROUND_Y + 9, bz + 4), _pick_pal(pal, &"ashlar_dark", 0))
	vol.fill_box(Vector3i(bx - 5, GROUND_Y + 10, bz - 5), Vector3i(bx + 5, GROUND_Y + 11, bz + 5), _pick_pal(pal, &"bronze_gilt", 1))


func _stamp_stone_ballast_crate(vol: VoxelVolume, pal: VoxelPalette, bx: int, by: int, bz: int) -> void:
	vol.fill_box(Vector3i(bx - 2, by, bz - 2), Vector3i(bx + 2, by + 4, bz + 2), _pick_pal(pal, &"carved_trim", bx))
	vol.fill_box(Vector3i(bx - 2, by + 2, bz - 2), Vector3i(bx + 2, by + 2, bz + 2), _pick_pal(pal, &"wrought_iron", bz))


# ==============================================================================
# 2. Concentric Carved Rotating Rune Obelisk Pillar (3 Rotatable Rings + Reliefs)
# ==============================================================================

func _build_rotating_rune_obelisk() -> void:
	var ob_pos := Vector3(-1.50, 0.50, -1.125)   # atop stepped plinth at (cx - 24, cz - 18)
	var ob_root := Node3D.new()
	ob_root.name = "RuneDialObelisk"
	ob_root.position = ob_pos
	_mechanisms_root.add_child(ob_root)

	var stone_mat := _metal_stone_mat(Color("#474f5c"), 0.86, 0.08)
	var bronze_mat := _metal_stone_mat(Color("#c49232"), 0.32, 0.84)
	var cyan_rune_mat := _glow_mat(Color("#2ed4e8"), 1.65)
	var gold_rune_mat := _glow_mat(Color("#f2be48"), 1.65)

	var ring_radii := [0.34, 0.29, 0.24]
	var ring_heights := [0.46, 0.44, 0.42]
	var y_cursor := 0.0

	for r_idx in 3:
		var ring_node := Node3D.new()
		ring_node.name = "ObeliskRing_%d" % r_idx
		ring_node.position = Vector3(0.0, y_cursor + ring_heights[r_idx] * 0.5, 0.0)
		ring_node.rotation.y = obelisk_ring_angles[r_idx]
		ob_root.add_child(ring_node)
		_obelisk_rings.append(ring_node)

		var cyl := CylinderMesh.new()
		cyl.top_radius = ring_radii[r_idx]
		cyl.bottom_radius = ring_radii[r_idx] * 1.04
		cyl.height = ring_heights[r_idx]
		cyl.radial_segments = 12
		var drum := MeshInstance3D.new()
		drum.mesh = cyl
		drum.material_override = stone_mat
		ring_node.add_child(drum)

		# Bronze gear-tooth collar below each drum
		var collar := CylinderMesh.new()
		collar.top_radius = ring_radii[r_idx] * 1.09
		collar.bottom_radius = ring_radii[r_idx] * 1.09
		collar.height = 0.06
		collar.radial_segments = 16
		var c_mi := MeshInstance3D.new()
		c_mi.mesh = collar
		c_mi.position = Vector3(0.0, -ring_heights[r_idx] * 0.5 + 0.03, 0.0)
		c_mi.material_override = bronze_mat
		ring_node.add_child(c_mi)

		# 6 glowing etched geometric relief panels around the circumference (G-33 distinct shapes!)
		for sym_i in 6:
			var ang := float(sym_i) * (TAU / 6.0)
			var panel := Node3D.new()
			panel.position = Vector3(sin(ang) * (ring_radii[r_idx] + 0.014), 0.0, cos(ang) * (ring_radii[r_idx] + 0.014))
			panel.rotation.y = ang
			ring_node.add_child(panel)

			var gmat := gold_rune_mat if (sym_i == 0 or sym_i == 2) else cyan_rune_mat
			var bar := BoxMesh.new()
			bar.size = Vector3(0.11, 0.032, 0.018)
			var b1 := MeshInstance3D.new()
			b1.mesh = bar
			b1.position = Vector3(0.0, 0.065, 0.0)
			b1.material_override = gmat
			panel.add_child(b1)

			var bar2 := BoxMesh.new()
			bar2.size = Vector3(0.034 if (sym_i % 2 == 0) else 0.095, 0.12 if (sym_i % 2 == 0) else 0.034, 0.018)
			var b2 := MeshInstance3D.new()
			b2.mesh = bar2
			b2.position = Vector3(0.0, -0.02, 0.0)
			b2.material_override = gmat
			panel.add_child(b2)

		y_cursor += ring_heights[r_idx] + 0.04

	# Glowing faceted sapphire-gold crystal finial crowning the obelisk
	var cap_cone := CylinderMesh.new()
	cap_cone.top_radius = 0.02
	cap_cone.bottom_radius = 0.24
	cap_cone.height = 0.34
	cap_cone.radial_segments = 6
	var cap := MeshInstance3D.new()
	cap.mesh = cap_cone
	cap.position = Vector3(0.0, y_cursor + 0.18, 0.0)
	cap.material_override = _glow_mat(Color("#3adcf0"), 1.75)
	ob_root.add_child(cap)


# ==============================================================================
# 3. Flooded Teal Sluice Canal, Brass Wheel-Valve, Floating Timber Raft & Grate
# ==============================================================================

func _build_floodgate_sluice_canal_and_raft() -> void:
	var sluice_root := Node3D.new()
	sluice_root.name = "FloodgateSluiceCanal"
	_mechanisms_root.add_child(sluice_root)

	# Translucent shimmering teal water plane filling the carved stone canal trench
	var water_mesh := BoxMesh.new()
	water_mesh.size = Vector3(1.36, 0.05, 1.98)
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.08, 0.64, 0.72, 0.78)
	water_mat.emission_enabled = true
	water_mat.emission = Color("#1cccd8")
	water_mat.emission_energy_multiplier = 0.85
	water_mat.roughness = 0.14
	water_mat.metallic = 0.22
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water_plane = MeshInstance3D.new()
	_water_plane.name = "TealCanalWater"
	_water_plane.mesh = water_mesh
	_water_plane.position = Vector3(-1.06, -0.20 + canal_water_level_m, 0.62)
	_water_plane.material_override = water_mat
	sluice_root.add_child(_water_plane)

	# Raised lashed-oak timber raft floating atop the teal canal
	_raft_base_y = -0.14 + canal_water_level_m
	_raft_node = Node3D.new()
	_raft_node.name = "FloatingTimberRaft"
	_raft_node.position = Vector3(-1.05, _raft_base_y, 0.66)
	sluice_root.add_child(_raft_node)

	var wood_mat := _metal_stone_mat(Color("#8c5f35"), 0.86, 0.04)
	var rope_mat := _metal_stone_mat(Color("#c4a872"), 0.92, 0.0)
	var iron_mat := _metal_stone_mat(Color("#2a2e36"), 0.44, 0.80)

	for log_i in 5:
		var log_m := CylinderMesh.new()
		log_m.top_radius = 0.068
		log_m.bottom_radius = 0.068
		log_m.height = 0.96
		log_m.radial_segments = 8
		var lmi := MeshInstance3D.new()
		lmi.mesh = log_m
		lmi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		lmi.position = Vector3(-0.28 + float(log_i) * 0.14, 0.0, 0.0)
		lmi.material_override = wood_mat
		_raft_node.add_child(lmi)

	# Cross planks + hemp rope lashings on the timber raft
	for pz: float in [-0.30, 0.30]:
		var plank := BoxMesh.new()
		plank.size = Vector3(0.74, 0.045, 0.10)
		var pmi := MeshInstance3D.new()
		pmi.mesh = plank
		pmi.position = Vector3(0.0, 0.072, pz)
		pmi.material_override = rope_mat
		_raft_node.add_child(pmi)

	# Brass Spoked Wheel-Valve mounted prominently on the front-right stone sluice pier
	var valve_root := Node3D.new()
	valve_root.name = "BrassSluiceWheelValve"
	valve_root.position = Vector3(-0.32, 0.44, 0.96)
	valve_root.rotation_degrees = Vector3(0.0, -28.0, 0.0)
	sluice_root.add_child(valve_root)

	var brass_mat := _metal_stone_mat(Color("#e2b444"), 0.28, 0.88)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.18
	rim.outer_radius = 0.24
	var rim_mi := MeshInstance3D.new()
	rim_mi.mesh = rim
	rim_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	rim_mi.material_override = brass_mat
	valve_root.add_child(rim_mi)

	for sp_i in 4:
		var spoke := CylinderMesh.new()
		spoke.top_radius = 0.018
		spoke.bottom_radius = 0.018
		spoke.height = 0.42
		var smi := MeshInstance3D.new()
		smi.mesh = spoke
		smi.rotation_degrees = Vector3(float(sp_i) * 45.0, 0.0, 0.0)
		smi.material_override = brass_mat
		valve_root.add_child(smi)

	var axle := CylinderMesh.new()
	axle.top_radius = 0.042
	axle.bottom_radius = 0.042
	axle.height = 0.26
	var axle_mi := MeshInstance3D.new()
	axle_mi.mesh = axle
	axle_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	axle_mi.position = Vector3(-0.10, 0.0, 0.0)
	axle_mi.material_override = iron_mat
	valve_root.add_child(axle_mi)


# ==============================================================================
# 4. Hanging Iron-Chain Counterweight Portcullis & Dual Pressure Plates
# ==============================================================================

func _build_counterweight_portcullis_rig() -> void:
	var pc_root := Node3D.new()
	pc_root.name = "CounterweightPortcullisRig"
	pc_root.position = Vector3(1.50, 0.0, -1.75)   # inside right-rear Gothic archway (cx + 24, cz - 28)
	_mechanisms_root.add_child(pc_root)

	var iron_mat := _metal_stone_mat(Color("#252a32"), 0.40, 0.85)
	var bronze_mat := _metal_stone_mat(Color("#cfa03c"), 0.30, 0.85)
	var plate_mat := _metal_stone_mat(Color("#5d6470"), 0.82, 0.14)
	var glow_gold := _glow_mat(Color("#ffd65c"), 2.4)

	# Movable spiked wrought-iron portcullis gate leaf
	_portcullis_base_y = 0.06
	_portcullis_gate_node = Node3D.new()
	_portcullis_gate_node.name = "PortcullisGateLeaf"
	_portcullis_gate_node.position = Vector3(0.0, _portcullis_base_y + portcullis_lift_frac * 1.18, 0.0)
	pc_root.add_child(_portcullis_gate_node)

	for bx_i in range(-3, 4):
		var bar := CylinderMesh.new()
		bar.top_radius = 0.022
		bar.bottom_radius = 0.022
		bar.height = 1.48
		var bmi := MeshInstance3D.new()
		bmi.mesh = bar
		bmi.position = Vector3(float(bx_i) * 0.16, 0.74, 0.0)
		bmi.material_override = iron_mat
		_portcullis_gate_node.add_child(bmi)

		# Iron spike tip at bottom of each bar
		var spk := CylinderMesh.new()
		spk.top_radius = 0.026
		spk.bottom_radius = 0.004
		spk.height = 0.14
		var smi := MeshInstance3D.new()
		smi.mesh = spk
		smi.position = Vector3(float(bx_i) * 0.16, -0.04, 0.0)
		smi.material_override = iron_mat
		_portcullis_gate_node.add_child(smi)

	for hy: float in [0.22, 0.66, 1.10, 1.44]:
		var hbar := BoxMesh.new()
		hbar.size = Vector3(1.12, 0.052, 0.052)
		var hmi := MeshInstance3D.new()
		hmi.mesh = hbar
		hmi.position = Vector3(0.0, hy, 0.0)
		hmi.material_override = iron_mat
		_portcullis_gate_node.add_child(hmi)

	# Overhead twin bronze pulley wheels + hanging vertical iron chains + stone counterweights
	for side: float in [-0.54, 0.54]:
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.13
		wheel.bottom_radius = 0.13
		wheel.height = 0.06
		var wmi := MeshInstance3D.new()
		wmi.mesh = wheel
		wmi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		wmi.position = Vector3(side, 2.28, 0.14)
		wmi.material_override = bronze_mat
		pc_root.add_child(wmi)

		# Iron chain links descending cleanly from pulley to counterweight block
		for link_i in 12:
			var link := TorusMesh.new()
			link.inner_radius = 0.018
			link.outer_radius = 0.032
			var lmi := MeshInstance3D.new()
			lmi.mesh = link
			lmi.position = Vector3(side, 2.12 - float(link_i) * 0.11, 0.20)
			lmi.rotation_degrees = Vector3(90.0, 90.0 if (link_i % 2 == 0) else 0.0, 0.0)
			lmi.material_override = iron_mat
			pc_root.add_child(lmi)

		# Hanging iron-banded granite counterweight block
		var cw := BoxMesh.new()
		cw.size = Vector3(0.22, 0.34, 0.22)
		var cw_mi := MeshInstance3D.new()
		cw_mi.mesh = cw
		cw_mi.position = Vector3(side, 0.68, 0.20)
		cw_mi.material_override = plate_mat
		pc_root.add_child(cw_mi)

	# Dual Co-op Stone Pressure Plates right in front of the archway (plate_a & plate_b)
	for p_idx in 2:
		var px := -0.34 if p_idx == 0 else 0.34
		var plate := BoxMesh.new()
		plate.size = Vector3(0.50, 0.05, 0.50)
		var pmi := MeshInstance3D.new()
		pmi.mesh = plate
		pmi.position = Vector3(px, 0.025, 0.72)
		pmi.material_override = plate_mat
		pc_root.add_child(pmi)

		var trim := BoxMesh.new()
		trim.size = Vector3(0.54, 0.022, 0.54)
		var tmi := MeshInstance3D.new()
		tmi.mesh = trim
		tmi.position = Vector3(px, 0.012, 0.72)
		tmi.material_override = glow_gold
		pc_root.add_child(tmi)


# ==============================================================================
# 5. Ignited Sacred Bronze Brazier + 3 Angled Bronze Mirrors + Golden Light Beam
# ==============================================================================

func _build_brazier_mirrors_and_volumetric_beam() -> void:
	var relay_root := Node3D.new()
	relay_root.name = "BrazierMirrorRelayRig"
	_mechanisms_root.add_child(relay_root)

	var bronze_mat := _metal_stone_mat(Color("#c89432"), 0.24, 0.88)
	var mirror_glass_mat := StandardMaterial3D.new()
	mirror_glass_mat.albedo_color = Color("#f5db94")
	mirror_glass_mat.metallic = 0.86
	mirror_glass_mat.roughness = 0.14
	mirror_glass_mat.emission_enabled = true
	mirror_glass_mat.emission = Color("#e8b848")
	mirror_glass_mat.emission_energy_multiplier = 0.72
	var iron_mat := _metal_stone_mat(Color("#252830"), 0.42, 0.84)

	# Sacred Oil Brazier at front-right (cx + 18, cz + 18 -> world +1.125, +1.125)
	var brazier_pos := Vector3(1.125, 0.72, 1.125)
	var br_node := Node3D.new()
	br_node.name = "SacredOilBrazier"
	br_node.position = brazier_pos
	relay_root.add_child(br_node)

	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.36
	bowl.bottom_radius = 0.19
	bowl.height = 0.26
	bowl.radial_segments = 12
	var bowl_mi := MeshInstance3D.new()
	bowl_mi.mesh = bowl
	bowl_mi.position = Vector3(0.0, 0.13, 0.0)
	bowl_mi.material_override = bronze_mat
	br_node.add_child(bowl_mi)

	var coal_disc := CylinderMesh.new()
	coal_disc.top_radius = 0.29
	coal_disc.bottom_radius = 0.29
	coal_disc.height = 0.06
	var coal_mi := MeshInstance3D.new()
	coal_mi.mesh = coal_disc
	coal_mi.position = Vector3(0.0, 0.24, 0.0)
	coal_mi.material_override = _glow_mat(Color("#f05a14"), 2.1)
	br_node.add_child(coal_mi)

	# Sculpted layered orange-gold flame tongues dancing above the bronze bowl
	var flame_specs := [
		[Vector3(0.0, 0.42, 0.0), 0.14, 0.40, Color("#ffd458"), 2.3],
		[Vector3(-0.10, 0.36, 0.05), 0.10, 0.30, Color("#ff841a"), 2.0],
		[Vector3(0.10, 0.35, -0.06), 0.09, 0.28, Color("#e85810"), 1.9],
		[Vector3(0.02, 0.37, 0.10), 0.08, 0.26, Color("#ffa628"), 2.0],
	]
	for fs: Array in flame_specs:
		var fcone := CylinderMesh.new()
		fcone.top_radius = 0.012
		fcone.bottom_radius = float(fs[1])
		fcone.height = float(fs[2])
		fcone.radial_segments = 7
		var fmi := MeshInstance3D.new()
		fmi.mesh = fcone
		fmi.position = fs[0] as Vector3
		fmi.material_override = _glow_mat(fs[3] as Color, float(fs[4]))
		br_node.add_child(fmi)
		_flame_tongues.append(fmi)

	# 3 Angled Bronze Mirror Pedestal Heads (mounted atop the 3 voxel stone columns)
	var mirror_coords: Array[Dictionary] = [
		{"name": "MirrorPedestal_1", "pos": Vector3(1.4375, 1.24, -0.4375), "yaw_deg": -52.0},
		{"name": "MirrorPedestal_2", "pos": Vector3(-0.750, 1.24, -0.6250), "yaw_deg": 48.0},
		{"name": "MirrorPedestal_3", "pos": Vector3(0.6250, 1.28, -1.3750), "yaw_deg": -125.0},
	]
	for mc: Dictionary in mirror_coords:
		var m_head := Node3D.new()
		m_head.name = String(mc["name"])
		m_head.position = mc["pos"] as Vector3
		m_head.rotation_degrees = Vector3(0.0, float(mc["yaw_deg"]), 0.0)
		relay_root.add_child(m_head)
		_mirror_heads.append(m_head)

		# Bronze U-cradle & angled mirror frame
		var cradle := BoxMesh.new()
		cradle.size = Vector3(0.46, 0.06, 0.10)
		var cmi := MeshInstance3D.new()
		cmi.mesh = cradle
		cmi.position = Vector3(0.0, -0.22, 0.0)
		cmi.material_override = iron_mat
		m_head.add_child(cmi)

		var frame := BoxMesh.new()
		frame.size = Vector3(0.44, 0.44, 0.065)
		var fmi := MeshInstance3D.new()
		fmi.mesh = frame
		fmi.material_override = bronze_mat
		m_head.add_child(fmi)

		var face := BoxMesh.new()
		face.size = Vector3(0.34, 0.34, 0.078)
		var face_mi := MeshInstance3D.new()
		face_mi.mesh = face
		face_mi.material_override = mirror_glass_mat
		m_head.add_child(face_mi)

	# Crisp Golden Volumetric Light-Beam zigzagging Brazier -> M1 -> M2 -> M3 -> Vault Door Clasp!
	var beam_waypoints: Array[Vector3] = [
		brazier_pos + Vector3(0.0, 0.42, 0.0),
		Vector3(1.4375, 1.24, -0.4375),
		Vector3(-0.750, 1.24, -0.6250),
		Vector3(0.6250, 1.28, -1.3750),
		Vector3(0.0, 1.44, -2.42),   # Center Reliquary Vault Door Wax Clasp!
	]

	var core_mat := _glow_mat(Color("#ffdf6c"), 2.4)
	var sheath_mat := StandardMaterial3D.new()
	sheath_mat.albedo_color = Color(1.0, 0.72, 0.18, 0.22)
	sheath_mat.emission_enabled = true
	sheath_mat.emission = Color("#f0a420")
	sheath_mat.emission_energy_multiplier = 1.15
	sheath_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheath_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sheath_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	for seg_i in beam_waypoints.size() - 1:
		var p0 := beam_waypoints[seg_i]
		var p1 := beam_waypoints[seg_i + 1]
		var seg_node := _make_beam_segment(p0, p1, core_mat, sheath_mat, "GoldenBeamSeg_%d" % seg_i)
		seg_node.visible = beam_active
		_vfx_root.add_child(seg_node)
		_beam_nodes.append(seg_node)

		# Spawn glowing golden dust motes drifting along each beam leg
		for m_i in 5:
			var mote_mesh := SphereMesh.new()
			mote_mesh.radius = 0.018
			mote_mesh.height = 0.036
			var mmi := MeshInstance3D.new()
			mmi.mesh = mote_mesh
			mmi.material_override = core_mat
			_vfx_root.add_child(mmi)
			_mote_entries.append({
				"node": mmi,
				"p0": p0,
				"p1": p1,
				"phase": float(m_i) / 5.0 + float(seg_i) * 0.17,
				"speed": 0.18 + float(m_i % 3) * 0.06,
			})

	# Crisp golden impact flare right on the melted crimson wax clasp (preserving medallion detail!)
	var flare := SphereMesh.new()
	flare.radius = 0.095
	flare.height = 0.19
	var flare_mi := MeshInstance3D.new()
	flare_mi.name = "VaultClaspBeamFlare"
	flare_mi.mesh = flare
	flare_mi.position = Vector3(0.0, 1.44, -2.40)
	flare_mi.material_override = _glow_mat(Color("#ffd85c"), 2.3)
	flare_mi.visible = beam_active
	_vfx_root.add_child(flare_mi)
	_beam_nodes.append(flare_mi)


func _make_beam_segment(p0: Vector3, p1: Vector3, core_mat: Material, sheath_mat: Material, seg_name: String) -> Node3D:
	var holder := Node3D.new()
	holder.name = seg_name
	var mid := (p0 + p1) * 0.5
	var dir := p1 - p0
	var length := dir.length()
	holder.position = mid
	if length > 0.001:
		var up_axis := dir / length
		var ref := Vector3.RIGHT if absf(up_axis.dot(Vector3.UP)) > 0.95 else Vector3.UP
		var right := ref.cross(up_axis).normalized()
		var fwd := right.cross(up_axis).normalized()
		holder.basis = Basis(right, up_axis, fwd)

	var core_cyl := CylinderMesh.new()
	core_cyl.top_radius = 0.022
	core_cyl.bottom_radius = 0.022
	core_cyl.height = length
	core_cyl.radial_segments = 8
	var cmi := MeshInstance3D.new()
	cmi.mesh = core_cyl
	cmi.material_override = core_mat
	holder.add_child(cmi)

	var outer_cyl := CylinderMesh.new()
	outer_cyl.top_radius = 0.078
	outer_cyl.bottom_radius = 0.078
	outer_cyl.height = length
	outer_cyl.radial_segments = 10
	var omi := MeshInstance3D.new()
	omi.mesh = outer_cyl
	omi.material_override = sheath_mat
	holder.add_child(omi)
	return holder


# ==============================================================================
# 6. Ornate Vault Door 5-Seal Medallion Boss & Melted Wax Clasp
# ==============================================================================

func _build_ornate_vault_door_medallion() -> void:
	var med_root := Node3D.new()
	med_root.name = "VaultDoorSealMedallion"
	med_root.position = Vector3(0.0, 1.44, -2.48)
	_mechanisms_root.add_child(med_root)

	var bronze_mat := _metal_stone_mat(Color("#d8a63c"), 0.26, 0.88)
	var wax_mat := _metal_stone_mat(Color("#b62228"), 0.42, 0.08)
	var gold_glow := _glow_mat(Color("#f4be44"), 1.75)

	var outer_ring := TorusMesh.new()
	outer_ring.inner_radius = 0.36
	outer_ring.outer_radius = 0.46
	_vault_seal_ring = MeshInstance3D.new()
	_vault_seal_ring.mesh = outer_ring
	_vault_seal_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_vault_seal_ring.material_override = bronze_mat
	med_root.add_child(_vault_seal_ring)

	# 5 glowing golden seal-tumbler nodes spaced at 72° around the vault medallion
	for i in 5:
		var ang := float(i) * (TAU / 5.0) + PI * 0.5
		var orb := SphereMesh.new()
		orb.radius = 0.068
		orb.height = 0.136
		var omi := MeshInstance3D.new()
		omi.mesh = orb
		omi.position = Vector3(cos(ang) * 0.41, sin(ang) * 0.41, 0.04)
		omi.material_override = gold_glow
		med_root.add_child(omi)

	# Crimson melted wax clasp boss right at medallion center
	var wax_disc := CylinderMesh.new()
	wax_disc.top_radius = 0.18
	wax_disc.bottom_radius = 0.22
	wax_disc.height = 0.08
	var wmi := MeshInstance3D.new()
	wmi.mesh = wax_disc
	wmi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	wmi.position = Vector3(0.0, 0.0, 0.04)
	wmi.material_override = wax_mat
	med_root.add_child(wmi)


# ==============================================================================
# 7. Four Engraved Musical Floor Flagstones (G-33 Luminous Geometric Reliefs)
# ==============================================================================

func _build_acoustic_bell_flagstones() -> void:
	var stone_root := Node3D.new()
	stone_root.name = "AcousticBellFlagstones"
	_mechanisms_root.add_child(stone_root)

	var slate_mat := _metal_stone_mat(Color("#2a303a"), 0.80, 0.12)
	var brass_mat := _metal_stone_mat(Color("#cfa03c"), 0.32, 0.82)

	var flag_specs := [
		{"pos": Vector3(-0.34, 0.035, 0.24), "col": Color("#ffaa34"), "shape": "chevron"},
		{"pos": Vector3(0.06, 0.035, 0.46),  "col": Color("#38dcf0"), "shape": "diamond"},
		{"pos": Vector3(0.46, 0.035, 0.24),  "col": Color("#f5cc42"), "shape": "triangle"},
		{"pos": Vector3(0.06, 0.035, -0.08), "col": Color("#efe4cc"), "shape": "ring"},
	]

	for fs: Dictionary in flag_specs:
		var tile := Node3D.new()
		tile.position = fs["pos"] as Vector3
		stone_root.add_child(tile)

		var slab := BoxMesh.new()
		slab.size = Vector3(0.34, 0.055, 0.34)
		var smi := MeshInstance3D.new()
		smi.mesh = slab
		smi.material_override = slate_mat
		tile.add_child(smi)

		var rim := BoxMesh.new()
		rim.size = Vector3(0.37, 0.025, 0.37)
		var rmi := MeshInstance3D.new()
		rmi.mesh = rim
		rmi.position = Vector3(0.0, -0.015, 0.0)
		rmi.material_override = brass_mat
		tile.add_child(rmi)

		var gmat := _glow_mat(fs["col"] as Color, 1.85)
		_flagstone_glow_mats.append(gmat)

		var shape_name := String(fs["shape"])
		if shape_name == "ring":
			var tr := TorusMesh.new()
			tr.inner_radius = 0.065
			tr.outer_radius = 0.105
			var tmi := MeshInstance3D.new()
			tmi.mesh = tr
			tmi.position = Vector3(0.0, 0.036, 0.0)
			tmi.material_override = gmat
			tile.add_child(tmi)
		elif shape_name == "diamond":
			var dm := BoxMesh.new()
			dm.size = Vector3(0.15, 0.024, 0.15)
			var dmi := MeshInstance3D.new()
			dmi.mesh = dm
			dmi.position = Vector3(0.0, 0.035, 0.0)
			dmi.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			dmi.material_override = gmat
			tile.add_child(dmi)
		elif shape_name == "triangle":
			var pr := CylinderMesh.new()
			pr.top_radius = 0.115
			pr.bottom_radius = 0.115
			pr.height = 0.024
			pr.radial_segments = 3
			var pmi := MeshInstance3D.new()
			pmi.mesh = pr
			pmi.position = Vector3(0.0, 0.035, 0.0)
			pmi.material_override = gmat
			tile.add_child(pmi)
		else:
			# Inverted chevron bars
			for side_s: float in [-1.0, 1.0]:
				var bar := BoxMesh.new()
				bar.size = Vector3(0.14, 0.024, 0.036)
				var bmi := MeshInstance3D.new()
				bmi.mesh = bar
				bmi.position = Vector3(side_s * 0.042, 0.035, 0.0)
				bmi.rotation_degrees = Vector3(0.0, side_s * 34.0, 0.0)
				bmi.material_override = gmat
				tile.add_child(bmi)


# ==============================================================================
# 8. Atmospheric Subterranean Lighting, Quench Steam Wisps & Brazier Sparks
# ==============================================================================

func _build_lights_and_atmospheric_vfx() -> void:
	# 1. Warm roaring firelight from Sacred Oil Brazier (front-right)
	_brazier_light = OmniLight3D.new()
	_brazier_light.name = "SacredBrazierLight"
	_brazier_light.position = Vector3(1.125, 1.32, 1.125)
	_brazier_light.light_color = Color("#ff8f2e")
	_brazier_light.light_energy = 3.2 if brazier_lit else 0.0
	_brazier_light.omni_range = 7.2
	_brazier_light.omni_attenuation = 1.55
	_brazier_light.shadow_enabled = true
	_lights_root.add_child(_brazier_light)

	# 2. Luminous turquoise-teal reflections rising from the Flooded Sluice Canal (front-left)
	_canal_light = OmniLight3D.new()
	_canal_light.name = "FloodedCanalTealLight"
	_canal_light.position = Vector3(-1.05, 0.56, 0.55)
	_canal_light.light_color = Color("#1ed8e6")
	_canal_light.light_energy = 2.35
	_canal_light.omni_range = 6.2
	_canal_light.omni_attenuation = 1.6
	_lights_root.add_child(_canal_light)

	# 3. Cool crystalline glow illuminating the Rotating Rune Obelisk
	_obelisk_light = OmniLight3D.new()
	_obelisk_light.name = "RuneObeliskGlowLight"
	_obelisk_light.position = Vector3(-1.50, 1.55, -0.78)
	_obelisk_light.light_color = Color("#4ad4ec")
	_obelisk_light.light_energy = 1.55
	_obelisk_light.omni_range = 4.6
	_lights_root.add_child(_obelisk_light)

	# 4. Radiant golden highlight where the mirror beam strikes the Reliquary Vault Door clasp!
	_beam_clasp_light = OmniLight3D.new()
	_beam_clasp_light.name = "VaultClaspBeamLight"
	_beam_clasp_light.position = Vector3(0.0, 1.50, -2.05)
	_beam_clasp_light.light_color = Color("#f6be48")
	_beam_clasp_light.light_energy = 2.15 if beam_active else 0.35
	_beam_clasp_light.omni_range = 6.0
	_lights_root.add_child(_beam_clasp_light)

	# 5. Four cool sapphire crystal wall sconce shafts illuminating the vaulted Gothic stone arches
	var sconce_coords := [
		Vector3(-2.65, 1.75, -2.10),
		Vector3(2.65, 1.75, -2.10),
		Vector3(-2.65, 1.75, 0.48),
		Vector3(2.65, 1.75, 0.48),
	]
	for si in sconce_coords.size():
		var sl := OmniLight3D.new()
		sl.name = "CrystalSconceLight_%d" % si
		sl.position = sconce_coords[si]
		sl.light_color = Color("#4c98d8")
		sl.light_energy = 1.15
		sl.omni_range = 6.8
		_lights_root.add_child(sl)
		_sconce_lights.append(sl)

	# 6. 22 Rising translucent white-teal MatterSim Steam Wisps above the quenched Fire-Grate Sump
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_color = Color(0.84, 0.94, 0.98, 0.34)
	steam_mat.emission_enabled = true
	steam_mat.emission = Color("#a8e6f0")
	steam_mat.emission_energy_multiplier = 0.55
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var grate_center := Vector3(-1.06, 0.14, -0.68)
	for wi in 22:
		var ox := (RealmRng.draw_f01(vault_seed, wi, RealmRng.STREAM_FIRE_SPREAD, 301, 0) - 0.5) * 0.62
		var oz := (RealmRng.draw_f01(vault_seed, wi, RealmRng.STREAM_FIRE_SPREAD, 302, 0) - 0.5) * 0.42
		var smesh := SphereMesh.new()
		smesh.radius = 0.085 + float(wi % 4) * 0.022
		smesh.height = smesh.radius * 1.65
		var smi := MeshInstance3D.new()
		smi.mesh = smesh
		smi.material_override = steam_mat
		smi.visible = fire_quenched
		_vfx_root.add_child(smi)
		_steam_entries.append({
			"node": smi,
			"base_pos": grate_center + Vector3(ox, 0.0, oz),
			"phase": float(wi) / 22.0,
			"speed": 0.24 + float(wi % 5) * 0.05,
			"drift_x": (float(wi % 3) - 1.0) * 0.09,
			"drift_z": -0.06 + float(wi % 4) * 0.03,
		})

	# 7. 18 Rising golden-orange ember sparks above the Sacred Oil Brazier
	var spark_mat := _glow_mat(Color("#ffaa32"), 2.4)
	var brazier_top := Vector3(1.125, 1.15, 1.125)
	for spi in 18:
		var spm := BoxMesh.new()
		spm.size = Vector3(0.028, 0.028, 0.028)
		var spmi := MeshInstance3D.new()
		spmi.mesh = spm
		spmi.material_override = spark_mat
		spmi.visible = brazier_lit
		_vfx_root.add_child(spmi)
		_spark_entries.append({
			"node": spmi,
			"base_pos": brazier_top,
			"phase": float(spi) / 18.0,
			"speed": 0.34 + float(spi % 4) * 0.07,
			"radius": 0.09 + float(spi % 3) * 0.06,
		})

	step_vault(0.36)


# ==============================================================================
# Material & Palette Helpers
# ==============================================================================

static func _pick_pal(pal: VoxelPalette, group: StringName, idx: int) -> int:
	var arr: Array = pal.groups.get(group, [])
	if arr.is_empty():
		return 1
	return int(arr[posmod(idx, arr.size())])


static func _metal_stone_mat(albedo: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	m.metallic = metallic
	return m


static func _glow_mat(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.roughness = 0.25
	return m
