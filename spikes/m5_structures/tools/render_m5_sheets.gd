extends SceneTree
## Renders the 2 M5 Dark & Defence Structures contact sheets (windowed Vulkan Forward+, NOT --headless):
##   1. results/m5_sheet1_exterior_15.png     — 4x4: all 15 M5 structures exterior showcase + underdeep Boss Hall hero
##   2. results/m5_sheet2_interiors_dark.png  — 4x4: cutaways (watchtower stairs, lock-up cells, palisade gatehouse,
##                                              crypt/barrow/ossuary, plague/hex/cult/bandit/boss interiors, gore off vs full!)
##
## Run (needs a real GPU window):
##   godot --path spikes/m5_structures --fixed-fps 30 --script res://tools/render_m5_sheets.gd -- [sheet1] [sheet2]

const VOX := 1.0 / 16.0
const TILE_W := 640
const TILE_H := 480
const MARGIN := 12
const PAD_Y := 16

var _mat: ShaderMaterial
var _glow: ShaderMaterial
var _scene: Node3D
var _cam: Camera3D
var _sun: DirectionalLight3D
var _env: WorldEnvironment
var _hud: CanvasLayer
var _title_lbl: Label
var _sub_lbl: Label
var _badge_bg: ColorRect
var _out_dir := ""


func _initialize() -> void:
	_out_dir = ProjectSettings.globalize_path("res://results")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	DisplayServer.window_set_size(Vector2i(TILE_W, TILE_H))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/m5_voxel.gdshader")
	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/m5_glow.gdshader")

	_setup_hud()
	_run.call_deferred()


func _setup_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 10
	root.add_child(_hud)

	var bar := ColorRect.new()
	bar.color = Color(0.06, 0.07, 0.09, 0.88)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -62
	bar.offset_bottom = 0
	_hud.add_child(bar)

	var accent := ColorRect.new()
	accent.color = Color(0.76, 0.34, 0.24, 0.95)
	accent.set_anchors_preset(Control.PRESET_TOP_WIDE)
	accent.offset_top = 0
	accent.offset_bottom = 3
	bar.add_child(accent)
	_badge_bg = accent

	_title_lbl = Label.new()
	_title_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title_lbl.offset_left = 14
	_title_lbl.offset_top = 6
	_title_lbl.offset_right = -14
	_title_lbl.offset_bottom = 34
	_title_lbl.add_theme_font_size_override("font_size", 19)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88))
	bar.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_sub_lbl.offset_left = 14
	_sub_lbl.offset_top = 34
	_sub_lbl.offset_right = -14
	_sub_lbl.offset_bottom = 58
	_sub_lbl.add_theme_font_size_override("font_size", 13)
	_sub_lbl.add_theme_color_override("font_color", Color(0.78, 0.82, 0.86))
	bar.add_child(_sub_lbl)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var want_all := not (args.has("sheet1") or args.has("sheet2"))
	await process_frame
	if want_all or args.has("sheet1"):
		await _render_sheet1()
	if want_all or args.has("sheet2"):
		await _render_sheet2()
	print("ALL M5 SHEETS DONE")
	quit(0)


# ===================================================================== scene helpers

func _reset_scene(sky: Color, light_col: Color, underground := false, interior := false, moody := false) -> void:
	if _scene != null:
		_scene.queue_free()
		await process_frame
	_scene = Node3D.new()
	root.add_child(_scene)

	_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	if underground:
		e.background_color = Color(0.05, 0.07, 0.12)
	elif moody:
		e.background_color = Color(0.28, 0.34, 0.42)
	else:
		e.background_color = sky.lerp(Color(0.62, 0.74, 0.86), 0.35)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	if underground:
		e.ambient_light_color = Color(0.36, 0.48, 0.66)
		e.ambient_light_energy = 0.60
	elif moody:
		e.ambient_light_color = Color(0.76, 0.82, 0.90)
		e.ambient_light_energy = 0.52
	else:
		e.ambient_light_color = Color(0.95, 0.92, 0.86)
		e.ambient_light_energy = 0.58 if interior else 0.50
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.24 if underground else 1.05
	_env.environment = e
	_scene.add_child(_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-42, 34, 0) if not interior else Vector3(-58, 28, 0)
	_sun.light_color = Color(0.64, 0.80, 0.96) if underground else (Color(0.86, 0.90, 0.96) if moody else light_col)
	_sun.light_energy = 0.84 if underground else (1.12 if (interior or moody) else 1.28)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	_scene.add_child(_sun)

	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.near = 0.05
	_cam.far = 260.0
	_scene.add_child(_cam)
	_cam.make_current()


