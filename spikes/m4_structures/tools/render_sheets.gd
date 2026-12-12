extends SceneTree
## Renders the 3 M4 Structures Lite contact sheets (windowed, NOT --headless):
##   1. results/sheet1_types_exterior.png   — all 13 M4 structure types (3/4 exterior views, labeled) + 3 closeups
##   2. results/sheet2_interiors_ops.png    — cutaway interior views showing furnished rooms, stairs, slots & all 12 ops
##   3. results/sheet3_biome_signatures.png — 6 biomes x 2 signature types = 12 panels with biome palettes & lighting
##
## Run (needs a real window):
##   godot --path spikes/m4_structures --fixed-fps 30 --script res://tools/render_sheets.gd -- [sheet1] [sheet2] [sheet3]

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
	_mat.shader = load("res://shaders/m4_voxel.gdshader")
	_glow = ShaderMaterial.new()
	_glow.shader = load("res://shaders/m4_glow.gdshader")

	_setup_hud()
	_run.call_deferred()


func _setup_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 10
	root.add_child(_hud)

	var bar := ColorRect.new()
	bar.color = Color(0.07, 0.08, 0.10, 0.86)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -62
	bar.offset_bottom = 0
	_hud.add_child(bar)

	var accent := ColorRect.new()
	accent.color = Color(0.84, 0.64, 0.28, 0.95)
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
	_title_lbl.add_theme_font_size_override("font_size", 20)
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
	var want_all := not (args.has("sheet1") or args.has("sheet2") or args.has("sheet3"))
	await process_frame
	if want_all or args.has("sheet1"):
		await _render_sheet1()
	if want_all or args.has("sheet2"):
		await _render_sheet2()
	if want_all or args.has("sheet3"):
		await _render_sheet3()
	print("ALL SHEETS DONE")
	quit(0)


# ===================================================================== scene helpers

func _reset_scene(sky: Color, light_col: Color, underground := false, interior := false) -> void:
	if _scene != null:
		_scene.queue_free()
		await process_frame
	_scene = Node3D.new()
	root.add_child(_scene)

	_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.07, 0.12) if underground else sky.lerp(Color(0.65, 0.78, 0.90), 0.35)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.28, 0.38, 0.56) if underground else Color(0.96, 0.92, 0.84)
	e.ambient_light_energy = 0.42 if underground else (0.58 if interior else 0.48)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.12 if underground else 1.04
	_env.environment = e
	_scene.add_child(_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-42, 34, 0) if not interior else Vector3(-58, 28, 0)
	_sun.light_color = Color(0.55, 0.72, 0.92) if underground else light_col
	_sun.light_energy = 0.55 if underground else (1.15 if interior else 1.30)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 50.0
	_scene.add_child(_sun)

	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.near = 0.05
	_cam.far = 250.0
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
			&"COLD": l.light_color = Color(0.68, 0.88, 0.80)
			_: l.light_color = Color(1.0, 0.80, 0.48)
		l.light_energy = float(ld.get("energy", 1.3)) * boost
		l.omni_range = float(ld.get("range", 6.0))
		l.omni_attenuation = 1.15
		_scene.add_child(l)


func _set_caption(title: String, subtitle: String, accent := Color(0.84, 0.64, 0.28)) -> void:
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
	sheet.fill(Color(0.09, 0.10, 0.12))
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


func _build_one(stype: StringName, seed_val: int, biome := &"temperate_meadow", variant := &"") -> Dictionary:
	var plan := M4StructureBuilder.plan_for({type = stype, seed = seed_val, variant = variant}, {biome = biome})
	var lot: Vector3i = plan.lot_size
	var origin := Vector3i(MARGIN, PAD_Y, MARGIN)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + MARGIN * 2, lot.y + PAD_Y + 8, lot.z + MARGIN * 2))
	var res := M4StructureBuilder.build(plan, vol, origin)
	var prof := M4BiomeData.profile(biome)
	return {vol = vol, origin = origin, res = res, prof = prof}


