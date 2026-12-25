class_name RetinueWarCouncilBuilder
extends Node3D
## Procedural 3D Barony-Scale (`1/16 m`) Dusk Hilltop War-Council & Tactical Shield-Wall Diorama Builder
## (`game/people/retinue/retinue_war_council_builder.gd`).
##
## Builds a self-contained, grounded, zero-orphan 3D medieval war-council ridge under `self`:
##   - Wind-swept dusk stone overlook terrace, mossy parapet stones, heather-tufted grassy ridge,
##     gnarled flanking highland pines & crackling stone-ringed watch-fire brazier
##   - Tall oak heraldic war-banner standard flying a crimson-and-gold quartered pennant
##     (strictly matte non-swaying `Surface.CLOTH` per STYLE_RULES §3.4)
##   - Timber campaign map-table with unrolled parchment war-map, tactical pawns, brass compass &
##     warm glowing brass campaign lantern
##   - 5 distinct articulated Barony-scale (`1/16 m`) voxel companions arrayed in a heroic `SHIELD_WALL`
##     tactical arc (Shieldbearer Veteran with Tower Shield, Hooded Hedge Chirurgeon with herb satchel,
##     Robed Wandering Friar with sanctum censer, Forest-Cloak Poacher with yew longbow, Leather-Apron
##     Guild Artificer with brass goggles & forge war-hammer)
##   - Glowing `SHIELD_WALL` tactical floor arc, forward formation chevrons & floating G-33
##     colour-blind-safe 3D geometric role emblems above each companion
##
## Strictly deterministic via `RealmRng` & `VoxelVolume.hash3` (ZERO raw RNG, ZERO player singletons,
## ZERO floating voxels in companion rigs, ZERO leaked orphan nodes on teardown).

const S := 1.0 / 16.0
const VOL_SIZE := Vector3i(208, 128, 168)
const GROUND_Y := 24
const LIGHT_DIR := Vector3(0.45, 0.55, 0.70)