func _add_volume_mesh(vol: VoxelVolume, from_xz: Vector2i, to_xz: Vector2i) -> void:
	vol.bake_sky()
	var step := 64
	for z in range(from_xz.y, to_xz.y, step):
		for x in range(from_xz.x, to_xz.x, step):
			var m := vol.build_mesh(Vector2i(x, z), Vector2i(mini(x + step, to_xz.x), mini(z + step, to_xz.y)), VOX, Vector3.ZERO)
			if m == null or m.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for i in m.get_surface_count():
				mi.set_surface_override_material(i, _glow if m.surface_get_name(i) == "glow" else _mat)
			_scene.add_child(mi)


func _add_lights(lights: Array, boost := 1.0) -> void:
	var n := mini(lights.size(), 12)
	for i in n:
		var ld: Dictionary = lights[i]
		var l := OmniLight3D.new()
		l.position = (ld.pos as Vector3) * VOX
		var k: StringName = ld.get("kind", &"LAMP")
		match k:
			&"FIRE": l.light_color = Color(1.0, 0.55, 0.24)
			&"FUNGUS": l.light_color = Color(0.25, 0.92, 0.78)
			&"COLD": l.light_color = Color(0.68, 0.90, 0.82)
			_: l.light_color = Color(1.0, 0.82, 0.50)
		l.light_energy = float(ld.get("energy", 1.3)) * boost
		l.omni_range = float(ld.get("range", 6.5))
		l.omni_attenuation = 1.15
		_scene.add_child(l)


func _set_caption(title: String, subtitle: String, accent := Color(0.80, 0.56, 0.24)) -> void:
	_title_lbl.text = title
	_sub_lbl.text = subtitle
	_badge_bg.color = accent


func _capture_tile(eye_vox: Vector3, target_vox: Vector3) -> Image:
	_cam.position = eye_vox * VOX
	_cam.look_at(target_vox * VOX, Vector3.UP)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


func _compose_sheet(tiles: Array[Image], cols: int, rows: int, out_name: String) -> void:
	var tw := 520
	var th := 390
	var pad := 6
	var sheet_w := cols * tw + (cols + 1) * pad
	var sheet_h := rows * th + (rows + 1) * pad
	var sheet := Image.create(sheet_w, sheet_h, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.08, 0.09, 0.11))
	for i in mini(tiles.size(), cols * rows):
		var img: Image = tiles[i].duplicate() as Image
		img.resize(tw, th, Image.INTERPOLATE_LANCZOS)
		var cx := i % cols
		var cy := i / cols
		var dst := Vector2i(pad + cx * (tw + pad), pad + cy * (th + pad))
		sheet.blit_rect(img, Rect2i(0, 0, tw, th), dst)
	var path := _out_dir.path_join(out_name)
	sheet.save_png(path)
	print("SHEET SAVED: %s (%dx%d)" % [path, sheet_w, sheet_h])


func _build_one(stype: StringName, seed_val: int, biome := &"temperate_meadow", variant := &"", gore_level := &"low") -> Dictionary:
	var plan := M5StructureBuilder.plan_for({type = stype, seed = seed_val, variant = variant, gore_level = gore_level}, {biome = biome})
	var lot: Vector3i = plan.lot_size
	var origin := Vector3i(MARGIN, PAD_Y, MARGIN)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + MARGIN * 2, lot.y + PAD_Y + 8, lot.z + MARGIN * 2))
	var res := M5StructureBuilder.build(plan, vol, origin)
	var prof := M4BiomeData.profile(biome)
	return {vol = vol, origin = origin, res = res, prof = prof}