func _exterior_camera(stype: StringName, biome: StringName, o: Vector3i, lot: Vector3i) -> Dictionary:
	var two_storey := stype in [&"granary", &"watermill", &"trading_post", &"tavern"]
	var base_dist := maxf(float(lot.x), float(lot.z))
	var center := Vector3(o.x + lot.x * 0.5, o.y + 24.0, o.z + lot.z * 0.5)
	var dist := base_dist * 1.14
	var eye := center + Vector3(dist * 0.66, dist * 0.44, dist * 0.80)

	if two_storey:
		center = Vector3(o.x + lot.x * 0.5, o.y + 48.0, o.z + lot.z * 0.5)
		dist = base_dist * 1.54
		if stype == &"watermill":
			eye = center + Vector3(dist * 0.84, dist * 0.36, dist * 0.72)  # showcase east waterwheel + full roof!
		else:
			eye = center + Vector3(dist * 0.66, dist * 0.38, dist * 0.82)
	elif stype == &"chapel":
		center = Vector3(o.x + lot.x * 0.5, o.y + 34.0, o.z + lot.z * 0.5)
		dist = base_dist * 1.32
		eye = center + Vector3(dist * 0.66, dist * 0.42, dist * 0.80)
	elif stype == &"mine_head":
		center = Vector3(o.x + lot.x * 0.48, o.y + (22.0 if biome == &"underdeep" else 28.0), o.z + lot.z * 0.50)
		dist = base_dist * 1.18
		eye = center + Vector3(-dist * 0.74, dist * 0.42, dist * 0.78)  # SW 3/4 puts tall headframe + ore cart in front!
	elif stype == &"fishery":
		center = Vector3(o.x + lot.x * 0.52, o.y + 20.0, o.z + lot.z * 0.45)
		dist = base_dist * 1.24
		eye = center + Vector3(dist * 0.72, dist * 0.46, -dist * 0.82)  # showcase skiff, water, net rack & boathouse!
	elif stype == &"grove_sanctuary":
		center = Vector3(o.x + lot.x * 0.5, o.y + 24.0, o.z + lot.z * 0.5)
		dist = base_dist * 1.20
		eye = center + Vector3(-dist * 0.52, dist * 0.48, dist * 0.84)  # clear sightline into carved posts & altar!
	elif stype == &"bridge":
		center = Vector3(o.x + lot.x * 0.5, o.y + 14.0, o.z + lot.z * 0.5)
		dist = base_dist * 1.04
		eye = center + Vector3(dist * 0.82, dist * 0.34, dist * 0.62)
	elif stype == &"sawmill" and biome == &"pine_upland":
		eye = center + Vector3(dist * 0.84, dist * 0.42, dist * 0.72)  # showcase overshot waterwheel!
	return {eye = eye, center = center}


# ===================================================================== Sheet 1: All 13 Exterior 3/4 Views

