extends SceneTree
## Renders the 3 M4 Structures Lite contact sheets (windowed Forward+, NOT --headless):
##   1. results/sheet1_types_exterior.png   — all 13 M4 structure types (3/4 exterior views, labeled) + 3 hero details
##   2. results/sheet2_interiors_ops.png    — clean cutaway interiors (auto-pruned, low front sills) & all 12 ops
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

func _reset_scene(sky: Color, light_col: Color, underground := false, interior := false, daylight_mult := 1.0) -> void:
	if _scene != null:
		_scene.queue_free()
		await process_frame
	_scene = Node3D.new()
	root.add_child(_scene)

	var twilight := (not underground) and (not interior) and daylight_mult < 0.6
	_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	if underground:
		e.background_color = Color(0.05, 0.07, 0.12)
	elif twilight:
		# Deepwood green canopy twilight at noon (deepwood.json: green_twilight, daylight 40%)
		e.background_color = sky.lerp(Color(0.11, 0.20, 0.16), 0.35)
	else:
		e.background_color = sky.lerp(Color(0.65, 0.78, 0.90), 0.35)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	if underground:
		e.ambient_light_color = Color(0.28, 0.38, 0.56)
		e.ambient_light_energy = 0.42
	elif twilight:
		e.ambient_light_color = Color(0.54, 0.76, 0.58)
		e.ambient_light_energy = 0.42
	else:
		e.ambient_light_color = Color(0.96, 0.92, 0.84)
		e.ambient_light_energy = 0.58 if interior else 0.48
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.12 if underground else (1.06 if twilight else 1.04)
	_env.environment = e
	_scene.add_child(_env)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-42, 34, 0) if not interior else Vector3(-58, 28, 0)
	_sun.light_color = Color(0.55, 0.72, 0.92) if underground else light_col
	if underground:
		_sun.light_energy = 0.55
	elif twilight:
		_sun.light_energy = 0.65
	else:
		_sun.light_energy = 1.15 if interior else 1.30
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 55.0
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


## Strips any severed floating voxel fragments created by horizontal/vertical cutaway slicing (e.g. sliced rafter
## tips or severed hanging lantern cages) via a 6-connected BFS seeded from the slice's floor/base plane!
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


func _exterior_camera(stype: StringName, biome: StringName, o: Vector3i, lot: Vector3i) -> Dictionary:
	var two_storey := stype in [&"granary", &"watermill", &"trading_post", &"tavern"]
	var base_dist := maxf(float(lot.x), float(lot.z))
	var center := Vector3(o.x + lot.x * 0.5, o.y + 26.0, o.z + lot.z * 0.5)
	var dist := base_dist * 1.18
	var eye := center + Vector3(dist * 0.66, dist * 0.44, dist * 0.80)

	if two_storey:
		center = Vector3(o.x + lot.x * 0.48, o.y + 56.0, o.z + lot.z * 0.48)
		dist = base_dist * 1.66
		if stype == &"watermill":
			eye = center + Vector3(dist * 0.82, dist * 0.36, dist * 0.76)  # full roof, chimney & east wheel + open mill-race!
		elif stype == &"tavern":
			center = Vector3(o.x + lot.x * 0.48, o.y + 62.0, o.z + lot.z * 0.48)
			dist = base_dist * 1.68
			eye = center + Vector3(-dist * 0.64, dist * 0.38, dist * 0.84)  # SW 3/4 showcases twin-pot chimney, porch, dormers & sign!
		else:
			eye = center + Vector3(dist * 0.66, dist * 0.38, dist * 0.82)
	elif stype == &"smithy":
		center = Vector3(o.x + lot.x * 0.5, o.y + 34.0, o.z + lot.z * 0.5)
		dist = base_dist * 1.32
		eye = center + Vector3(dist * 0.66, dist * 0.42, dist * 0.82)  # full forge flue + clean east wall + sign!
	elif stype == &"chapel":
		center = Vector3(o.x + lot.x * 0.48, o.y + 44.0, o.z + lot.z * 0.48)
		dist = base_dist * 1.48
		eye = center + Vector3(dist * 0.64, dist * 0.40, dist * 0.84)  # full bell-cote + stone cross + visible arches!
	elif stype == &"mine_head":
		center = Vector3(o.x + lot.x * 0.48, o.y + (24.0 if biome == &"underdeep" else 30.0), o.z + lot.z * 0.50)
		dist = base_dist * 1.22
		eye = center + Vector3(-dist * 0.74, dist * 0.42, dist * 0.78)
	elif stype == &"fishery":
		center = Vector3(o.x + lot.x * 0.52, o.y + 22.0, o.z + lot.z * 0.46)
		dist = base_dist * 1.28
		eye = center + Vector3(dist * 0.72, dist * 0.44, -dist * 0.82)
	elif stype == &"grove_sanctuary":
		center = Vector3(o.x + lot.x * 0.5, o.y + (30.0 if biome == &"deepwood" else 26.0), o.z + lot.z * 0.5)
		dist = base_dist * (1.36 if biome == &"deepwood" else 1.24)
		eye = center + Vector3(-dist * 0.54, dist * 0.46, dist * 0.84)
	elif stype == &"charcoal_camp":
		center = Vector3(o.x + lot.x * 0.5, o.y + 34.0, o.z + lot.z * 0.5)
		dist = base_dist * 1.44
		eye = center + Vector3(dist * 0.66, dist * 0.42, dist * 0.82)
	elif stype == &"bridge":
		center = Vector3(o.x + lot.x * 0.5, o.y + 15.0, o.z + lot.z * 0.5)
		dist = base_dist * 1.08
		eye = center + Vector3(dist * 0.82, dist * 0.34, dist * 0.62)
	elif stype == &"sawmill" and biome == &"pine_upland":
		center = Vector3(o.x + lot.x * 0.5, o.y + 30.0, o.z + lot.z * 0.5)
		dist = base_dist * 1.24
		eye = center + Vector3(dist * 0.84, dist * 0.42, dist * 0.72)
	return {eye = eye, center = center}