## Strips severed floating voxel fragments created by cutaway slicing via 6-connected BFS from base_y.
func _prune_cutaway_floaters(vol: VoxelVolume, o: Vector3i, lot: Vector3i, base_y: int) -> void:
	var vsz := vol.get_size()
	var data := vol.get_data()
	var x0 := o.x
	var x1 := mini(vsz.x, o.x + lot.x)
	var y0 := maxi(0, base_y)
	var y1 := mini(vsz.y, o.y + lot.y)
	var z0 := o.z
	var z1 := mini(vsz.z, o.z + lot.z)
	var sx := x1 - x0
	var sy := y1 - y0
	var sz := z1 - z0
	if sx <= 0 or sy <= 0 or sz <= 0:
		return
	var n := sx * sy * sz
	var stride_z := sx
	var stride_y := sx * sz
	var vsx := vsz.x
	var vszz := vsz.z
	var occ := PackedByteArray()
	occ.resize(n)
	occ.fill(0)
	var vis := PackedByteArray()
	vis.resize(n)
	vis.fill(0)
	var q := PackedInt32Array()

	for y in range(y0, y1):
		var vy := y * vszz
		var ly_off := (y - y0) * stride_y
		for z in range(z0, z1):
			var row_v := vsx * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				if data[x + row_v] != 0:
					var idx := lz_off + (x - x0)
					occ[idx] = 1
					if y <= base_y + 1:
						vis[idx] = 1
						q.append(idx)

	var head := 0
	while head < q.size():
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var ly := idx / stride_y
		var lz := rem / stride_z
		var lx := rem % stride_z
		if lx > 0:
			var ni := idx - 1
			if vis[ni] == 0 and occ[ni] == 1: vis[ni] = 1; q.append(ni)
		if lx + 1 < sx:
			var ni := idx + 1
			if vis[ni] == 0 and occ[ni] == 1: vis[ni] = 1; q.append(ni)
		if lz > 0:
			var ni := idx - stride_z
			if vis[ni] == 0 and occ[ni] == 1: vis[ni] = 1; q.append(ni)
		if lz + 1 < sz:
			var ni := idx + stride_z
			if vis[ni] == 0 and occ[ni] == 1: vis[ni] = 1; q.append(ni)
		if ly > 0:
			var ni := idx - stride_y
			if vis[ni] == 0 and occ[ni] == 1: vis[ni] = 1; q.append(ni)
		if ly + 1 < sy:
			var ni := idx + stride_y
			if vis[ni] == 0 and occ[ni] == 1: vis[ni] = 1; q.append(ni)

	for idx in n:
		if occ[idx] == 1 and vis[idx] == 0:
			var rem := idx % stride_y
			vol.set_voxel(x0 + (rem % stride_z), y0 + (idx / stride_y), z0 + (rem / stride_z), 0)