func _render_sheet1() -> void:
	print("Rendering Sheet 1: 13 M4 Structure Types (Exteriors)...")
	var tiles: Array[Image] = []
	var labels := {
		&"granary": ["1. Granary (Tithe)", "2F loading door, hoist beam, vents, bins"],
		&"watermill": ["2. Watermill (Mill)", "2F mill + east waterwheel & mill-race"],
		&"smithy": ["3. Smithy", "Open forge bay, stone chimney, iron sign"],
		&"market_cross": ["4. Market Cross Square", "Stepped cross, price board, 2 stalls"],
		&"trading_post": ["5. Trading Post (Store)", "2F jettied shopfront, guild sign, porch"],
		&"tavern": ["6. Tavern (Inn)", "2F jettied taproom + 2 rented upstairs rooms"],
		&"chapel": ["7. Chapel", "Stone nave, arched stained glass, bell-cote"],
		&"grove_sanctuary": ["8. Grove Sanctuary", "Open-air ring, 3 carved posts, keeper hearth"],
		&"charcoal_camp": ["9. Charcoal Camp", "Smoldering clamp mound + timber burner hut"],
		&"sawmill": ["10. Sawmill (Sawpit)", "Open-bay timber mill, sash-saw gantry, logs"],
		&"fishery": ["11. Fishery", "Stilt pier, boathouse, net rack, moored skiff"],
		&"mine_head": ["12. Mine Head", "Tall A-frame headframe, ore cart, assay house"],
		&"bridge": ["13. Stone Arch Bridge", "Voussoir arch, cobbled deck, stream, lantern"],
	}

	for i in M4StructureBuilder.ALL_TYPES.size():
		var stype := M4StructureBuilder.ALL_TYPES[i]
		var b := _build_one(stype, 1000 + i * 17, &"temperate_meadow")
		var prof: Dictionary = b.prof
		await _reset_scene(prof.sky_tint, prof.light_tint, false, false)
		var o: Vector3i = b.origin
		var lot: Vector3i = b.res.lot_size
		_add_volume_mesh(b.vol, Vector2i(o.x, o.z), Vector2i(o.x + lot.x, o.z + lot.z))
		_add_lights(b.res.lights, 0.9)
		var cap: Array = labels[stype]
		_set_caption(cap[0], cap[1])
		var cam := _exterior_camera(stype, &"temperate_meadow", o, lot)
		tiles.append(await _capture_tile(cam.eye, cam.center))

	# 3 Bonus hero detail angles to complete the 4x4 grid cleanly!
	# 14. Watermill East Waterwheel Close-Up
	var b_wm := _build_one(&"watermill", 1017, &"temperate_meadow")
	await _reset_scene(b_wm.prof.sky_tint, b_wm.prof.light_tint, false, false)
	_add_volume_mesh(b_wm.vol, Vector2i(b_wm.origin.x, b_wm.origin.z), Vector2i(b_wm.origin.x + b_wm.res.lot_size.x, b_wm.origin.z + b_wm.res.lot_size.z))
	_add_lights(b_wm.res.lights, 1.0)
	_set_caption("Detail: Watermill Wheel", "East gable spoked waterwheel + stone mill-race", Color(0.35, 0.68, 0.84))
	var wm_c := Vector3(b_wm.origin.x + 100, b_wm.origin.y + 24, b_wm.origin.z + 44)
	tiles.append(await _capture_tile(wm_c + Vector3(62, 24, 52), wm_c))

	# 15. Tavern West-South Hero Angle
	var b_tv := _build_one(&"tavern", 1085, &"temperate_meadow")
	await _reset_scene(b_tv.prof.sky_tint, b_tv.prof.light_tint, false, false)
	_add_volume_mesh(b_tv.vol, Vector2i(b_tv.origin.x, b_tv.origin.z), Vector2i(b_tv.origin.x + b_tv.res.lot_size.x, b_tv.origin.z + b_tv.res.lot_size.z))
	_add_lights(b_tv.res.lights, 1.0)
	_set_caption("Detail: Tavern Facade", "Gabled porch, painted sign, jetty, twin-pot chimney", Color(0.35, 0.68, 0.84))
	var tv_c := Vector3(b_tv.origin.x + 62, b_tv.origin.y + 38, b_tv.origin.z + 64)
	tiles.append(await _capture_tile(tv_c + Vector3(-68, 30, 96), tv_c))

	# 16. Market Cross + Price Board Street View
	var b_mc := _build_one(&"market_cross", 1051, &"temperate_meadow")
	await _reset_scene(b_mc.prof.sky_tint, b_mc.prof.light_tint, false, false)
	_add_volume_mesh(b_mc.vol, Vector2i(b_mc.origin.x, b_mc.origin.z), Vector2i(b_mc.origin.x + b_mc.res.lot_size.x, b_mc.origin.z + b_mc.res.lot_size.z))
	_add_lights(b_mc.res.lights, 1.0)
	_set_caption("Detail: Market & Price Board", "Hooded P3 price board + stepped market cross", Color(0.35, 0.68, 0.84))
	var mc_c := Vector3(b_mc.origin.x + 48, b_mc.origin.y + 24, b_mc.origin.z + 60)
	tiles.append(await _capture_tile(mc_c + Vector3(-48, 28, 72), mc_c))

	_compose_sheet(tiles, 4, 4, "sheet1_types_exterior.png")