# ===================================================================== Sheet 1: All 13 Exterior 3/4 Views

func _render_sheet1() -> void:
	print("Rendering Sheet 1: 13 M4 Structure Types (Exteriors)...")
	var tiles: Array[Image] = []
	var labels := {
		&"granary": ["1. Granary (Tithe)", "2F timber loading door, hoist beam, vents, bins"],
		&"watermill": ["2. Watermill (Mill)", "Dormer roof, gabled porch, east waterwheel & open mill-race"],
		&"smithy": ["3. Smithy", "Open forge bay, brick flue chimney, iron sign"],
		&"market_cross": ["4. Market Cross Square", "Stepped cross, hooded price board, 2 stocked stalls"],
		&"trading_post": ["5. Trading Post (Store)", "Close-studded jetty, twin dormers, shop awning & sign"],
		&"tavern": ["6. Tavern (Inn)", "Jettied 6-bay inn, twin dormers, twin-pot chimney, porch"],
		&"chapel": ["7. Chapel", "Stone nave, arched stained glass, bell-cote & cross"],
		&"grove_sanctuary": ["8. Grove Sanctuary", "Open-air ring, 3 carved posts, mossy altar, keeper hearth"],
		&"charcoal_camp": ["9. Charcoal Camp", "Smoldering clamp mound + 3x3 timber burner hut"],
		&"sawmill": ["10. Sawmill (Sawpit)", "Open-bay timber mill, unified timber stairs, saw gantry"],
		&"fishery": ["11. Fishery", "Stilt boathouse over open water, pier, net rack, skiff"],
		&"mine_head": ["12. Mine Head", "Tall A-frame headframe, ore cart, assay house"],
		&"bridge": ["13. Stone Arch Bridge", "Voussoir arch, cobbled deck, stream, tall lantern"],
	}

	for i in M4StructureBuilder.ALL_TYPES.size():
		var stype := M4StructureBuilder.ALL_TYPES[i]
		var b := _build_one(stype, 1000 + i * 17, &"temperate_meadow")
		var prof: Dictionary = b.prof
		await _reset_scene(prof.sky_tint, prof.light_tint, false, false, float(prof.daylight_mult))
		var o: Vector3i = b.origin
		var lot: Vector3i = b.res.lot_size
		_add_volume_mesh(b.vol, Vector2i(o.x, o.z), Vector2i(o.x + lot.x, o.z + lot.z))
		_add_lights(b.res.lights, 0.9)
		var cap: Array = labels[stype]
		_set_caption(cap[0], cap[1])
		var cam := _exterior_camera(stype, &"temperate_meadow", o, lot)
		tiles.append(await _capture_tile(cam.eye, cam.center))

	# 14. Watermill East Waterwheel & Open Mill-Race Close-Up
	var b_wm := _build_one(&"watermill", 1017, &"temperate_meadow")
	await _reset_scene(b_wm.prof.sky_tint, b_wm.prof.light_tint, false, false)
	_add_volume_mesh(b_wm.vol, Vector2i(b_wm.origin.x, b_wm.origin.z), Vector2i(b_wm.origin.x + b_wm.res.lot_size.x, b_wm.origin.z + b_wm.res.lot_size.z))
	_add_lights(b_wm.res.lights, 1.0)
	_set_caption("Detail: Watermill Wheel", "East gable spoked waterwheel + open water mill-race", Color(0.35, 0.68, 0.84))
	var wm_c := Vector3(b_wm.origin.x + 102, b_wm.origin.y + 18, b_wm.origin.z + 48)
	tiles.append(await _capture_tile(wm_c + Vector3(58, 30, 52), wm_c))

	# 15. Tavern West-South Hero Angle (uncropped twin-pot chimney, dormers, porch & clear sign!)
	var b_tv := _build_one(&"tavern", 1085, &"temperate_meadow")
	await _reset_scene(b_tv.prof.sky_tint, b_tv.prof.light_tint, false, false)
	_add_volume_mesh(b_tv.vol, Vector2i(b_tv.origin.x, b_tv.origin.z), Vector2i(b_tv.origin.x + b_tv.res.lot_size.x, b_tv.origin.z + b_tv.res.lot_size.z))
	_add_lights(b_tv.res.lights, 1.0)
	_set_caption("Detail: Tavern Facade", "Gabled porch, painted sign, jetty, dormers, twin-pot chimney", Color(0.35, 0.68, 0.84))
	var tv_c := Vector3(b_tv.origin.x + 56, b_tv.origin.y + 70, b_tv.origin.z + 56)
	tiles.append(await _capture_tile(tv_c + Vector3(-128, 48, 162), tv_c))

	# 16. Market Cross + Price Board Street View (full uncropped price board cleanly above HUD bar!)
	var b_mc := _build_one(&"market_cross", 1051, &"temperate_meadow")
	await _reset_scene(b_mc.prof.sky_tint, b_mc.prof.light_tint, false, false)
	_add_volume_mesh(b_mc.vol, Vector2i(b_mc.origin.x, b_mc.origin.z), Vector2i(b_mc.origin.x + b_mc.res.lot_size.x, b_mc.origin.z + b_mc.res.lot_size.z))
	_add_lights(b_mc.res.lights, 1.0)
	_set_caption("Detail: Market & Price Board", "Hooded P3 price board (4 goods rows) + stepped cross", Color(0.35, 0.68, 0.84))
	var mc_c := Vector3(b_mc.origin.x + 48, b_mc.origin.y + 28, b_mc.origin.z + 66)
	tiles.append(await _capture_tile(mc_c + Vector3(-38, 26, 94), mc_c))

	_compose_sheet(tiles, 4, 4, "sheet1_types_exterior.png")