func _exterior_camera(stype: StringName, o: Vector3i, lot: Vector3i) -> Dictionary:
	var base_dist := maxf(float(lot.x), float(lot.z))
	var center := Vector3(o.x + lot.x * 0.5, o.y + 30.0, o.z + lot.z * 0.5)
	var dist := base_dist * 1.24
	var eye := center + Vector3(dist * 0.66, dist * 0.42, dist * 0.82)

	match stype:
		&"watchtower":
			center = Vector3(o.x + lot.x * 0.50, o.y + 48.0, o.z + lot.z * 0.50)
			dist = base_dist * 1.62
			eye = center + Vector3(dist * 0.66, dist * 0.36, dist * 0.84)
		&"cult_lodge":
			center = Vector3(o.x + lot.x * 0.50, o.y + 58.0, o.z + lot.z * 0.50)
			dist = base_dist * 1.98
			eye = center + Vector3(dist * 0.64, dist * 0.38, dist * 0.84)
		&"lockup":
			center = Vector3(o.x + lot.x * 0.50, o.y + 32.0, o.z + lot.z * 0.54)
			dist = base_dist * 1.32
			eye = center + Vector3(-dist * 0.52, dist * 0.42, dist * 0.86)
		&"palisade":
			center = Vector3(o.x + lot.x * 0.50, o.y + 30.0, o.z + lot.z * 0.52)
			dist = base_dist * 1.28
			eye = center + Vector3(dist * 0.58, dist * 0.40, dist * 0.84)
		&"earthwork":
			center = Vector3(o.x + lot.x * 0.50, o.y + 18.0, o.z + lot.z * 0.54)
			dist = base_dist * 1.18
			eye = center + Vector3(dist * 0.62, dist * 0.42, dist * 0.80)
		&"churchyard":
			center = Vector3(o.x + lot.x * 0.50, o.y + 30.0, o.z + lot.z * 0.52)
			dist = base_dist * 1.38
			eye = center + Vector3(-dist * 0.52, dist * 0.46, dist * 0.82)
		&"crypt", &"ossuary":
			center = Vector3(o.x + lot.x * 0.50, o.y + 36.0, o.z + lot.z * 0.50)
			dist = base_dist * 1.40
			eye = center + Vector3(dist * 0.58, dist * 0.40, dist * 0.84)
		&"barrow":
			center = Vector3(o.x + lot.x * 0.50, o.y + 24.0, o.z + lot.z * 0.52)
			dist = base_dist * 1.22
			eye = center + Vector3(dist * 0.56, dist * 0.38, dist * 0.84)
		&"gallows":
			center = Vector3(o.x + lot.x * 0.50, o.y + 24.0, o.z + lot.z * 0.50)
			dist = base_dist * 1.24
			eye = center + Vector3(dist * 0.62, dist * 0.36, dist * 0.82)
		&"gibbet":
			center = Vector3(o.x + lot.x * 0.48, o.y + 26.0, o.z + lot.z * 0.46)
			dist = base_dist * 1.26
			eye = center + Vector3(dist * 0.58, dist * 0.34, dist * 0.84)
		&"plague_house":
			center = Vector3(o.x + lot.x * 0.50, o.y + 34.0, o.z + lot.z * 0.52)
			dist = base_dist * 1.38
			eye = center + Vector3(-dist * 0.48, dist * 0.38, dist * 0.86)
		&"hex_hut":
			center = Vector3(o.x + lot.x * 0.50, o.y + 42.0, o.z + lot.z * 0.52)
			dist = base_dist * 1.64
			eye = center + Vector3(-dist * 0.50, dist * 0.38, dist * 0.86)
		&"bandit_hideout":
			center = Vector3(o.x + lot.x * 0.50, o.y + 20.0, o.z + lot.z * 0.52)
			dist = base_dist * 1.24
			eye = center + Vector3(dist * 0.52, dist * 0.54, dist * 0.78)
		&"boss_hall":
			center = Vector3(o.x + lot.x * 0.50, o.y + 40.0, o.z + lot.z * 0.52)
			dist = base_dist * 1.48
			eye = center + Vector3(-dist * 0.54, dist * 0.38, dist * 0.84)
	return {eye = eye, center = center}


# ===================================================================== Sheet 1: All 15 M5 Exteriors + Underdeep Hero