# ===================================================================== Sheet 2: Cutaway Interiors & All 12 Ops

func _cutaway_tile(stype: StringName, seed_val: int, cut_y_rel: int, title: String, sub: String,
		cam_off: Vector3, target_off: Vector3, biome := &"temperate_meadow", cut_below_rel := -999,
		cut_x_min_rel := -999, south_drop_z_rel := -1) -> Image:
	var b := _build_one(stype, seed_val, biome)
	var vol: VoxelVolume = b.vol
	var o: Vector3i = b.origin
	var lot: Vector3i = b.res.lot_size
	var sz := vol.get_size()
	if cut_y_rel > 0:
		var cx0 := o.x + cut_x_min_rel if cut_x_min_rel > -100 else 0
		vol.fill_box(Vector3i(cx0, o.y + cut_y_rel, 0), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
	if south_drop_z_rel >= 0:
		vol.fill_box(Vector3i(0, o.y + 15, o.z + south_drop_z_rel), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
	if cut_below_rel > -100:
		vol.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, o.y + cut_below_rel, sz.z - 1), 0)
	await _reset_scene(Color(0.24, 0.27, 0.34), Color(1.0, 0.94, 0.84), false, true)
	_add_volume_mesh(vol, Vector2i(o.x, o.z), Vector2i(o.x + lot.x, o.z + lot.z))
	_add_lights(b.res.lights, 1.25)
	_set_caption(title, sub, Color(0.86, 0.56, 0.24))
	var ctr := Vector3(o.x + lot.x * 0.5, o.y + 12.0, o.z + lot.z * 0.5) + target_off
	return await _capture_tile(ctr + cam_off, ctr)


func _ops_studio_tile(op_list: Array, title: String, sub: String, cam_off: Vector3, target_ctr := Vector3(72, 24, 66)) -> Image:
	var prof := M4BiomeData.profile(&"temperate_meadow")
	var pal: VoxelPalette = prof.palette
	var vol := VoxelVolume.new()
	vol.create(Vector3i(144, 96, 128))
	pal.apply_to(vol)
	# Warm workshop stone floor pad
	for z in range(8, 120):
		for x in range(8, 136):
			for y in range(0, 14):
				vol.set_voxel(x, y, z, Masonry.ashlar(pal, x, y, z, &"ashlar") if y == 13 else pal.groups[&"stone"][0])
	var lights: Array = []
	for spec: Dictionary in op_list:
		var opts: Dictionary = spec.get("opts", {}).duplicate(true)
		opts["materials"] = prof.materials
		opts["seed"] = 77
		var r := M4Ops.place(spec.op, vol, pal, spec.pos, opts)
		if r.has("anchors"):
			if r.anchors.has(&"light"):
				lights.append({pos = Vector3(r.anchors.light.pos), kind = r.anchors.light.kind, energy = 1.6, range = 6.0})
			elif r.anchors.has(&"lamp"):
				lights.append({pos = Vector3(r.anchors.lamp), kind = &"LAMP", energy = 1.2, range = 5.0})
	await _reset_scene(Color(0.28, 0.34, 0.44), Color(1.0, 0.94, 0.84), false, false)
	_add_volume_mesh(vol, Vector2i(8, 8), Vector2i(136, 120))
	_add_lights(lights, 1.2)
	_set_caption(title, sub, Color(0.45, 0.78, 0.42))
	return await _capture_tile(target_ctr + cam_off, target_ctr)