# ===================================================================== Sheet 2: Cutaway Interiors & All 12 Ops

func _cutaway_tile(stype: StringName, seed_val: int, cut_y_rel: int, title: String, sub: String,
		cam_off: Vector3, target_off: Vector3, biome := &"temperate_meadow", cut_below_rel := -999,
		cut_x_min_rel := -999, south_drop_z_rel := -1, south_drop_y_rel := 14, south_drop_x_max_rel := 9999) -> Image:
	var b := _build_one(stype, seed_val, biome)
	var vol: VoxelVolume = b.vol
	var o: Vector3i = b.origin
	var lot: Vector3i = b.res.lot_size
	var sz := vol.get_size()
	if cut_y_rel > 0:
		var cx0 := o.x + cut_x_min_rel if cut_x_min_rel > -100 else 0
		vol.fill_box(Vector3i(cx0, o.y + cut_y_rel, 0), Vector3i(sz.x - 1, sz.y - 1, sz.z - 1), 0)
	if south_drop_z_rel >= 0:
		var sx1 := mini(sz.x - 1, o.x + south_drop_x_max_rel)
		vol.fill_box(Vector3i(0, o.y + south_drop_y_rel, o.z + south_drop_z_rel), Vector3i(sx1, sz.y - 1, sz.z - 1), 0)
	if cut_below_rel > -100:
		vol.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, o.y + cut_below_rel, sz.z - 1), 0)
	# Automatically strip any severed floating rafter tips or dangling sliced-off lantern fragments!
	var prune_base := (o.y + cut_below_rel + 2) if cut_below_rel > -100 else (o.y - 1)
	_prune_cutaway_floaters(vol, o, lot, prune_base)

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

	# 1. Granary 1F cutaway (low front sill reveals counting desk, grain bins, sacks & open-balustrade stair!)
	tiles.append(await _cutaway_tile(&"granary", 2000, 34,
			"1. Granary 1F Cutaway", "Grain bins, counting desk/scales, open stair, sacks",
			Vector3(40, 62, 62), Vector3(0, 0, -4), &"temperate_meadow", -999, -999, 64))
	# 2. Watermill 1F cutaway (reveals millstones + pit-wheel gearing + tally bench + open water mill-race!)
	tiles.append(await _cutaway_tile(&"watermill", 2013, 34,
			"2. Watermill 1F Cutaway", "Op: millstones + pit-wheel shaft + waterwheel & race",
			Vector3(56, 66, 70), Vector3(6, 0, -4), &"temperate_meadow", -999, -999, 64))
	# 3. Smithy cutaway (human-scale anvil + forge_hearth + wall shield + armour)
	tiles.append(await _cutaway_tile(&"smithy", 2026, 32,
			"3. Smithy Cutaway", "Ops: forge_hearth + human-scale anvil, quench, armour",
			Vector3(34, 54, 60), Vector3(0, 0, -4), &"temperate_meadow", -999, -999, 68))
	# 4. Trading Post 1F cutaway (reveals shop counter, scales/ledger, shelves, hearth & open stair!)
	tiles.append(await _cutaway_tile(&"trading_post", 2052, 34,
			"4. Trading Post 1F Cutaway", "Shop counter, scales/ledger, shelves, open stair",
			Vector3(38, 58, 62), Vector3(0, 0, -4), &"temperate_meadow", -999, -999, 64))
	# 5. Tavern 1F Taproom (low front sill reveals 2 tables, Chronicle lectern, bar/shelves, NE kitchen & clear stair!)
	tiles.append(await _cutaway_tile(&"tavern", 2065, 34,
			"5. Tavern 1F Taproom", "2 tables, bar+shelves, NE kitchen, Chronicle book, open stair",
			Vector3(44, 66, 72), Vector3(0, 0, -4), &"temperate_meadow", -999, -999, 78))
	# 6. Tavern 2F Rented Guest Rooms (low front sill reveals quilts, nightstand candle, washstand, banners!)
	tiles.append(await _cutaway_tile(&"tavern", 2065, 74,
			"6. Tavern 2F Rented Rooms", "2 partitioned guest rooms, quilts, nightstand, banners",
			Vector3(42, 74, 68), Vector3(0, 36, -4), &"temperate_meadow", 44, -999, 82, 54))
	# 7. Chapel 1F cutaway (low front sill reveals ALL 4 symmetric pews, crimson aisle runner, pulpit, font, altar!)
	tiles.append(await _cutaway_tile(&"chapel", 2078, 36,
			"7. Chapel Interior", "4 symmetric pews, crimson aisle, pulpit, font, altar",
			Vector3(40, 62, 62), Vector3(0, 0, -4), &"temperate_meadow", -999, -999, 68))
	# 8. Grove Sanctuary interior close-up (zero cantilevered bottles, non-swaying cloth ribbons!)
	tiles.append(await _cutaway_tile(&"grove_sanctuary", 2091, 46,
			"8. Grove Sanctuary", "Op: 3 carved_posts, mossy altar, herb table, fire ring",
			Vector3(46, 52, 60), Vector3(0, 2, 2)))
	# 9. Market Cross & Price Board close-up
	tiles.append(await _cutaway_tile(&"market_cross", 2039, 68,
			"9. Market Cross & Stalls", "Ops: market_cross + price_board, 2 stocked stalls",
			Vector3(48, 56, 68), Vector3(0, 6, 4)))
	# 10. Charcoal Camp cutaway (3x3 burner hut with west hearth + NE bed + smoldering charcoal clamp!)
	tiles.append(await _cutaway_tile(&"charcoal_camp", 2104, 28,
			"10. Charcoal Camp Cutaway", "Op: charcoal_clamp + 3x3 hut hearth, bed & chopping axe",
			Vector3(42, 56, 62), Vector3(4, 0, -2), &"temperate_meadow", -999, -999, 64, 14, 60))
	# 11. Sawmill cutaway (unobstructed gleaming iron saw blade + unified timber stairs + stacked planks!)
	tiles.append(await _cutaway_tile(&"sawmill", 2117, 36,
			"11. Sawmill Cutaway", "Op: saw_frame (exposed iron blade) + indoor plank stack",
			Vector3(28, 56, 68), Vector3(-6, 4, -4), &"temperate_meadow", -999, -999, 64))
	# 12. Fishery cutaway (auto-pruned zero floating rafters + low boathouse front sill!)
	tiles.append(await _cutaway_tile(&"fishery", 2130, 32,
			"12. Fishery Cutaway", "Op: net_rack, boathouse smoke-hearth, stilt pier, skiff",
			Vector3(54, 58, 68), Vector3(4, 2, -4), &"temperate_meadow", -999, -999, 70, 12, 64))
	# 13. Mine Head & Assay (keep west headframe UNCUT lx < 60, slice assay house cleanly!)
	tiles.append(await _cutaway_tile(&"mine_head", 2143, 28,
			"13. Mine Head & Assay", "Op: headframe + flush rails/cart + assay house",
			Vector3(-56, 58, 76), Vector3(4, 10, -2), &"temperate_meadow", -999, 60))
	# 14. Bridge arch & approach cutaway
	tiles.append(await _cutaway_tile(&"bridge", 2156, 52,
			"14. Stone Arch Bridge", "Op: stone_arch_bridge voussoirs, stream & H4 lantern",
			Vector3(64, 36, 52), Vector3(0, 0, 0)))

	# 15 & 16: Dedicated 12-Ops Studio Closeups!
	tiles.append(await _ops_studio_tile([
		{op = &"forge_hearth", pos = Vector3i(42, 14, 42), opts = {hood_top = 34}},
		{op = &"anvil", pos = Vector3i(42, 14, 66), opts = {hot = true}},
		{op = &"millstones", pos = Vector3i(76, 14, 64)},
		{op = &"waterwheel", pos = Vector3i(104, 14, 54), opts = {radius = 18, width = 7, standalone = true, facing = Vector3i(1, 0, 0)}},
	], "15. Ops Studio A (Forge & Mill)", "forge_hearth | anvil (12-vox) | millstones | waterwheel (open race)", Vector3(38, 48, 86)))

	tiles.append(await _ops_studio_tile([
		{op = &"price_board", pos = Vector3i(28, 14, 62)},
		{op = &"carved_post", pos = Vector3i(52, 14, 52), opts = {height = 36}},
		{op = &"saw_frame", pos = Vector3i(76, 14, 66)},
		{op = &"net_rack", pos = Vector3i(104, 14, 62), opts = {half_w = 10, height = 24}},
	], "16. Ops Studio B (Civic & Craft)", "price_board | carved_post (cloth) | saw_frame (exposed blade) | net_rack", Vector3(14, 46, 96), Vector3(68, 25, 62)))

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
			var d_mult: float = float(prof.daylight_mult)
			await _reset_scene(prof.sky_tint, prof.light_tint, is_under, false, d_mult)
			var o: Vector3i = b.origin
			var lot: Vector3i = b.res.lot_size
			_add_volume_mesh(b.vol, Vector2i(o.x, o.z), Vector2i(o.x + lot.x, o.z + lot.z))
			_add_lights(b.res.lights, 1.55 if (is_under or d_mult < 0.6) else 0.95)
			var bname: String = prof.biome_name
			var vlabel := "%s (%s)" % [String(sdef.type).capitalize(), String(sdef.variant)] if sdef.variant != &"" else String(sdef.type).capitalize()
			_set_caption("%s — %s" % [bname, vlabel],
					"culture=%s | wall=%s | roof=%s | masonry=%s" % [prof.culture, prof.wall_mode, prof.roof_style, prof.masonry],
					biome_accents.get(biome, Color(0.8, 0.6, 0.3)))
			var cam := _exterior_camera(sdef.type, biome, o, lot)
			tiles.append(await _capture_tile(cam.eye, cam.center))
			idx += 1

	_compose_sheet(tiles, 4, 3, "sheet3_biome_signatures.png")