func _render_sheet1() -> void:
	print("Rendering M5 Sheet 1: All 15 M5 Structure Exteriors + Biome Hero...")
	var tiles: Array[Image] = []
	var labels := {
		&"watchtower": ["1. watchtower [Defence]", "Stone guardroom, 17-vox stair, crenels, beacon & pennant", Color(0.36, 0.62, 0.84)],
		&"lockup": ["2. lockup [Defence / Jail]", "Stone village lock-up, iron-barred cell, stocks & notice board", Color(0.36, 0.62, 0.84)],
		&"palisade": ["3. palisade [Defence]", "Pointed log wall, timber gatehouse, fighting walk & ditch", Color(0.36, 0.62, 0.84)],
		&"earthwork": ["4. earthwork [Defence]", "Turf rampart bank, log revetment, stakes, ditch & sally-port", Color(0.36, 0.62, 0.84)],
		&"churchyard": ["5. churchyard [Burial]", "Covered lychgate, stone walls, grave rows, yew & shed", Color(0.56, 0.74, 0.44)],
		&"crypt": ["6. crypt [Dungeon Entrance]", "Vaulted mausoleum, cold warding lamps & descending portal", Color(0.46, 0.72, 0.68)],
		&"barrow": ["7. barrow [Dungeon Entrance]", "Turf burial mound, standing kerb-stones & megalithic portal", Color(0.46, 0.72, 0.68)],
		&"ossuary": ["8. ossuary [Dark / Dungeon]", "Charnel chapel, facade skull niches & STYLE C6 skull_grid", Color(0.76, 0.34, 0.28)],
		&"gallows": ["9. gallows [Dark Place]", "STYLE 7.3 post-beam scaffold, 18-vox steps & notice board", Color(0.76, 0.34, 0.28)],
		&"gibbet": ["10. gibbet [Dark Place]", "Crossroads braced mast, chain & iron gibbet cage over cairn", Color(0.76, 0.34, 0.28)],
		&"plague_house": ["11. plague_house [Dark Place]", "Quarantined house, chalk cross, boarded windows & lime", Color(0.76, 0.34, 0.28)],
		&"hex_hut": ["12. hex_hut [Dark Place]", "Witch's steep-roofed hut, bone fence, pumpkins & herbs", Color(0.76, 0.34, 0.28)],
		&"cult_lodge": ["13. cult_lodge [Dark Place]", "Ordinary 2F shopfront hiding secret sanctuary & attic lodge", Color(0.76, 0.34, 0.28)],
		&"bandit_hideout": ["14. bandit_hideout [Lair]", "Stake palisade camp, lookout pole, fire ring, tents & cage", Color(0.84, 0.56, 0.24)],
		&"boss_hall": ["15. boss_hall [Lair / Seat]", "Patched monster hall, horned portal, junk totem & bell", Color(0.84, 0.56, 0.24)],
	}

	for i in M5StructureBuilder.ALL_TYPES.size():
		var stype := M5StructureBuilder.ALL_TYPES[i]
		var b := _build_one(stype, 1000 + i * 19, &"temperate_meadow", &"", &"low")
		var prof: Dictionary = b.prof
		var moody: bool = stype in M5StructureBuilder.DARK_TYPES
		await _reset_scene(prof.sky_tint, prof.light_tint, false, false, moody)
		var o: Vector3i = b.origin
		var lot: Vector3i = b.res.lot_size
		_add_volume_mesh(b.vol, Vector2i(o.x, o.z), Vector2i(o.x + lot.x, o.z + lot.z))
		_add_lights(b.res.lights, 1.15 if moody else 0.95)
		var cap: Array = labels[stype]
		_set_caption(cap[0], cap[1], cap[2])
		var cam := _exterior_camera(stype, o, lot)
		tiles.append(await _capture_tile(cam.eye, cam.center))

	# 16. Biome Adaptation Showcase: Underdeep Goblin Boss Hall (rubble masonry, cavern roof, cold/fungus lighting!)
	var b_ud := _build_one(&"boss_hall", 6074, &"underdeep", &"cave_hall", &"low")
	await _reset_scene(b_ud.prof.sky_tint, b_ud.prof.light_tint, true, false, false)
	var ou: Vector3i = b_ud.origin
	var lu: Vector3i = b_ud.res.lot_size
	_add_volume_mesh(b_ud.vol, Vector2i(ou.x, ou.z), Vector2i(ou.x + lu.x, ou.z + lu.z))
	_add_lights(b_ud.res.lights, 1.65)
	_set_caption("16. Biome: underdeep / boss_hall", "goblin_warren rubble masonry, horn parapet & cavern lighting", Color(0.22, 0.84, 0.74))
	var cam_u := _exterior_camera(&"boss_hall", ou, lu)
	tiles.append(await _capture_tile(cam_u.eye, cam_u.center))

	_compose_sheet(tiles, 4, 4, "m5_sheet1_exterior_15.png")