func _render_sheet2() -> void:
	print("Rendering Sheet 2: Cutaway Interiors & All 12 Ops...")
	var tiles: Array[Image] = []

	# 1. Granary 1F cutaway (stepped 16-vox stair clearly open!)
	tiles.append(await _cutaway_tile(&"granary", 2000, 34,
			"1. Granary 1F Cutaway", "Grain bins, counting desk, 16-vox stair, sacks",
			Vector3(44, 62, 62), Vector3(0, 0, -4)))
	# 2. Watermill 1F cutaway
	tiles.append(await _cutaway_tile(&"watermill", 2013, 34,
			"2. Watermill 1F Cutaway", "Op: millstones + waterwheel, hearth, 16-vox stair",
			Vector3(58, 66, 70), Vector3(6, 0, -4)))
	# 3. Smithy 1F cutaway (lower south front sill to reveal full anvil + forge!)
	tiles.append(await _cutaway_tile(&"smithy", 2026, 32,
			"3. Smithy Cutaway", "Ops: forge_hearth + anvil, quench barrel, armour",
			Vector3(34, 54, 60), Vector3(0, 0, -4), &"temperate_meadow", -999, -999, 64))
	# 4. Trading Post 1F cutaway
	tiles.append(await _cutaway_tile(&"trading_post", 2052, 34,
			"4. Trading Post 1F Cutaway", "Shop counter, scales/ledger, shelves, 16-vox stair",
			Vector3(38, 58, 62), Vector3(0, 0, -4)))
	# 5. Tavern 1F Taproom cutaway
	tiles.append(await _cutaway_tile(&"tavern", 2065, 34,
			"5. Tavern 1F Taproom", "Bar + kegs, hearth + cat, tables, Chronicle book, stair",
			Vector3(46, 66, 72), Vector3(0, 0, -4)))
	# 6. Tavern 2F Rented Guest Rooms cutaway!
	tiles.append(await _cutaway_tile(&"tavern", 2065, 72,
			"6. Tavern 2F Rented Rooms", "Stair balustrade + 2 partitioned sleep rooms & beds",
			Vector3(42, 74, 68), Vector3(0, 36, -4), &"temperate_meadow", 44))
	# 7. Chapel 1F cutaway
	tiles.append(await _cutaway_tile(&"chapel", 2078, 36,
			"7. Chapel Interior", "Nave pews, red aisle, sanctuary altar, priest desk",
			Vector3(42, 60, 62), Vector3(0, 0, -4)))
	# 8. Grove Sanctuary interior close-up
	tiles.append(await _cutaway_tile(&"grove_sanctuary", 2091, 46,
			"8. Grove Sanctuary", "Op: 3 carved_posts, mossy altar, keeper fire ring",
			Vector3(46, 52, 60), Vector3(0, 2, 2)))
	# 9. Market Cross & Price Board close-up
	tiles.append(await _cutaway_tile(&"market_cross", 2039, 64,
			"9. Market Cross & Stalls", "Ops: market_cross + price_board, 2 stocked stalls",
			Vector3(48, 56, 68), Vector3(0, 6, 4)))
	# 10. Charcoal Camp cutaway (lower cut reveals burner bed, stool & axe!)
	tiles.append(await _cutaway_tile(&"charcoal_camp", 2104, 24,
			"10. Charcoal Camp Cutaway", "Op: charcoal_clamp + burner hut bed & chopping axe",
			Vector3(42, 54, 60), Vector3(4, 0, -2)))
	# 11. Sawmill cutaway (low cut + centered angle reveals entire saw_frame & split log!)
	tiles.append(await _cutaway_tile(&"sawmill", 2117, 26,
			"11. Sawmill Cutaway", "Op: saw_frame (split log, blade, sawdust) + bench",
			Vector3(24, 52, 64), Vector3(-6, 0, -4), &"temperate_meadow", -999, -999, 68))
	# 12. Fishery cutaway
	tiles.append(await _cutaway_tile(&"fishery", 2130, 34,
			"12. Fishery Cutaway", "Op: net_rack, boathouse smoke-hearth, moored skiff",
			Vector3(54, 58, 68), Vector3(4, 2, -4)))
	# 13. Mine Head & Assay: keep tall west headframe UNCUT (lx < 58), slice ONLY east assay house roof + west eave!
	tiles.append(await _cutaway_tile(&"mine_head", 2143, 28,
			"13. Mine Head & Assay", "Op: headframe + ore cart + assay house scales/bunk",
			Vector3(-56, 58, 76), Vector3(4, 10, -2), &"temperate_meadow", -999, 58))
	# 14. Bridge arch & approach cutaway
	tiles.append(await _cutaway_tile(&"bridge", 2156, 46,
			"14. Stone Arch Bridge", "Op: stone_arch_bridge voussoirs, stream & parapets",
			Vector3(64, 36, 52), Vector3(0, 0, 0)))

	# 15 & 16: Dedicated 12-Ops Studio Closeups!
	tiles.append(await _ops_studio_tile([
		{op = &"forge_hearth", pos = Vector3i(42, 14, 42), opts = {hood_top = 34}},
		{op = &"anvil", pos = Vector3i(42, 14, 66), opts = {hot = true}},
		{op = &"millstones", pos = Vector3i(76, 14, 64)},
		{op = &"waterwheel", pos = Vector3i(104, 14, 54), opts = {radius = 18, width = 7, standalone = true, facing = Vector3i(1, 0, 0)}},
	], "15. Ops Studio A (Forge & Mill)", "forge_hearth | anvil | millstones | waterwheel", Vector3(38, 48, 86)))

	tiles.append(await _ops_studio_tile([
		{op = &"price_board", pos = Vector3i(28, 14, 62)},
		{op = &"carved_post", pos = Vector3i(52, 14, 52), opts = {height = 36}},
		{op = &"saw_frame", pos = Vector3i(76, 14, 66)},
		{op = &"net_rack", pos = Vector3i(104, 14, 62), opts = {half_w = 10, height = 24}},
	], "16. Ops Studio B (Civic & Craft)", "price_board | carved_post | saw_frame | net_rack", Vector3(16, 48, 96), Vector3(68, 24, 62)))

	_compose_sheet(tiles, 4, 4, "sheet2_interiors_ops.png")