## Compact 8-bit palette for dusk war-council overlook, banner, map-table & 5 companions (< 255 entries).
const _COUNCIL_PALETTE := [
	# Hilltop stone overlook, flagstones, grass ridge & foliage
	[&"grass",        ["#36522e", "#2b4225", "#436236", "#23361e"], 0.0, false, VoxelPalette.Surface.GRASS],
	[&"heather",      ["#6d476c", "#583758", "#845882"],            0.45, false, VoxelPalette.Surface.LEAF],
	[&"moss",         ["#3d6232", "#305028", "#4c743c"],            0.0, false, VoxelPalette.Surface.GRASS],
	[&"dirt",         ["#58422f", "#473424", "#695039", "#38281c"], 0.0, false, VoxelPalette.Surface.SOIL],
	[&"flagstone",    ["#7b7870", "#6a6760", "#8c8980", "#595650"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"ashlar",       ["#8e887d", "#7a756b", "#68635b", "#9e988c"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"dstone",       ["#4e4c49", "#403e3c", "#5d5a56", "#32302e"], 0.0, false, VoxelPalette.Surface.STONE],
	[&"pinebark",     ["#4c3626", "#3d2b1e", "#5b4230"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"pineleaf",     ["#223d30", "#1a3126", "#2c4c3c"],            0.35, false, VoxelPalette.Surface.LEAF],
	[&"fern",         ["#386434", "#487842", "#2a4e28"],            0.65, false, VoxelPalette.Surface.LEAF],

	# Campaign map-table timber, oak standard pole, leather & metals
	[&"oak",          ["#6e4d2e", "#5a3e24", "#825d38", "#47301b"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"doak",         ["#442e1c", "#362416", "#543923"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"plank",        ["#8a633c", "#765432", "#9e7448", "#624428"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"iron",         ["#3d424b", "#2d3138", "#505763", "#1f2228"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"steel",        ["#9ba6b4", "#bcc6d4", "#788290", "#5b6470"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"brass",        ["#c89c32", "#e8be52", "#9e761e", "#f6d878"], 0.0, false, VoxelPalette.Surface.METAL],
	[&"gold",         ["#e2b22c", "#fad250", "#b28418"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"copper",       ["#c46e3c", "#df8a54", "#964e26"],            0.0, false, VoxelPalette.Surface.METAL],
	[&"leather",      ["#724628", "#5a361e", "#8a5734", "#422614"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"apron_russet", ["#8c4424", "#70341a", "#a65630", "#542512"], 0.0, false, VoxelPalette.Surface.WOOD],
	[&"boot",         ["#34241a", "#261a12", "#463224"],            0.0, false, VoxelPalette.Surface.WOOD],
	[&"yew",          ["#9a6a34", "#7c5224", "#b47f42"],            0.0, false, VoxelPalette.Surface.WOOD],

	# Strictly matte non-swaying cloth, heraldic banner, parchment & companion garments (STYLE_RULES §3.4)
	[&"her_crimson",  ["#981c1e", "#b4282a", "#6e1114", "#c63436"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"her_gold",     ["#c49622", "#d8ab34", "#987014"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"parchment",    ["#efe2c0", "#dfd0aa", "#f7eed6", "#c8b68c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"ink_river",    ["#2c5882", "#3c6fa0"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"ink_dark",     ["#34261e", "#4c382c"],                       0.0, false, VoxelPalette.Surface.CLOTH],
	[&"navy_tabard",  ["#244678", "#325c98", "#183258", "#4270b2"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"sage_cloak",   ["#386852", "#4a8268", "#264c3b", "#5c987c"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"friar_robe",   ["#6e4d36", "#5a3d29", "#845e44", "#442d1d"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"forest_cloak", ["#2c5634", "#3c6e44", "#1d3d24", "#4d8456"], 0.0, false, VoxelPalette.Surface.CLOTH],
	[&"slate_tunic",  ["#464e5a", "#586270", "#333942"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"linen",        ["#e6dec8", "#d2c8b0", "#bab098"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"rope",         ["#b89e6c", "#9c8456", "#ceb582"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"trousers",     ["#4a3e34", "#3a3028", "#5c4e42"],            0.0, false, VoxelPalette.Surface.CLOTH],
	[&"codex_violet", ["#583882", "#724ca6", "#3d255c"],            0.0, false, VoxelPalette.Surface.CLOTH],

	# Skin, hair & beard tones for unmistakable medieval portraits
	[&"skin",         ["#e2b28e", "#ce9c78", "#b48362", "#f0c4a2"], 0.0, false, VoxelPalette.Surface.SKIN],
	[&"skin_warm",    ["#d09a72", "#b8825c", "#9e6c4a"],            0.0, false, VoxelPalette.Surface.SKIN],
	[&"hair_brown",   ["#4a301e", "#362214", "#5e3e28"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"hair_silver",  ["#b8b4ac", "#9a968e", "#d2cec6"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"hair_auburn",  ["#7c361e", "#5e2614", "#98462a"],            0.0, false, VoxelPalette.Surface.MATTE],
	[&"eye_dark",     ["#1a1614", "#2e2824"],                       0.0, false, VoxelPalette.Surface.MATTE],

	# Warm luminous light-bearing cores ONLY (campaign lantern, watch-fire embers, phials, censer)
	[&"lantern_core", ["#fff4b8", "#ffcb52", "#ff9a2e"],            0.0, true,  VoxelPalette.Surface.GLASS],
	[&"ember_glow",   ["#ff5818", "#ff9e24", "#ffe46c"],            0.0, true,  VoxelPalette.Surface.MATTE],
	[&"phial_green",  ["#3ef298", "#88ffbe"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"phial_amber",  ["#ffba38", "#ffe282"],                       0.0, true,  VoxelPalette.Surface.GLASS],
	[&"censer_gold",  ["#ffe478", "#ffba30", "#fff6c2"],            0.0, true,  VoxelPalette.Surface.GLASS],
]

var _pal: VoxelPalette
var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial
var _build_summary: Dictionary = {}


func _init() -> void:
	var zzt := Time.get_ticks_usec()
	name = "RetinueWarCouncilDiorama"


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	clear_council()


func _ensure_materials() -> void:
	var zzt := Time.get_ticks_usec()
	if _vox_mat == null:
		_vox_mat = ShaderMaterial.new()
		_vox_mat.shader = load("res://shaders/voxel.gdshader")
		_vox_mat.set_shader_parameter(&"conditions", 0.0)
		_vox_mat.set_shader_parameter(&"sky_floor", 0.42)
		_vox_mat.set_shader_parameter(&"sway_scale", 0.45)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _ensure_materials:109")
	if _vox_glow == null:
		_vox_glow = ShaderMaterial.new()
		_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
		_vox_glow.set_shader_parameter(&"energy", 2.4)


func _build_palette() -> VoxelPalette:
	var zzt := Time.get_ticks_usec()
	var p := VoxelPalette.new(&"empty")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_palette:117")
	p._kit = &"retinue_war_council"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_palette:118")
	for row: Array in _COUNCIL_PALETTE:
		p.register_group(row[0] as StringName, row[1] as Array, float(row[2]), bool(row[3]), int(row[4]))
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_palette:120")
	return p


## Cleanly frees every child node under `self` leaving ZERO leaked orphan nodes.
func clear_council() -> void:
	var zzt := Time.get_ticks_usec()
	var kids := get_children()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd clear_council:126")
	for c: Node in kids:
		remove_child(c)
		c.free()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd clear_council:129")
	_build_summary.clear()


func get_build_summary() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _build_summary.duplicate(true)


## Deterministic dusk ridge terrain elevation Y (in voxels).
static func _terrain_y(x: int, z: int) -> int:
	var zzt := Time.get_ticks_usec()
	var cx := 104.0
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _terrain_y:139")
	var cz := 94.0
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _terrain_y:140")
	var dx := float(x) - cx
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _terrain_y:141")
	var dz := float(z) - cz
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _terrain_y:142")
	var dist := sqrt(dx * dx + dz * dz)

	# Flat weathered hilltop stone overlook plateau in center (radius <= 50)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _terrain_y:145")
	if dist <= 46.0:
		return GROUND_Y + 2

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _terrain_y:148")
	var y_f := float(GROUND_Y + 2)
	# Dramatic valley overlook drop-off behind the parapet (z < 46)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _terrain_y:150")
	if z < 50:
		var drop := clampf((50.0 - float(z)) / 42.0, 0.0, 1.0)
		y_f -= drop * drop * 13.0
	# Gentle rocky flanking hills on far left and right framing the ridge
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _terrain_y:154")
	if x < 54:
		var lx := clampf((54.0 - float(x)) / 50.0, 0.0, 1.0)
		y_f += lx * lx * 6.5
	elif x > 154:
		var rx := clampf((float(x) - 154.0) / 50.0, 0.0, 1.0)
		y_f += rx * rx * 6.0
	# Gentle foreground slope down toward camera
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _terrain_y:161")
	if z > 134:
		var fz := clampf((float(z) - 134.0) / 34.0, 0.0, 1.0)
		y_f -= fz * 3.5

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _terrain_y:165")
	var ripple := sin(float(x) * 0.08 + float(z) * 0.06) * 1.1 + cos(float(x) * 0.05 - float(z) * 0.09) * 0.8
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _terrain_y:166")
	return clampi(int(round(y_f + ripple)), 6, 48)


## Builds the complete 3D dusk hilltop war-council & 5-companion SHIELD_WALL diorama.
func build_council(opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	clear_council()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:172")
	_ensure_materials()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:173")
	_pal = _build_palette()

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:175")
	var council_seed := int(opts.get("seed", 20261213))
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:176")
	var formation_id := String(opts.get("formation_id", "shield_wall"))

	# 1. Build main voxel hilltop stone overlook, grassy ridge, pines, watch-fire, war-banner & map-table
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:179")
	var vol := VoxelVolume.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:180")
	vol.create(VOL_SIZE)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:181")
	_pal.apply_to(vol)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:183")
	_build_hilltop_overlook_and_ridge(vol, council_seed)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:184")
	var tree_count := _build_flanking_ridge_pines(vol, council_seed)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:185")
	var fire_vox := _build_watch_fire_brazier(vol, Vector3i(66, GROUND_Y + 3, 72))
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:186")
	var banner_top_vox := _build_heraldic_war_banner(vol, Vector3i(104, GROUND_Y + 3, 60))
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:187")
	var lantern_vox := _build_campaign_map_table(vol, Vector3i(104, GROUND_Y + 3, 84))

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:189")
	vol.bake_sky()

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:191")
	var terrain_root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:192")
	terrain_root.name = "HilltopCouncilTerrainAndProps"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:193")
	add_child(terrain_root)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:195")
	var chunk_meshes := 0
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:196")
	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if m.surface_get_name(si) == "glow" else _vox_mat)
			terrain_root.add_child(mi)
			chunk_meshes += 1

	# 2. Warm Campaign Lantern & Watch-Fire OmniLight3Ds + Dusk Banner Rim Accent
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:207")
	var lights_root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:208")
	lights_root.name = "CouncilLights"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:209")
	add_child(lights_root)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:211")
	var lantern_world := Vector3(lantern_vox) * S
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:212")
	var lantern_light := OmniLight3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:213")
	lantern_light.name = "CampaignLanternLight"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:214")
	lantern_light.position = lantern_world + Vector3(0.0, 0.14, 0.08)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:215")
	lantern_light.light_color = Color("#ffb648")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:216")
	lantern_light.light_energy = 5.2
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:217")
	lantern_light.omni_range = 7.4
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:218")
	lantern_light.omni_attenuation = 1.28
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:219")
	lantern_light.shadow_enabled = true
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:220")
	lights_root.add_child(lantern_light)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:222")
	var fire_world := Vector3(fire_vox) * S
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:223")
	var fire_light := OmniLight3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:224")
	fire_light.name = "WatchFireLight"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:225")
	fire_light.position = fire_world + Vector3(0.0, 0.42, 0.12)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:226")
	fire_light.light_color = Color("#ff7c2c")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:227")
	fire_light.light_energy = 4.0
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:228")
	fire_light.omni_range = 6.8
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:229")
	fire_light.omni_attenuation = 1.32
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:230")
	fire_light.shadow_enabled = false
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:231")
	lights_root.add_child(fire_light)

	# Warm subtle rim glow on the crimson-and-gold war-banner so heraldry reads crisply without bloom washout
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:234")
	var banner_light := OmniLight3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:235")
	banner_light.name = "BannerHeraldryGlow"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:236")
	banner_light.position = Vector3(106.0 * S, float(GROUND_Y + 46) * S, 76.0 * S)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:237")
	banner_light.light_color = Color("#ffcf84")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:238")
	banner_light.light_energy = 0.85
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:239")
	banner_light.omni_range = 6.2
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:240")
	banner_light.shadow_enabled = false
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:241")
	lights_root.add_child(banner_light)

	# 3. 5 Distinct Articulated Barony-Scale (`1/16 m`) Voxel Companions in wide heroic `SHIELD_WALL` Arc
	#    framing the central lantern-lit campaign map-table so the table, pawns, compass & banner all stay crystal-clear!
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:245")
	var companions_root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:246")
	companions_root.name = "RetinueCompanions"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:247")
	add_child(companions_root)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:249")
	var companion_specs := [
		{
			"id": "shieldbearer_veteran",
			"name": "Aldric_Shieldbearer",
			"x": 104,
			"z": 122,
			"yaw_deg": 10.0,
			"emblem": "shield_hexagon",
			"col": Color("#6cbcf5"),
		},
		{
			"id": "hedge_chirurgeon",
			"name": "Bramwell_Chirurgeon",
			"x": 76,
			"z": 102,
			"yaw_deg": 24.0,
			"emblem": "cross_chalice",
			"col": Color("#5ee6a2"),
		},
		{
			"id": "wandering_friar",
			"name": "Oswin_Friar",
			"x": 132,
			"z": 102,
			"yaw_deg": -22.0,
			"emblem": "lantern_circle",
			"col": Color("#ffd15c"),
		},
		{
			"id": "poacher_scout",
			"name": "Corvin_Poacher",
			"x": 54,
			"z": 116,
			"yaw_deg": 30.0,
			"emblem": "arrow_chevron",
			"col": Color("#92e45c"),
		},
		{
			"id": "guild_artificer",
			"name": "Maren_Artificer",
			"x": 154,
			"z": 116,
			"yaw_deg": -30.0,
			"emblem": "gear_octagon",
			"col": Color("#ff9a4a"),
		},
	]

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:297")
	var rig_floating_total := 0
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:298")
	var companion_positions: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:299")
	for cs: Dictionary in companion_specs:
		var cid := String(cs["id"])
		var rig := _build_companion_rig(cid)
		rig_floating_total += int(rig["floating_voxels"])
		var cx := int(cs["x"])
		var cz := int(cs["z"])
		var cy := _terrain_y(cx, cz) + 1
		var world_pos := Vector3(float(cx) * S, float(cy) * S, float(cz) * S)
		companion_positions.append(world_pos)
		var cnode := _spawn_companion_rig(rig, companions_root, world_pos, deg_to_rad(float(cs["yaw_deg"])))
		cnode.name = String(cs["name"])

		# Subtle warm golden censer halo for Brother Oswin
		if cid == "wandering_friar":
			var censer_l := OmniLight3D.new()
			censer_l.name = "FriarCenserLight"
			censer_l.position = world_pos + Vector3(0.45, 1.45, 0.35)
			censer_l.light_color = Color("#ffd464")
			censer_l.light_energy = 1.85
			censer_l.omni_range = 3.6
			censer_l.shadow_enabled = false
			lights_root.add_child(censer_l)

	# 4. Glowing `SHIELD_WALL` Tactical Floor Arc, Formation Chevrons & G-33 Floating Role Emblems
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:323")
	var tactics_root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:324")
	tactics_root.name = "TacticalFormationAndG33Emblems"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:325")
	add_child(tactics_root)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:327")
	var floor_y := float(GROUND_Y + 3) * S + 0.03
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:328")
	_build_shield_wall_tactical_arc(tactics_root, floor_y, companion_positions)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:330")
	var emblem_count := 0
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:331")
	for i in companion_specs.size():
		var cs: Dictionary = companion_specs[i]
		var wpos: Vector3 = companion_positions[i]
		_spawn_role_emblem_3d(
			tactics_root,
			"RoleEmblem_%s" % String(cs["id"]),
			String(cs["emblem"]),
			wpos + Vector3(0.0, 2.26, 0.0),
			cs["col"] as Color,
			0.68
		)
		_spawn_ground_ring(tactics_root, wpos + Vector3(0.0, 0.025, 0.0), cs["col"] as Color)
		emblem_count += 1

	# 6th G-33 emblem (`scroll_diamond`) hovering softly over the scholar's codex on the map-table
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:346")
	_spawn_role_emblem_3d(
		tactics_root,
		"RoleEmblem_disgraced_scholar_codex",
		"scroll_diamond",
		Vector3(96.0 * S, float(GROUND_Y + 25) * S, 84.0 * S),
		Color("#b49eff"),
		0.60
	)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:354")
	emblem_count += 1

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:356")
	_build_summary = {
		"ok": true,
		"palette_entries": _pal_entry_count(),
		"chunk_meshes": chunk_meshes,
		"tree_count": tree_count,
		"companion_count": companion_specs.size(),
		"emblem_count": emblem_count,
		"formation_id": formation_id,
		"rig_floating_voxels": rig_floating_total,
		"lantern_world_pos": lantern_world,
		"watch_fire_world_pos": fire_world,
		"banner_top_world_pos": Vector3(banner_top_vox) * S,
		"council_center_world": Vector3(104.0 * S, float(GROUND_Y + 18) * S, 96.0 * S),
	}
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd build_council:370")
	return _build_summary.duplicate(true)


# ===================================================================== Voxel Terrain, Banner & Campaign Table

func _pal_entry_count() -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(0, _pal._entries.size() - 1)


func _pal_voxel_id(gname: StringName, shade: int) -> int:
	var zzt := Time.get_ticks_usec()
	var g: Array = _pal.groups.get(gname, _pal.groups.get(&"flagstone", [1]))
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _pal_voxel_id:381")
	if g.is_empty():
		return 1
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _pal_voxel_id:383")
	return int(g[clampi(shade, 0, g.size() - 1)])


func _set_v(vol: VoxelVolume, x: int, y: int, z: int, gname: StringName, shade: int = -1) -> void:
	var zzt := Time.get_ticks_usec()
	if x < 0 or y < 0 or z < 0 or x >= VOL_SIZE.x or y >= VOL_SIZE.y or z >= VOL_SIZE.z:
		return
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _set_v:389")
	var vid: int = _pal.pick(gname, x, y, z) if shade < 0 else _pal_voxel_id(gname, shade)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _set_v:390")
	vol.set_voxel(x, y, z, vid)


func _fill_box(vol: VoxelVolume, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, gname: StringName, shade: int = -1) -> void:
	var zzt := Time.get_ticks_usec()
	for y in range(y0, y1 + 1):
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				_set_v(vol, x, y, z, gname, shade)


func _build_hilltop_overlook_and_ridge(vol: VoxelVolume, p_seed: int) -> void:
	var zzt := Time.get_ticks_usec()
	var cx := 104.0
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_hilltop_overlook_and_ridge:402")
	var cz := 94.0
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_hilltop_overlook_and_ridge:403")
	for z in VOL_SIZE.z:
		for x in VOL_SIZE.x:
			var ty := _terrain_y(x, z)
			var dist := sqrt(pow(float(x) - cx, 2.0) + pow(float(z) - cz, 2.0))
			var h := VoxelVolume.hash3(x + p_seed % 733, 11, z * 5)

			for y in range(0, maxi(1, ty - 2)):
				_set_v(vol, x, y, z, &"dstone" if y < ty - 5 else &"dirt")

			for y in range(maxi(1, ty - 2), ty + 1):
				if dist <= 45.0:
					# Ancient weathered stone overlook flagstones with occasional mossy joints
					var seam := ((x % 8 == 0) or (z % 8 == 0)) and y == ty
					if seam and h > 0.55:
						_set_v(vol, x, y, z, &"moss")
					elif seam:
						_set_v(vol, x, y, z, &"dstone")
					else:
						_set_v(vol, x, y, z, &"flagstone")
				elif dist <= 49.0:
					_set_v(vol, x, y, z, &"ashlar" if y == ty else &"dstone")
				else:
					if y == ty and h > 0.72:
						_set_v(vol, x, y, z, &"moss")
					else:
						_set_v(vol, x, y, z, &"grass")

			# Heather tufts & highland ferns across grassy outer ridge
			if dist > 50.0 and z > 44 and z < 156 and x > 10 and x < 198 and ty + 2 < VOL_SIZE.y:
				if h > 0.962:
					_set_v(vol, x, ty + 1, z, &"heather")
					_set_v(vol, x, ty + 2, z, &"heather")
				elif h < 0.025:
					_set_v(vol, x, ty + 1, z, &"fern")
					_set_v(vol, x + 1, ty + 1, z, &"fern")

	# Low weathered medieval stone overlook parapet blocks along the rear rim (z ~ 46..54)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_hilltop_overlook_and_ridge:440")
	var parapet_segs := [
		[62, 74, 48, 52, 7],
		[79, 92, 46, 50, 8],
		[116, 129, 46, 50, 8],
		[134, 146, 48, 52, 7],
	]
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_hilltop_overlook_and_ridge:446")
	for seg: Array in parapet_segs:
		var x0: int = int(seg[0])
		var x1: int = int(seg[1])
		var z0: int = int(seg[2])
		var z1: int = int(seg[3])
		var ph: int = int(seg[4])
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var base_y := _terrain_y(x, z)
				for dy in ph:
					var g := &"moss" if (dy == ph - 1 and VoxelVolume.hash3(x, dy, z) > 0.76) else &"ashlar"
					_set_v(vol, x, base_y + 1 + dy, z, g)

	# Mossy granite ridge boulders framing the left & right flanks
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_hilltop_overlook_and_ridge:460")
	var boulders := [
		[Vector3i(40, _terrain_y(40, 108) + 1, 108), Vector3(6.0, 4.2, 5.2)],
		[Vector3i(44, _terrain_y(44, 78) + 1, 78), Vector3(5.2, 3.8, 4.6)],
		[Vector3i(168, _terrain_y(168, 106) + 1, 106), Vector3(6.2, 4.4, 5.0)],
		[Vector3i(162, _terrain_y(162, 74) + 1, 74), Vector3(5.0, 3.6, 4.8)],
	]
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_hilltop_overlook_and_ridge:466")
	for br: Array in boulders:
		var c: Vector3i = br[0]
		var r: Vector3 = br[1]
		for dy in range(-2, int(ceil(r.y)) + 1):
			for dz in range(-int(ceil(r.z)), int(ceil(r.z)) + 1):
				for dx in range(-int(ceil(r.x)), int(ceil(r.x)) + 1):
					var nd := Vector3(float(dx) / r.x, float(dy) / r.y, float(dz) / r.z).length()
					if nd <= 1.0:
						var g := &"moss" if (dy > int(r.y * 0.45) and VoxelVolume.hash3(c.x + dx, dy, c.z + dz) > 0.45) else &"dstone"
						_set_v(vol, c.x + dx, c.y + dy, c.z + dz, g)


func _build_flanking_ridge_pines(vol: VoxelVolume, p_seed: int) -> int:
	# Wind-swept highland pines framing left and right flanks while leaving the center dusk sky wide open!
	var zzt := Time.get_ticks_usec()
	var trees := [
		{"x": 22,  "z": 78,  "h": 44, "r": 11},
		{"x": 34,  "z": 58,  "h": 38, "r": 9},
		{"x": 20,  "z": 122, "h": 40, "r": 10},
		{"x": 184, "z": 76,  "h": 44, "r": 11},
		{"x": 172, "z": 56,  "h": 36, "r": 9},
		{"x": 186, "z": 124, "h": 40, "r": 10},
	]
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_flanking_ridge_pines:488")
	for t: Dictionary in trees:
		var tx := int(t["x"])
		var tz := int(t["z"])
		var th := int(t["h"])
		var tr := int(t["r"])
		var by := _terrain_y(tx, tz)
		# Trunk
		for dy in range(0, th - 6):
			var rad := 2 if dy < 10 else 1
			for dz in range(-rad, rad + 1):
				for dx in range(-rad, rad + 1):
					if dx * dx + dz * dz <= rad * rad + 1:
						_set_v(vol, tx + dx, by + dy, tz + dz, &"pinebark")
		# Layered conical highland pine boughs (slightly wind-swept toward +X)
		for tier in range(5):
			var ty0 := by + 12 + tier * 6
			var tier_r := maxi(2, tr - tier * 2)
			for dy in range(0, 7):
				var rr := maxf(1.2, float(tier_r) * (1.0 - float(dy) / 7.5))
				var wind_shift := int(round(float(tier) * 0.45))
				for dz in range(-int(ceil(rr)) - 1, int(ceil(rr)) + 2):
					for dx in range(-int(ceil(rr)) - 1, int(ceil(rr)) + 2):
						var d := sqrt(float(dx * dx + dz * dz))
						if d <= rr + (VoxelVolume.hash3(tx + dx + p_seed % 31, ty0 + dy, tz + dz) - 0.5) * 1.4:
							_set_v(vol, tx + dx + wind_shift, ty0 + dy, tz + dz, &"pineleaf")
		# Crown spire
		for dy in range(th - 7, th + 2):
			_set_v(vol, tx + 2, by + dy, tz, &"pineleaf")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_flanking_ridge_pines:516")
	return trees.size()


func _build_watch_fire_brazier(vol: VoxelVolume, base: Vector3i) -> Vector3i:
	# Circular stone watch-fire hearth ring + stacked charred oak logs + blazing amber embers
	var zzt := Time.get_ticks_usec()
	for dz in range(-6, 7):
		for dx in range(-6, 7):
			var d := sqrt(float(dx * dx + dz * dz))
			if d >= 4.2 and d <= 6.2:
				_set_v(vol, base.x + dx, base.y, base.z + dz, &"dstone")
				_set_v(vol, base.x + dx, base.y + 1, base.z + dz, &"ashlar" if (dx + dz) % 2 == 0 else &"dstone")
				if (dx + dz) % 3 == 0:
					_set_v(vol, base.x + dx, base.y + 2, base.z + dz, &"dstone")
			elif d < 4.2:
				_set_v(vol, base.x + dx, base.y, base.z + dz, &"doak")
				if d < 2.8:
					_set_v(vol, base.x + dx, base.y + 1, base.z + dz, &"ember_glow")
	# Crossed oak firewood logs & flame tongue
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_watch_fire_brazier:534")
	for k in range(-3, 4):
		_set_v(vol, base.x + k, base.y + 2, base.z + k / 2, &"doak")
		_set_v(vol, base.x - k / 2, base.y + 2, base.z + k, &"doak")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_watch_fire_brazier:537")
	_fill_box(vol, base.x - 1, base.y + 2, base.z - 1, base.x + 1, base.y + 4, base.z + 1, &"ember_glow")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_watch_fire_brazier:538")
	_set_v(vol, base.x, base.y + 5, base.z, &"lantern_core", 0)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_watch_fire_brazier:539")
	_set_v(vol, base.x, base.y + 6, base.z, &"lantern_core", 1)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_watch_fire_brazier:540")
	return Vector3i(base.x, base.y + 4, base.z)


func _build_heraldic_war_banner(vol: VoxelVolume, base: Vector3i) -> Vector3i:
	# Stone plinth socket & iron collar grounding the standard pole
	var zzt := Time.get_ticks_usec()
	_fill_box(vol, base.x - 4, base.y, base.z - 4, base.x + 4, base.y + 3, base.z + 4, &"ashlar")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:546")
	_fill_box(vol, base.x - 3, base.y + 4, base.z - 3, base.x + 3, base.y + 5, base.z + 3, &"dstone")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:547")
	_fill_box(vol, base.x - 2, base.y + 6, base.z - 2, base.x + 2, base.y + 8, base.z + 2, &"iron")

	# Tall oak war-banner standard pole (`72` voxels tall = 4.5m!)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:550")
	var pole_top := base.y + 70
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:551")
	for y in range(base.y + 6, pole_top + 1):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if absi(dx) + absi(dz) <= 1:
					var is_band := (y % 14 == 0)
					_set_v(vol, base.x + dx, y, base.z + dz, &"brass" if is_band else &"oak")

	# Gilded steel spearhead finial at apex
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:559")
	_fill_box(vol, base.x - 1, pole_top + 1, base.z - 1, base.x + 1, pole_top + 2, base.z + 1, &"gold")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:560")
	for dy in range(3, 8):
		_set_v(vol, base.x, pole_top + dy, base.z, &"steel", 1)
		if dy <= 5:
			_set_v(vol, base.x - 1, pole_top + dy, base.z, &"steel", 0)
			_set_v(vol, base.x + 1, pole_top + dy, base.z, &"steel", 0)

	# Horizontal oak & brass crossbar near top (`y = pole_top - 4`) + vertical hanging war-standard + wind-swept swallowtail pennant!
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:567")
	var cross_y := pole_top - 4
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:568")
	_fill_box(vol, base.x - 16, cross_y, base.z - 1, base.x + 16, cross_y + 1, base.z + 1, &"oak")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:569")
	_fill_box(vol, base.x - 17, cross_y, base.z - 1, base.x - 16, cross_y + 1, base.z + 1, &"brass")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:570")
	_fill_box(vol, base.x + 16, cross_y, base.z - 1, base.x + 17, cross_y + 1, base.z + 1, &"brass")

	# Bold crimson-and-gold quartered heraldic banner hanging proudly below the crossbar (`28` wide x `34` tall)
	# Strictly matte non-swaying Surface.CLOTH (`her_crimson` + `her_gold`), gently billowing in Z along a deterministic wave!
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:574")
	var ban_top := cross_y - 1
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:575")
	var ban_bot := ban_top - 32
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:576")
	for y in range(ban_bot, ban_top + 1):
		var v_frac := float(ban_top - y) / 32.0
		var billow_z := int(round(sin(v_frac * PI * 1.15) * 3.5))
		# Swallowtail twin-point notch at bottom 6 voxels
		var notch_half := int(round(maxf(0.0, (v_frac - 0.78) / 0.22) * 7.0))
		for dx in range(-13, 14):
			if absi(dx) < notch_half:
				continue
			var bz := base.z + 1 + billow_z + int(round(cos(float(dx) * 0.20) * 0.8))
			var is_border := (absi(dx) >= 12 or y >= ban_top - 1 or y <= ban_bot + 1)
			var is_cross := (absi(dx) <= 1 or absi(y - (ban_top - 14)) <= 1)
			var is_gold_diag := (absi(absi(dx) - absi(y - (ban_top - 14))) <= 1 and absi(dx) <= 7)
			var grp := &"her_gold" if (is_border or is_cross or is_gold_diag) else &"her_crimson"
			_set_v(vol, base.x + dx, y, bz, grp)
			_set_v(vol, base.x + dx, y, bz + 1, grp)

	# Upper wind-streaming crimson & gold pennant ribbon flying off the pole right side (`+X`)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:593")
	for dx in range(2, 24):
		var u := float(dx - 2) / 22.0
		var half_h := maxi(1, int(round(4.0 * (1.0 - u * 0.78))))
		var wy := int(round(sin(u * PI * 1.6) * 2.0))
		var wz := int(round(cos(u * PI * 1.2) * 2.0))
		for dy in range(-half_h, half_h + 1):
			var grp := &"her_gold" if (dy == half_h or dy == -half_h or dx % 6 == 0) else &"her_crimson"
			_set_v(vol, base.x + dx, pole_top - 1 + wy + dy, base.z + wz, grp)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_heraldic_war_banner:602")
	return Vector3i(base.x, pole_top + 7, base.z)


func _build_campaign_map_table(vol: VoxelVolume, base: Vector3i) -> Vector3i:
	# Heavy braced timber trestle table (`26` wide x `18` deep x `15` voxels tall)
	var zzt := Time.get_ticks_usec()
	var x0 := base.x - 13
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:608")
	var x1 := base.x + 13
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:609")
	var z0 := base.z - 9
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:610")
	var z1 := base.z + 9
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:611")
	var top_y := base.y + 13

	# Four heavy oak legs with iron corner shoes
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:614")
	for lx: int in [x0 + 2, x1 - 3]:
		for lz: int in [z0 + 2, z1 - 3]:
			_fill_box(vol, lx, base.y, lz, lx + 1, base.y + 2, lz + 1, &"iron")
			_fill_box(vol, lx, base.y + 3, lz, lx + 1, top_y - 1, lz + 1, &"doak")

	# Lower stretcher beams & apron frame
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:620")
	_fill_box(vol, x0 + 3, base.y + 4, base.z - 1, x1 - 3, base.y + 5, base.z + 1, &"doak")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:621")
	_fill_box(vol, x0 + 2, top_y - 2, z0 + 2, x1 - 2, top_y - 1, z1 - 2, &"oak")

	# Plank tabletop (`y = top_y..top_y+1`) with brass corner studs
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:624")
	_fill_box(vol, x0, top_y, z0, x1, top_y + 1, z1, &"plank")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:625")
	for cx_s: int in [x0, x1]:
		for cz_s: int in [z0, z1]:
			_set_v(vol, cx_s, top_y + 1, cz_s, &"brass", 1)

	# Unrolled parchment barony campaign war-map across tabletop (`y = top_y + 2`)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:630")
	var my := top_y + 2
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:631")
	for z in range(z0 + 2, z1 - 1):
		for x in range(x0 + 3, x1 - 4):
			var river_x := base.x - 2 + int(round(sin(float(z - z0) * 0.45) * 3.0))
			if absi(x - river_x) <= 0:
				_set_v(vol, x, my, z, &"ink_river")
			elif (x == x0 + 3 or x == x1 - 5 or z == z0 + 2 or z == z1 - 2):
				_set_v(vol, x, my, z, &"parchment", 3)
			elif ((x + z) % 7 == 0 and x > x0 + 5 and x < x1 - 7):
				_set_v(vol, x, my, z, &"ink_dark")
			else:
				_set_v(vol, x, my, z, &"parchment", 0 if (x + z) % 2 == 0 else 1)

	# Rolled scroll ends on left edge of map
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:644")
	_fill_box(vol, x0 + 2, my, z0 + 2, x0 + 3, my + 1, z1 - 2, &"parchment", 2)

	# Miniature tactical wooden/crimson/gold army pawns on the campaign map
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:647")
	var pawns := [
		[base.x - 5, base.z - 2, &"her_crimson"],
		[base.x - 1, base.z + 2, &"her_crimson"],
		[base.x + 3, base.z - 3, &"navy_tabard"],
		[base.x + 1, base.z + 1, &"gold"],
		[base.x - 4, base.z + 3, &"gold"],
	]
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:654")
	for pw: Array in pawns:
		var px: int = int(pw[0])
		var pz: int = int(pw[1])
		_set_v(vol, px, my + 1, pz, pw[2] as StringName)
		_set_v(vol, px, my + 2, pz, pw[2] as StringName)

	# Scholar's open violet-bound codex on left side of table (representing Iselda Vane's lore craft)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:661")
	_fill_box(vol, x0 + 1, my, z1 - 5, x0 + 5, my + 1, z1 - 1, &"codex_violet")
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:662")
	_fill_box(vol, x0 + 2, my + 2, z1 - 4, x0 + 4, my + 2, z1 - 2, &"parchment", 0)

	# Gleaming Brass Compass Rose near front-right of map
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:665")
	var comp_x := base.x + 6
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:666")
	var comp_z := base.z + 4
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:667")
	_fill_box(vol, comp_x - 1, my, comp_z - 1, comp_x + 1, my, comp_z + 1, &"brass", 1)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:668")
	_set_v(vol, comp_x, my + 1, comp_z, &"gold", 1)

	# Glowing Brass Campaign Lantern on right rear of map-table (`x = base.x + 8, z = base.z - 3`)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:671")
	var lx := base.x + 8
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:672")
	var lz := base.z - 3
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:673")
	_fill_box(vol, lx - 2, my, lz - 2, lx + 2, my, lz + 2, &"brass", 2)
	# Corner brass struts & luminous golden lantern flame core
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:675")
	for sy in range(my + 1, my + 6):
		_set_v(vol, lx - 1, sy, lz - 1, &"brass", 0)
		_set_v(vol, lx + 1, sy, lz - 1, &"brass", 0)
		_set_v(vol, lx - 1, sy, lz + 1, &"brass", 0)
		_set_v(vol, lx + 1, sy, lz + 1, &"brass", 0)
		_set_v(vol, lx, sy, lz, &"lantern_core", 0 if sy == my + 3 else 1)
		_set_v(vol, lx, sy, lz + 1, &"lantern_core", 1)
		_set_v(vol, lx, sy, lz - 1, &"lantern_core", 1)
		_set_v(vol, lx - 1, sy, lz, &"lantern_core", 1)
		_set_v(vol, lx + 1, sy, lz, &"lantern_core", 1)
	# Stepped brass lantern hood & ring handle
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:686")
	_fill_box(vol, lx - 2, my + 6, lz - 2, lx + 2, my + 6, lz + 2, &"brass", 1)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:687")
	_fill_box(vol, lx - 1, my + 7, lz - 1, lx + 1, my + 7, lz + 1, &"brass", 0)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:688")
	_set_v(vol, lx, my + 8, lz, &"gold", 1)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_campaign_map_table:690")
	return Vector3i(lx, my + 4, lz)


# ===================================================================== 5 Articulated Barony-Scale (`1/16 m`) Companions

func _make_part_vol(sz: Vector3i) -> VoxelVolume:
	var zzt := Time.get_ticks_usec()
	var v := VoxelVolume.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _make_part_vol:697")
	v.create(sz)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _make_part_vol:698")
	_pal.apply_to(v)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _make_part_vol:699")
	return v


func _p_box(vol: VoxelVolume, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, gname: StringName, shade: int = -1) -> void:
	var zzt := Time.get_ticks_usec()
	var sz := vol.get_size()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _p_box:704")
	for y in range(maxi(0, y0), mini(sz.y - 1, y1) + 1):
		for z in range(maxi(0, z0), mini(sz.z - 1, z1) + 1):
			for x in range(maxi(0, x0), mini(sz.x - 1, x1) + 1):
				var vid := _pal.pick(gname, x, y, z) if shade < 0 else _pal_voxel_id(gname, shade)
				vol.set_voxel(x, y, z, vid)


func _p_set(vol: VoxelVolume, x: int, y: int, z: int, gname: StringName, shade: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	var sz := vol.get_size()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _p_set:713")
	if x >= 0 and y >= 0 and z >= 0 and x < sz.x and y < sz.y and z < sz.z:
		vol.set_voxel(x, y, z, _pal_voxel_id(gname, shade))


## Fast 6-connected floating-voxel audit ensuring every voxel rig part is a single cohesive solid (0 floating).
static func audit_part_floating_voxels(vol: VoxelVolume) -> int:
	var zzt := Time.get_ticks_usec()
	var sz := vol.get_size()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:720")
	var data := vol.get_data()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:721")
	var total := sz.x * sz.y * sz.z
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:722")
	var solid_count := 0
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:723")
	var seed_idx := -1
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:724")
	for i in total:
		if data[i] != 0:
			solid_count += 1
			if seed_idx < 0:
				seed_idx = i
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:729")
	if solid_count <= 1:
		return 0
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:731")
	var visited := PackedByteArray()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:732")
	visited.resize(total)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:733")
	visited.fill(0)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:734")
	var queue: Array[int] = [seed_idx]
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:735")
	visited[seed_idx] = 1
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:736")
	var head := 0
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:737")
	var sx := sz.x
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:738")
	var sxz := sz.x * sz.z
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:739")
	while head < queue.size():
		var idx := queue[head]
		head += 1
		var rem := idx
		var y := int(rem / sxz)
		rem -= y * sxz
		var z := int(rem / sx)
		var x := rem - z * sx
		if x > 0:
			var n := idx - 1
			if data[n] != 0 and visited[n] == 0:
				visited[n] = 1
				queue.append(n)
		if x + 1 < sz.x:
			var n := idx + 1
			if data[n] != 0 and visited[n] == 0:
				visited[n] = 1
				queue.append(n)
		if z > 0:
			var n := idx - sx
			if data[n] != 0 and visited[n] == 0:
				visited[n] = 1
				queue.append(n)
		if z + 1 < sz.z:
			var n := idx + sx
			if data[n] != 0 and visited[n] == 0:
				visited[n] = 1
				queue.append(n)
		if y > 0:
			var n := idx - sxz
			if data[n] != 0 and visited[n] == 0:
				visited[n] = 1
				queue.append(n)
		if y + 1 < sz.y:
			var n := idx + sxz
			if data[n] != 0 and visited[n] == 0:
				visited[n] = 1
				queue.append(n)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd audit_part_floating_voxels:777")
	return solid_count - queue.size()


## Sculpts one of the 5 unmistakable medieval voxel companions (`1/16 m`, ~28 voxels tall, articulated parts).
func _build_companion_rig(archetype_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var parts: Array[Dictionary] = []

	# Shared Barony-scale humanoid proportions:
	# Grid origin: figure centered at x=8, facing +Z, boots at y=0, hips y=9, shoulders y=19, head y=20..27.
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:786")
	var tunic_g := &"navy_tabard"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:787")
	var trousers_g := &"trousers"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:788")
	var cloak_g := &""
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:789")
	var hair_g := &"hair_brown"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:790")
	var skin_g := &"skin"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:791")
	var is_robed := false

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:793")
	match archetype_id:
		"shieldbearer_veteran":
			tunic_g = &"navy_tabard"
			trousers_g = &"iron"
			hair_g = &"hair_silver"
		"hedge_chirurgeon":
			tunic_g = &"sage_cloak"
			trousers_g = &"trousers"
			cloak_g = &"sage_cloak"
			hair_g = &"hair_brown"
		"wandering_friar":
			tunic_g = &"friar_robe"
			trousers_g = &"friar_robe"
			cloak_g = &"friar_robe"
			hair_g = &"hair_silver"
			is_robed = true
		"poacher_scout":
			tunic_g = &"forest_cloak"
			trousers_g = &"trousers"
			cloak_g = &"forest_cloak"
			hair_g = &"hair_auburn"
			skin_g = &"skin_warm"
		"guild_artificer":
			tunic_g = &"slate_tunic"
			trousers_g = &"trousers"
			hair_g = &"hair_auburn"

	# 1. Legs & Boots + Torso Core (`body` part, anchored at ground y=0 so figure is 100% solid & grounded)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:821")
	var bvol := _make_part_vol(Vector3i(17, 21, 14))
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:822")
	if is_robed:
		# Full-length Franciscan wool robe skirt over sandals
		_p_box(bvol, 4, 0, 5, 6, 1, 9, &"boot")
		_p_box(bvol, 10, 0, 5, 12, 1, 9, &"boot")
		_p_box(bvol, 3, 1, 4, 13, 10, 9, &"friar_robe")
		_p_box(bvol, 3, 10, 4, 13, 19, 9, &"friar_robe")
		# Rope cincture belt & hanging tassel
		_p_box(bvol, 3, 10, 3, 13, 11, 10, &"rope")
		_p_box(bvol, 11, 5, 10, 12, 10, 10, &"rope")
		# Lowered Franciscan hood cowl on shoulders
		_p_box(bvol, 3, 17, 3, 13, 19, 10, &"friar_robe", 2)
	else:
		# Sturdy articulated-look boots + two trousers legs + sculpted tunic torso
		_p_box(bvol, 4, 0, 5, 6, 2, 10, &"boot")
		_p_box(bvol, 10, 0, 5, 12, 2, 10, &"boot")
		_p_box(bvol, 4, 3, 5, 6, 9, 8, trousers_g)
		_p_box(bvol, 10, 3, 5, 12, 9, 8, trousers_g)
		# Hips & torso
		_p_box(bvol, 3, 9, 4, 13, 19, 9, tunic_g)
		# Leather sword-belt & brass buckle
		_p_box(bvol, 3, 10, 3, 13, 11, 10, &"leather")
		_p_box(bvol, 7, 10, 10, 9, 11, 10, &"brass", 1)

		if archetype_id == "shieldbearer_veteran":
			# Steel mail shoulders + bold gold cross heraldry across chest tabard
			_p_box(bvol, 3, 17, 4, 13, 19, 9, &"steel")
			_p_box(bvol, 7, 12, 9, 9, 17, 9, &"her_gold")
			_p_box(bvol, 5, 14, 9, 11, 15, 9, &"her_gold")
			# Knee steel poleyns
			_p_box(bvol, 4, 5, 9, 6, 6, 9, &"steel")
			_p_box(bvol, 10, 5, 9, 12, 6, 9, &"steel")
		elif archetype_id == "hedge_chirurgeon":
			# Flowing back cloak + diagonal leather herb satchel with glowing emerald & amber phials!
			_p_box(bvol, 3, 4, 2, 13, 19, 4, cloak_g, 2)
			for k in range(6):
				_p_box(bvol, 4 + k, 17 - k, 9, 5 + k, 18 - k, 10, &"leather", 0)
			# Herb satchel pouch on hip stocked with luminous green & amber phials
			_p_box(bvol, 11, 8, 8, 14, 12, 11, &"leather", 1)
			_p_set(bvol, 12, 12, 10, &"phial_green", 0)
			_p_set(bvol, 13, 12, 10, &"phial_amber", 0)
			_p_set(bvol, 12, 13, 10, &"phial_green", 1)
			_p_set(bvol, 13, 13, 10, &"phial_amber", 1)
		elif archetype_id == "poacher_scout":
			# Forest cloak draped over shoulders & back + leather arrow quiver with white-fletched arrows!
			_p_box(bvol, 3, 5, 2, 13, 19, 4, cloak_g, 1)
			_p_box(bvol, 4, 16, 4, 12, 19, 9, cloak_g, 0)
			# Diagonal quiver on back with protruding arrow fletchings
			_p_box(bvol, 9, 10, 0, 12, 18, 2, &"leather", 1)
			_p_box(bvol, 10, 18, 1, 11, 20, 2, &"linen", 0)
		elif archetype_id == "guild_artificer":
			# Heavy burnt-russet leather forge apron over slate tunic + brass tool belt & munitions flasks!
			_p_box(bvol, 4, 5, 9, 12, 17, 10, &"apron_russet")
			_p_box(bvol, 5, 17, 9, 6, 19, 9, &"leather", 0)
			_p_box(bvol, 10, 17, 9, 11, 19, 9, &"leather", 0)
			# Brass munitions canisters on belt
			_p_box(bvol, 3, 9, 9, 5, 12, 11, &"brass", 1)
			_p_box(bvol, 11, 9, 9, 13, 12, 11, &"copper", 1)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:880")
	parts.append({"name": &"body", "parent": &"", "pivot": Vector3(8.5, 0.0, 6.5), "lo": Vector3i(-8, 0, -6), "vol": bvol})

	# 2. Head, Face, Beard & Signature Medieval Headgear (`head` part, pivoted at neck y=19)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:883")
	var hvol := _make_part_vol(Vector3i(13, 12, 12))
	# Neck & face cube (x=3..9, y=1..7, z=3..8)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:885")
	_p_box(hvol, 5, 0, 4, 7, 1, 7, skin_g, 1)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:886")
	_p_box(hvol, 3, 1, 3, 9, 7, 8, skin_g)
	# Crisp dark medieval eyes
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:888")
	_p_set(hvol, 4, 5, 8, &"eye_dark", 0)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:889")
	_p_set(hvol, 8, 5, 8, &"eye_dark", 0)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:891")
	match archetype_id:
		"shieldbearer_veteran":
			# Grizzled silver-grey veteran beard + burnished steel kettle helm with wide brim + fierce eyes!
			_p_box(hvol, 3, 1, 7, 9, 3, 9, &"hair_silver")
			_p_box(hvol, 2, 6, 2, 10, 9, 9, &"steel", 0)
			_p_box(hvol, 1, 6, 1, 11, 6, 10, &"steel", 1) # kettle-helm wide brim!
			_p_box(hvol, 4, 9, 4, 8, 10, 7, &"steel", 1)
			_p_box(hvol, 5, 7, 9, 7, 8, 9, &"brass", 1) # brass helm crest bar
			_p_set(hvol, 4, 4, 8, &"eye_dark", 0)
			_p_set(hvol, 8, 4, 8, &"eye_dark", 0)
			_p_set(hvol, 6, 4, 9, skin_g, 1) # sculpted nose bridge
		"hedge_chirurgeon":
			# Deep sage physician's hood framing gentle bearded face with crisp unoccluded eyes
			_p_box(hvol, 2, 1, 2, 10, 9, 8, &"sage_cloak", 0)
			_p_box(hvol, 2, 2, 8, 3, 9, 9, &"sage_cloak", 1) # left hood edge
			_p_box(hvol, 9, 2, 8, 10, 9, 9, &"sage_cloak", 1) # right hood edge
			_p_box(hvol, 2, 7, 8, 10, 9, 9, &"sage_cloak", 0) # top hood cowl rim
			# Clear open face inside hood at z=8
			_p_box(hvol, 4, 2, 7, 8, 6, 8, skin_g, 0)
			_p_box(hvol, 4, 1, 7, 8, 2, 8, &"hair_brown", 0) # trimmed physician's beard
			_p_set(hvol, 5, 5, 8, &"eye_dark", 0)
			_p_set(hvol, 7, 5, 8, &"eye_dark", 0)
			_p_set(hvol, 6, 4, 8, skin_g, 2)
			# Hood peak curving back
			_p_box(hvol, 4, 7, 0, 8, 9, 2, &"sage_cloak", 2)
		"wandering_friar":
			# Warm tonsured friar ring of silver-brown hair (z=2..7 only, leaving front face & eyes clear!)
			_p_box(hvol, 3, 5, 2, 9, 6, 7, &"hair_silver", 1)
			_p_box(hvol, 3, 2, 2, 9, 6, 3, &"hair_silver", 2)
			_p_box(hvol, 4, 7, 4, 8, 7, 7, skin_g, 0) # classic monastic tonsure!
			_p_box(hvol, 4, 1, 8, 8, 2, 8, &"hair_silver", 0)
			_p_set(hvol, 4, 5, 8, &"eye_dark", 0)
			_p_set(hvol, 8, 5, 8, &"eye_dark", 0)
			_p_set(hvol, 6, 4, 9, skin_g, 1)
		"poacher_scout":
			# Forest-green hunter's pointed hood pulled forward over sharp watchful eyes
			_p_box(hvol, 2, 1, 2, 10, 9, 8, &"forest_cloak", 0)
			_p_box(hvol, 2, 2, 8, 3, 9, 9, &"forest_cloak", 1)
			_p_box(hvol, 9, 2, 8, 10, 9, 9, &"forest_cloak", 1)
			_p_box(hvol, 2, 7, 8, 10, 9, 9, &"forest_cloak", 0)
			_p_box(hvol, 4, 2, 7, 8, 6, 8, skin_g, 0)
			_p_set(hvol, 5, 5, 8, &"eye_dark", 0)
			_p_set(hvol, 7, 5, 8, &"eye_dark", 0)
			_p_box(hvol, 4, 1, 8, 8, 2, 8, &"hair_auburn", 1) # scruffy hunter's stubble
			_p_box(hvol, 4, 8, 0, 8, 10, 3, &"forest_cloak", 2)
		"guild_artificer":
			# Auburn hair + dark leather workshop cap + gleaming twin BRASS GOGGLES + crisp eyes below!
			_p_box(hvol, 3, 5, 2, 9, 8, 7, &"hair_auburn")
			_p_box(hvol, 2, 7, 2, 10, 9, 8, &"leather", 1)
			# Twin brass artificer goggle lenses across brow
			_p_box(hvol, 3, 6, 8, 5, 8, 10, &"brass", 1)
			_p_box(hvol, 7, 6, 8, 9, 8, 10, &"brass", 1)
			_p_set(hvol, 4, 7, 10, &"lantern_core", 0)
			_p_set(hvol, 8, 7, 10, &"lantern_core", 0)
			_p_box(hvol, 5, 7, 9, 7, 7, 9, &"iron", 0)
			_p_set(hvol, 4, 4, 8, &"eye_dark", 0)
			_p_set(hvol, 8, 4, 8, &"eye_dark", 0)
			_p_set(hvol, 6, 3, 8, skin_g, 2)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:950")
	parts.append({"name": &"head", "parent": &"body", "pivot": Vector3(6.5, 1.0, 5.5), "attach": Vector3(8.5, 19.0, 6.5), "lo": Vector3i(-6, 18, -5), "vol": hvol})

	# 3. Left Arm + Signature Left-Hand Equipment (Tower Shield / Herb Staff / Crozier / Yew Longbow / Tongs)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:953")
	var lvol: VoxelVolume
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:954")
	var l_lo: Vector3i
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:955")
	var l_piv: Vector3
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:956")
	var l_att := Vector3(14.5, 18.0, 6.5)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:958")
	match archetype_id:
		"shieldbearer_veteran":
			# Left arm gripping a MASSIVE riveted oak-and-iron TOWER SHIELD with gold cross crest!
			lvol = _make_part_vol(Vector3i(12, 22, 14))
			l_lo = Vector3i(4, 3, -2)
			l_piv = Vector3(2.0, 15.0, 4.0)
			# Arm & gauntlet holding shield strap
			_p_box(lvol, 0, 9, 3, 3, 16, 6, &"steel")
			_p_box(lvol, 1, 9, 6, 4, 12, 10, &"leather")
			# Tall arched Tower Shield (`x=3..11`, `y=0..20`, `z=9..11`)
			_p_box(lvol, 2, 1, 9, 10, 19, 11, &"oak")
			# Iron perimeter rim
			_p_box(lvol, 2, 0, 9, 10, 1, 11, &"iron")
			_p_box(lvol, 2, 19, 9, 10, 20, 11, &"iron")
			_p_box(lvol, 2, 0, 9, 3, 20, 11, &"iron")
			_p_box(lvol, 9, 0, 9, 10, 20, 11, &"iron")
			# Bold embossed crimson field & gold heraldic cross + central steel boss!
			_p_box(lvol, 4, 2, 11, 8, 18, 11, &"her_crimson")
			_p_box(lvol, 5, 2, 12, 7, 18, 12, &"gold", 1)
			_p_box(lvol, 4, 10, 12, 8, 12, 12, &"gold", 1)
			_p_box(lvol, 5, 10, 13, 7, 12, 13, &"steel", 1)
		"poacher_scout":
			# Left arm extended holding a tall curved YEW LONGBOW (`24` voxels tall!) + nocked arrow
			lvol = _make_part_vol(Vector3i(9, 26, 16))
			l_lo = Vector3i(5, 2, -2)
			l_piv = Vector3(2.0, 16.0, 4.0)
			_p_box(lvol, 0, 11, 3, 3, 18, 6, &"forest_cloak")
			_p_box(lvol, 1, 11, 6, 4, 13, 11, skin_g)
			# Curved yew longbow stave (solid connected arc!)
			for by in range(1, 25):
				var bend := int(round(pow(absf(float(by) - 12.5) / 11.5, 2.0) * 4.0))
				var bz := 13 - bend
				_p_box(lvol, 2, by, bz, 3, by, bz + 1, &"yew")
				if by > 1:
					# Connect diagonally to guarantee 6-connectivity (0 floating voxels!)
					var prev_b := int(round(pow(absf(float(by - 1) - 12.5) / 11.5, 2.0) * 4.0))
					var prev_z := 13 - prev_b
					var zmin := mini(bz, prev_z)
					var zmax := maxi(bz, prev_z)
					_p_box(lvol, 2, by, zmin, 3, by, zmax + 1, &"yew")
			# Linen bowstring connecting tips through hand
			_p_box(lvol, 2, 2, 9, 2, 23, 9, &"linen", 0)
			# Steel-tipped arrow nocked across hand
			_p_box(lvol, 2, 12, 9, 3, 12, 15, &"oak")
			_p_set(lvol, 3, 12, 15, &"steel", 1)
		"wandering_friar":
			# Left arm raising a tall wooden crozier staff with a glowing GOLDEN SANCTUM LANTERN-CENSER!
			lvol = _make_part_vol(Vector3i(10, 28, 14))
			l_lo = Vector3i(5, 0, -2)
			l_piv = Vector3(2.0, 18.0, 4.0)
			_p_box(lvol, 0, 11, 3, 3, 19, 7, &"friar_robe")
			_p_box(lvol, 1, 12, 7, 4, 14, 10, skin_g)
			# Tall oak staff grounded to y=0 + arched lantern crook at top (`y=20..26`)
			_p_box(lvol, 2, 0, 9, 3, 25, 10, &"oak")
			_p_box(lvol, 2, 25, 9, 7, 26, 10, &"brass", 1)
			_p_box(lvol, 6, 22, 9, 7, 25, 10, &"brass", 0)
			# Hanging glowing golden sanctum lantern-censer
			_p_box(lvol, 5, 19, 8, 8, 22, 11, &"censer_gold")
			_p_box(lvol, 5, 18, 8, 8, 18, 11, &"brass", 2)
			_p_box(lvol, 5, 22, 8, 8, 22, 11, &"brass", 1)
		"hedge_chirurgeon":
			# Left arm holding a sturdy ashwood herbalist staff bound with green sage & herb pouch
			lvol = _make_part_vol(Vector3i(9, 27, 13))
			l_lo = Vector3i(5, 0, -2)
			l_piv = Vector3(2.0, 18.0, 4.0)
			_p_box(lvol, 0, 11, 3, 3, 19, 7, &"sage_cloak")
			_p_box(lvol, 1, 12, 7, 4, 14, 10, skin_g)
			_p_box(lvol, 2, 0, 9, 3, 24, 10, &"oak")
			_p_box(lvol, 1, 21, 8, 4, 24, 11, &"fern") # dried medicinal herb bundle lashed to staff!
			_p_box(lvol, 2, 24, 9, 3, 25, 10, &"brass", 1)
		_:
			# Guild Artificer left arm bracing brass schematic cylinder & iron gauntlet
			lvol = _make_part_vol(Vector3i(8, 14, 11))
			l_lo = Vector3i(5, 8, -2)
			l_piv = Vector3(2.0, 10.0, 4.0)
			_p_box(lvol, 0, 2, 3, 3, 11, 6, &"slate_tunic")
			_p_box(lvol, 1, 2, 6, 4, 4, 9, &"leather")
			_p_box(lvol, 2, 1, 8, 5, 6, 10, &"brass", 1)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:1037")
	parts.append({"name": &"arm_l", "parent": &"body", "pivot": l_piv, "attach": l_att, "lo": l_lo, "vol": lvol})

	# 4. Right Arm + Signature Right-Hand Weapon/Tool (Arming Sword / Tincture Phial / Prayer Beads / Dagger / Forge War-Hammer)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:1040")
	var rvol: VoxelVolume
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:1041")
	var r_lo: Vector3i
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:1042")
	var r_piv: Vector3
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:1043")
	var r_att := Vector3(2.5, 18.0, 6.5)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:1045")
	match archetype_id:
		"shieldbearer_veteran":
			# Raised arming sword with brass crossguard!
			rvol = _make_part_vol(Vector3i(8, 22, 15))
			r_lo = Vector3i(-12, 6, -2)
			r_piv = Vector3(5.0, 12.0, 4.0)
			_p_box(rvol, 3, 5, 3, 6, 13, 6, &"steel")
			_p_box(rvol, 2, 5, 6, 5, 7, 10, &"leather")
			# Pommel, grip, brass crossguard & tall gleaming steel blade
			_p_box(rvol, 3, 3, 9, 4, 8, 10, &"leather")
			_p_box(rvol, 1, 8, 9, 6, 9, 10, &"brass", 1)
			_p_box(rvol, 3, 10, 9, 4, 21, 10, &"steel", 1)
		"guild_artificer":
			# Heavy iron & brass FORGE WAR-HAMMER resting upright at ready!
			rvol = _make_part_vol(Vector3i(10, 24, 15))
			r_lo = Vector3i(-13, 5, -2)
			r_piv = Vector3(6.0, 13.0, 4.0)
			_p_box(rvol, 4, 6, 3, 7, 14, 6, &"slate_tunic")
			_p_box(rvol, 3, 6, 6, 6, 8, 10, &"leather")
			# Long oak hammer haft + hefty iron & brass-banded war-hammer head!
			_p_box(rvol, 4, 2, 9, 5, 20, 10, &"oak")
			_p_box(rvol, 2, 18, 6, 7, 22, 13, &"iron")
			_p_box(rvol, 2, 19, 8, 7, 21, 11, &"brass", 1)
		"hedge_chirurgeon":
			# Right arm holding a glowing emerald glass healing phial!
			rvol = _make_part_vol(Vector3i(8, 14, 12))
			r_lo = Vector3i(-12, 8, -2)
			r_piv = Vector3(5.0, 10.0, 4.0)
			_p_box(rvol, 3, 2, 3, 6, 11, 6, &"sage_cloak")
			_p_box(rvol, 2, 3, 6, 5, 5, 10, skin_g)
			_p_box(rvol, 2, 5, 9, 4, 8, 11, &"phial_green")
			_p_set(rvol, 3, 9, 10, &"oak", 0)
		"poacher_scout":
			# Right hand drawing back / gripping hunting dirk
			rvol = _make_part_vol(Vector3i(8, 14, 12))
			r_lo = Vector3i(-12, 8, -2)
			r_piv = Vector3(5.0, 10.0, 4.0)
			_p_box(rvol, 3, 2, 3, 6, 11, 6, &"forest_cloak")
			_p_box(rvol, 2, 3, 6, 5, 5, 9, skin_g)
			_p_box(rvol, 3, 4, 9, 4, 8, 11, &"steel", 1)
		_:
			# Wandering Friar right hand raised in blessing gesture
			rvol = _make_part_vol(Vector3i(8, 14, 12))
			r_lo = Vector3i(-12, 8, -2)
			r_piv = Vector3(5.0, 10.0, 4.0)
			_p_box(rvol, 3, 2, 3, 6, 11, 6, &"friar_robe")
			_p_box(rvol, 2, 4, 6, 5, 7, 10, skin_g)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:1093")
	parts.append({"name": &"arm_r", "parent": &"body", "pivot": r_piv, "attach": r_att, "lo": r_lo, "vol": rvol})

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:1095")
	var floating := 0
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:1096")
	for p: Dictionary in parts:
		var pv: VoxelVolume = p["vol"]
		pv.bake_sky()
		floating += audit_part_floating_voxels(pv)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_companion_rig:1101")
	return {
		"archetype_id": archetype_id,
		"parts": parts,
		"floating_voxels": floating,
	}


func _spawn_companion_rig(rig: Dictionary, parent: Node3D, world_pos: Vector3, yaw_rad: float) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var root_n := Node3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_companion_rig:1110")
	root_n.position = world_pos
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_companion_rig:1111")
	root_n.rotation = Vector3(0.0, yaw_rad, 0.0)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_companion_rig:1112")
	parent.add_child(root_n)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_companion_rig:1114")
	for p: Dictionary in (rig["parts"] as Array):
		var vol: VoxelVolume = p["vol"]
		var lo: Vector3i = p["lo"]
		var part_n := Node3D.new()
		part_n.name = String(p["name"])
		part_n.position = Vector3(lo) * S
		root_n.add_child(part_n)
		for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
			var m: ArrayMesh = ch["mesh"]
			if m != null and m.get_surface_count() > 0:
				var mi := MeshInstance3D.new()
				mi.mesh = m
				for si in m.get_surface_count():
					mi.set_surface_override_material(si, _vox_glow if m.surface_get_name(si) == "glow" else _vox_mat)
				part_n.add_child(mi)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_companion_rig:1129")
	return root_n


# ===================================================================== Glowing SHIELD_WALL Floor Arc, Chevrons & G-33 Emblems

func _emissive_mat(col: Color, alpha: float = 0.90, energy: float = 1.75) -> StandardMaterial3D:
	var zzt := Time.get_ticks_usec()
	var m := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _emissive_mat:1136")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _emissive_mat:1137")
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _emissive_mat:1138")
	m.emission_enabled = true
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _emissive_mat:1139")
	m.emission = col
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _emissive_mat:1140")
	m.emission_energy_multiplier = energy
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _emissive_mat:1141")
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _emissive_mat:1143")
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _emissive_mat:1144")
	return m


func _build_shield_wall_tactical_arc(parent: Node3D, floor_y: float, _positions: Array[Vector3]) -> void:
	# Sweeping translucent golden-cyan tactical SHIELD_WALL arc across the stone overlook flagstones
	var zzt := Time.get_ticks_usec()
	var center := Vector3(104.0 * S, floor_y, 88.0 * S)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1150")
	var arc_mat := _emissive_mat(Color("#70d4ff"), 0.70, 1.65)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1151")
	var gold_mat := _emissive_mat(Color("#ffd25a"), 0.92, 1.95)

	# Curved arc strip spanning angles from -60 deg to +60 deg in front (+Z) of the retinue
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1154")
	var st := SurfaceTool.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1155")
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1156")
	var segs := 36
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1157")
	var r_in := 3.12
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1158")
	var r_out := 3.36
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1159")
	var a_min := deg_to_rad(-62.0)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1160")
	var a_max := deg_to_rad(62.0)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1161")
	for i in segs:
		var a0 := lerpf(a_min, a_max, float(i) / float(segs))
		var a1 := lerpf(a_min, a_max, float(i + 1) / float(segs))
		var p0 := center + Vector3(sin(a0) * r_in, 0.0, cos(a0) * r_in)
		var p1 := center + Vector3(sin(a0) * r_out, 0.0, cos(a0) * r_out)
		var p2 := center + Vector3(sin(a1) * r_out, 0.0, cos(a1) * r_out)
		var p3 := center + Vector3(sin(a1) * r_in, 0.0, cos(a1) * r_in)
		st.add_vertex(p0)
		st.add_vertex(p1)
		st.add_vertex(p2)
		st.add_vertex(p0)
		st.add_vertex(p2)
		st.add_vertex(p3)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1174")
	st.generate_normals()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1175")
	var arc_mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1176")
	arc_mi.name = "ShieldWallTacticalArc"
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1177")
	arc_mi.mesh = st.commit()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1178")
	arc_mi.material_override = arc_mat
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1179")
	parent.add_child(arc_mi)

	# 5 crisp forward-pointing tactical floor chevrons along the outer rim of the shield wall
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _build_shield_wall_tactical_arc:1182")
	for deg: float in [-46.0, -23.0, 0.0, 23.0, 46.0]:
		var ang := deg_to_rad(deg)
		var cp := center + Vector3(sin(ang) * 3.68, 0.015, cos(ang) * 3.68)
		var chev := Node3D.new()
		chev.name = "FormationChevron_%d" % int(deg)
		chev.position = cp
		chev.rotation = Vector3(0.0, ang, 0.0)
		parent.add_child(chev)
		_add_bar(chev, Vector3(-0.14, 0.0, -0.05), Vector3(0.32, 0.03, 0.07), Vector3(0.0, -0.58, 0.0), gold_mat)
		_add_bar(chev, Vector3(0.14, 0.0, -0.05), Vector3(0.32, 0.03, 0.07), Vector3(0.0, 0.58, 0.0), gold_mat)


func _spawn_ground_ring(parent: Node3D, world_pos: Vector3, col: Color) -> void:
	var zzt := Time.get_ticks_usec()
	var st := SurfaceTool.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_ground_ring:1196")
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_ground_ring:1197")
	var segs := 24
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_ground_ring:1198")
	var r_in := 0.34
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_ground_ring:1199")
	var r_out := 0.41
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_ground_ring:1200")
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
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_ground_ring:1213")
	st.generate_normals()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_ground_ring:1214")
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_ground_ring:1215")
	mi.mesh = st.commit()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_ground_ring:1216")
	mi.material_override = _emissive_mat(col, 0.62, 1.45)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_ground_ring:1217")
	mi.position = world_pos
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_ground_ring:1218")
	parent.add_child(mi)


## Spawns one of the 6 distinct G-33 colour-blind-safe 3D geometric role emblems above a companion.
func _spawn_role_emblem_3d(parent: Node3D, node_name: String, emblem_id: String, world_pos: Vector3, col: Color, scale_f: float = 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var root_e := Node3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_role_emblem_3d:1224")
	root_e.name = node_name
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_role_emblem_3d:1225")
	root_e.position = world_pos
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_role_emblem_3d:1226")
	root_e.scale = Vector3.ONE * scale_f
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_role_emblem_3d:1227")
	parent.add_child(root_e)

	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_role_emblem_3d:1229")
	var mat := _emissive_mat(col.lightened(0.10), 0.94, 1.48)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _spawn_role_emblem_3d:1230")
	match emblem_id:
		"shield_hexagon":
			# 6-sided shield hexagon outline + bold vertical pale inside
			for k in 6:
				var a0 := (float(k) / 6.0) * TAU + PI / 6.0
				var a1 := (float(k + 1) / 6.0) * TAU + PI / 6.0
				var p0 := Vector3(cos(a0) * 0.21, sin(a0) * 0.21, 0.0)
				var p1 := Vector3(cos(a1) * 0.21, sin(a1) * 0.21, 0.0)
				_add_segment(root_e, p0, p1, 0.042, mat)
			_add_bar(root_e, Vector3.ZERO, Vector3(0.055, 0.26, 0.045), Vector3.ZERO, mat)
		"cross_chalice":
			# Crisp apothecary cross atop chalice cup base
			_add_bar(root_e, Vector3(0.0, 0.05, 0.0), Vector3(0.06, 0.28, 0.045), Vector3.ZERO, mat)
			_add_bar(root_e, Vector3(0.0, 0.08, 0.0), Vector3(0.26, 0.06, 0.045), Vector3.ZERO, mat)
			_add_bar(root_e, Vector3(0.0, -0.14, 0.0), Vector3(0.22, 0.05, 0.045), Vector3.ZERO, mat)
		"scroll_diamond":
			# Crisp upright scholar diamond frame + inner horizontal scroll line
			var pts := [Vector3(0, 0.22, 0), Vector3(0.20, 0, 0), Vector3(0, -0.22, 0), Vector3(-0.20, 0, 0)]
			for k in 4:
				_add_segment(root_e, pts[k], pts[(k + 1) % 4], 0.042, mat)
			_add_bar(root_e, Vector3.ZERO, Vector3(0.18, 0.045, 0.045), Vector3.ZERO, mat)
		"arrow_chevron":
			# Double stacked upward scout chevrons
			for dy: float in [-0.07, 0.09]:
				_add_bar(root_e, Vector3(-0.09, dy, 0.0), Vector3(0.21, 0.048, 0.045), Vector3(0.0, 0.0, 0.62), mat)
				_add_bar(root_e, Vector3(0.09, dy, 0.0), Vector3(0.21, 0.048, 0.045), Vector3(0.0, 0.0, -0.62), mat)
		"lantern_circle":
			# Radiant lantern ring with glowing inner sanctum dot
			for k in 12:
				var a0 := (float(k) / 12.0) * TAU
				var a1 := (float(k + 1) / 12.0) * TAU
				_add_segment(root_e, Vector3(cos(a0) * 0.20, sin(a0) * 0.20, 0.0), Vector3(cos(a1) * 0.20, sin(a1) * 0.20, 0.0), 0.040, mat)
			_add_bar(root_e, Vector3.ZERO, Vector3(0.095, 0.095, 0.05), Vector3(0.0, 0.0, PI * 0.25), mat)
		"gear_octagon":
			# 8-sided artificer gear octagon + radial gear teeth
			for k in 8:
				var a0 := (float(k) / 8.0) * TAU
				var a1 := (float(k + 1) / 8.0) * TAU
				_add_segment(root_e, Vector3(cos(a0) * 0.17, sin(a0) * 0.17, 0.0), Vector3(cos(a1) * 0.17, sin(a1) * 0.17, 0.0), 0.040, mat)
				var am := (a0 + a1) * 0.5
				_add_bar(root_e, Vector3(cos(am) * 0.22, sin(am) * 0.22, 0.0), Vector3(0.055, 0.055, 0.045), Vector3(0.0, 0.0, am), mat)
		_:
			_add_bar(root_e, Vector3.ZERO, Vector3(0.18, 0.18, 0.045), Vector3.ZERO, mat)


func _add_bar(parent: Node3D, pos: Vector3, sz: Vector3, rot: Vector3, mat: Material) -> void:
	var zzt := Time.get_ticks_usec()
	var bm := BoxMesh.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _add_bar:1277")
	bm.size = sz
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _add_bar:1278")
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _add_bar:1279")
	mi.mesh = bm
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _add_bar:1280")
	mi.material_override = mat
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _add_bar:1281")
	mi.position = pos
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _add_bar:1282")
	mi.rotation = rot
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _add_bar:1283")
	parent.add_child(mi)


func _add_segment(parent: Node3D, a: Vector3, b: Vector3, thickness: float, mat: Material) -> void:
	var zzt := Time.get_ticks_usec()
	var mid := (a + b) * 0.5
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _add_segment:1288")
	var diff := b - a
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _add_segment:1289")
	var length := diff.length()
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _add_segment:1290")
	if length < 0.001:
		return
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _add_segment:1292")
	var ang := atan2(diff.y, diff.x)
	zzt = LoadTrace.zz(zzt, "retinue_war_council_builder.gd _add_segment:1293")
	_add_bar(parent, mid, Vector3(length + thickness * 0.45, thickness, thickness), Vector3(0.0, 0.0, ang), mat)