# ===================================================================== Sheet 2: Cutaways, Interiors & Gore Contrast

func _cutaway_tile(stype: StringName, seed_val: int, cut_y_rel: int, title: String, sub: String,
		cam_off: Vector3, target_off: Vector3, gore_level := &"low",
		south_drop_z_rel := -1, south_drop_y_rel := 14, accent := Color(0.84, 0.56, 0.24),
		biome := &"temperate_meadow") -> Image:
	var b := _build_one(stype, seed_val, biome, &"", gore_level)
	var vol: VoxelVolume = b.vol
	var o: Vector3i = b.origin
	var lot: Vector3i = b.res.lot_size
	var sz := vol.get_size()
	if cut_y_rel > 0:
		vol.fill_box(Vector3i(0, o.y + cut_y_rel, 0), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
	if south_drop_z_rel >= 0:
		vol.fill_box(Vector3i(0, o.y + south_drop_y_rel, o.z + south_drop_z_rel), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
	_prune_cutaway_floaters(vol, o, lot, o.y - 1)

	await _reset_scene(Color(0.22, 0.26, 0.34), Color(1.0, 0.94, 0.84), false, true, false)
	_add_volume_mesh(vol, Vector2i(o.x, o.z), Vector2i(o.x + lot.x, o.z + lot.z))
	_add_lights(b.res.lights, 1.3)
	_set_caption(title, sub, accent)
	var ctr := Vector3(o.x + lot.x * 0.5, o.y + 12.0, o.z + lot.z * 0.5) + target_off
	return await _capture_tile(ctr + cam_off, ctr)


func _render_sheet2() -> void:
	print("Rendering M5 Sheet 2: Interiors, Cutaways & Gore Contrast (off vs full)...")
	var tiles: Array[Image] = []
	var c_def := Color(0.36, 0.62, 0.84)
	var c_bur := Color(0.46, 0.72, 0.68)
	var c_drk := Color(0.76, 0.34, 0.28)
	var c_gor := Color(0.90, 0.24, 0.22)

	# 1. Watchtower 1F Guardroom & 17-vox Interior Stairs Cutaway
	tiles.append(await _cutaway_tile(&"watchtower", 2001, 42,
			"1. Watchtower Stairs & Guardroom", "17-vox open-balustrade stair, weapon rack, table & banners",
			Vector3(44, 62, 70), Vector3(0, 2, -2), &"low", 86, 12, c_def))
	# 2. Lock-up Cell Corridor & Gaol Cell Cutaway (+ exterior stocks visible!)
	tiles.append(await _cutaway_tile(&"lockup", 2002, 34,
			"2. Lock-up Cells & Stocks", "Iron-barred cell partition, open gate, cot, chalk tallies & stocks",
			Vector3(38, 58, 72), Vector3(0, 0, 4), &"low", 61, 10, c_def))
	# 3. Palisade Gatehouse Rear Wall-Walk & 17-vox Sentry Stair
	var b_pal := _build_one(&"palisade", 2003, &"temperate_meadow")
	await _reset_scene(b_pal.prof.sky_tint, b_pal.prof.light_tint, false, false, false)
	_add_volume_mesh(b_pal.vol, Vector2i(b_pal.origin.x, b_pal.origin.z), Vector2i(b_pal.origin.x + b_pal.res.lot_size.x, b_pal.origin.z + b_pal.res.lot_size.z))
	_add_lights(b_pal.res.lights, 1.0)
	_set_caption("3. Palisade Rear Stair & Wall-Walk", "17-vox rear sentry stair, upper catwalk & open timber gate", c_def)
	var pc := Vector3(b_pal.origin.x + 62, b_pal.origin.y + 30, b_pal.origin.z + 38)
	tiles.append(await _capture_tile(pc + Vector3(-86, 68, -110), pc))
	# 4. Earthwork Rear Stepped Turf Ramp & Sally-Port
	var b_ew := _build_one(&"earthwork", 2004, &"temperate_meadow")
	await _reset_scene(b_ew.prof.sky_tint, b_ew.prof.light_tint, false, false, false)
	_add_volume_mesh(b_ew.vol, Vector2i(b_ew.origin.x, b_ew.origin.z), Vector2i(b_ew.origin.x + b_ew.res.lot_size.x, b_ew.origin.z + b_ew.res.lot_size.z))
	_add_lights(b_ew.res.lights, 1.0)
	_set_caption("4. Earthwork Rear Ramp & Sally-Port", "Stepped turf climb (rise 4, going 5), parapet crest & beacon", c_def)
	var ec := Vector3(b_ew.origin.x + 62, b_ew.origin.y + 14, b_ew.origin.z + 52)
	tiles.append(await _capture_tile(ec + Vector3(-56, 48, -76), ec))

	# 5. Churchyard Aerial Overview (lychgate, grave rows, memorial cross, uncut yew, shed)
	tiles.append(await _cutaway_tile(&"churchyard", 2005, 0,
			"5. Churchyard & Lychgate", "Covered lychgate, headstone rows, cross, yew & gravedigger shed",
			Vector3(52, 78, 96), Vector3(0, 14, 0), &"low", -1, 14, c_bur))
	# 6. Crypt Cutaway (sarcophagus, wall niches, descending dungeon entrance threshold!)
	tiles.append(await _cutaway_tile(&"crypt", 2006, 36,
			"6. Crypt & Dungeon Descent", "Sarcophagus (lid ajar), niches & stepped subterranean portal",
			Vector3(42, 62, 72), Vector3(0, 0, -4), &"low", 72, 10, c_bur))
	# 7. Barrow Mound Cutaway (sliced turf mound revealing megalithic burial chamber!)
	tiles.append(await _cutaway_tile(&"barrow", 2007, 26,
			"7. Barrow Chamber Cutaway", "Sliced turf mound exposing stone chamber, sarcophagus & fungus",
			Vector3(42, 60, 74), Vector3(0, 0, -2), &"low", 72, 12, c_bur))
	# 8. Ossuary Cutaway (STYLE C6 6x6 skull_grid bone walls & stone altar!)
	tiles.append(await _cutaway_tile(&"ossuary", 2008, 36,
			"8. Ossuary Skull-Grid Cutaway", "STYLE C6 6x6 skull_grid bone walls, stone altar & cold lamps",
			Vector3(38, 60, 72), Vector3(0, 0, -4), &"low", 72, 10, c_drk))

	# 9. Plague House Cutaway (sickbeds, privacy screens, medicine counter, hearth & chalk cross)
	tiles.append(await _cutaway_tile(&"plague_house", 2009, 34,
			"9. Plague House Sickroom", "Partitioned sickbeds, healer counter, hearth & chalk marks",
			Vector3(38, 58, 66), Vector3(0, 0, -4), &"low", 63, 12, c_drk))
	# 10. Hex Hut Cutaway (alchemy bench, cauldron hearth, witch cot & pumpkin yard)
	tiles.append(await _cutaway_tile(&"hex_hut", 2010, 34,
			"10. Hex Hut Laboratory", "Alchemy bench, glowing elixir, cauldron hearth & bone fence",
			Vector3(38, 56, 66), Vector3(0, 0, -2), &"low", 67, 12, c_drk))
	# 11. Cult Lodge 1F Cutaway (front shopfront -> hidden bookshelf door -> dark altar & interrogation rack!)
	tiles.append(await _cutaway_tile(&"cult_lodge", 2011, 28,
			"11. Cult Lodge Hidden Sanctuary", "Shopfront -> open hidden door -> altar, rack & 17-vox stair",
			Vector3(34, 92, 62), Vector3(-2, 0, -4), &"full", 91, 10, c_drk))
	# 12. Bandit Hideout Interior Overview (fire ring, tents, captive pen, loot hoard)
	tiles.append(await _cutaway_tile(&"bandit_hideout", 2012, 0,
			"12. Bandit Hideout Compound", "Fire ring, canvas tents, captive pen, loot hoard & lookout",
			Vector3(54, 86, 108), Vector3(0, 14, 0), &"low", -1, 14, Color(0.84, 0.56, 0.24)))

	# 13. Boss Hall Cutaway (boss throne dais, firepit, treasury hoard, iron captive pen!)
	tiles.append(await _cutaway_tile(&"boss_hall", 2013, 38,
			"13. Boss Hall Cutaway", "Boss throne dais, fire ring, treasury hoard & captive pen",
			Vector3(46, 66, 76), Vector3(0, 0, -4), &"full", 77, 12, Color(0.84, 0.56, 0.24)))

	# 14 & 15: Direct Gore Isolation Contrast — Gallows gore_level=off vs gore_level=full!
	var b_goff := _build_one(&"gallows", 4099, &"temperate_meadow", &"", &"off")
	await _reset_scene(Color(0.24, 0.28, 0.36), Color(0.95, 0.90, 0.84), false, false, true)
	_add_volume_mesh(b_goff.vol, Vector2i(b_goff.origin.x, b_goff.origin.z), Vector2i(b_goff.origin.x + b_goff.res.lot_size.x, b_goff.origin.z + b_goff.res.lot_size.z))
	_add_lights(b_goff.res.lights, 1.1)
	_set_caption("14. Gore Contrast: Gallows (gore=off)", "Empty coiled noose & damp seep only (0 stain/gore)", Color(0.44, 0.74, 0.56))
	var gc := Vector3(b_goff.origin.x + 50, b_goff.origin.y + 28, b_goff.origin.z + 48)
	tiles.append(await _capture_tile(gc + Vector3(46, 24, 76), gc))

	var b_gfull := _build_one(&"gallows", 4099, &"temperate_meadow", &"", &"full")
	await _reset_scene(Color(0.24, 0.28, 0.36), Color(0.95, 0.90, 0.84), false, false, true)
	_add_volume_mesh(b_gfull.vol, Vector2i(b_gfull.origin.x, b_gfull.origin.z), Vector2i(b_gfull.origin.x + b_gfull.res.lot_size.x, b_gfull.origin.z + b_gfull.res.lot_size.z))
	_add_lights(b_gfull.res.lights, 1.1)
	_set_caption("15. Gore Contrast: Gallows (gore=full)", "Hooded figure & crimson pool strictly inside dark_anchors", c_gor)
	tiles.append(await _capture_tile(gc + Vector3(46, 24, 76), gc))

	# 16. Gore Contrast: Gibbet (gore=full) Close-Up (clear SW view showing full mast/crossbeam, cage remains & cairn drip)!
	var b_gib := _build_one(&"gibbet", 4122, &"temperate_meadow", &"", &"full")
	await _reset_scene(Color(0.24, 0.28, 0.36), Color(0.95, 0.90, 0.84), false, false, true)
	_add_volume_mesh(b_gib.vol, Vector2i(b_gib.origin.x, b_gib.origin.z), Vector2i(b_gib.origin.x + b_gib.res.lot_size.x, b_gib.origin.z + b_gib.res.lot_size.z))
	_add_lights(b_gib.res.lights, 1.2)
	_set_caption("16. Gore Contrast: Gibbet (gore=full)", "Clothed remains in iron cage + crimson cairn drip (0 outside)", c_gor)
	var gbc := Vector3(b_gib.origin.x + 46, b_gib.origin.y + 30, b_gib.origin.z + 38)
	tiles.append(await _capture_tile(gbc + Vector3(-30, 26, 98), gbc))

	_compose_sheet(tiles, 4, 4, "m5_sheet2_interiors_dark.png")