# ===================================================================== Sheet 3: 6 Biomes x 2 Signatures = 12 Panels

func _render_sheet3() -> void:
	print("Rendering Sheet 3: 6 M4 Biomes x 2 Signature Types (12 panels)...")
	var tiles: Array[Image] = []
	var biome_accents := {
		&"temperate_meadow": Color(0.54, 0.78, 0.30),
		&"mixed_forest": Color(0.76, 0.56, 0.24),
		&"pine_upland": Color(0.42, 0.64, 0.72),
		&"lakeland": Color(0.32, 0.68, 0.88),
		&"deepwood": Color(0.28, 0.78, 0.48),
		&"underdeep": Color(0.22, 0.86, 0.74),
	}

	var idx := 0
	for biome: StringName in M4BiomeData.M4_BIOMES:
		var sigs: Array = M4BiomeData.BIOME_SIGNATURES[biome]
		for si in mini(2, sigs.size()):
			var sdef: Dictionary = sigs[si]
			var b := _build_one(sdef.type, 4000 + idx * 37, biome, sdef.variant)
			var prof: Dictionary = b.prof
			var is_under: bool = prof.is_underground
			await _reset_scene(prof.sky_tint, prof.light_tint, is_under, false)
			var o: Vector3i = b.origin
			var lot: Vector3i = b.res.lot_size
			_add_volume_mesh(b.vol, Vector2i(o.x, o.z), Vector2i(o.x + lot.x, o.z + lot.z))
			_add_lights(b.res.lights, 1.5 if is_under else 0.95)
			var bname: String = prof.biome_name
			var vlabel := "%s (%s)" % [String(sdef.type).capitalize(), String(sdef.variant)] if sdef.variant != &"" else String(sdef.type).capitalize()
			_set_caption("%s — %s" % [bname, vlabel],
					"culture=%s | wall=%s | roof=%s" % [prof.culture, prof.wall_mode, prof.roof_style],
					biome_accents.get(biome, Color(0.8, 0.6, 0.3)))
			var cam := _exterior_camera(sdef.type, biome, o, lot)
			tiles.append(await _capture_tile(cam.eye, cam.center))
			idx += 1

	_compose_sheet(tiles, 4, 3, "sheet3_biome_signatures.png")
