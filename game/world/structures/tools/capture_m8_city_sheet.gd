extends SceneTree
## Forward+ Vulkan 1600x900 Contact Sheet Capture for M8 Pack B Flagship Monuments & Structures.
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/structures/tools/capture_m8_city_sheet.gd
##
## Produces: game/world/structures/tests/results/m8_city_structures_sheet.png
## Showcases 8 iconic M8 Pack B structures across all 6 canonical biomes:
##   Row 1: Cathedral (temperate_meadow), Concentric Castle (pine_upland), Gatehouse (mixed_forest), Lighthouse (lakeland)
##   Row 2: Palace (temperate_meadow/wealthy), Stone Circle (deepwood), Mausoleum (underdeep), Wharf (lakeland)

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const HDR_H := 40
const PAD := 8
const TILE_W := 390
const TILE_H := 418

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.50)

	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.3)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.65, 0.35, 0.75, 1.8))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.8, 0.5))
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.72, 0.52).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.44, 0.76))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.66, 0.79, 0.90))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.15))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)

	await process_frame
	print("=== M8 PACK B FORWARD+ 1600x900 CONTACT SHEET CAPTURE ===")

	var tiles := [
		{type = &"cathedral", title = "Cathedral", biome = &"temperate_meadow", extra = {wealth = &"wealthy"}, seed = 101,
		 cam_off = Vector3(1.58, 1.08, 1.72), look_y = 0.44},
		{type = &"concentric_castle", title = "Concentric Castle", biome = &"pine_upland", extra = {}, seed = 202,
		 cam_off = Vector3(1.54, 1.15, 1.74), look_y = 0.36},
		{type = &"gatehouse", title = "Gatehouse", biome = &"mixed_forest", extra = {}, seed = 303,
		 cam_off = Vector3(1.42, 1.02, 1.72), look_y = 0.36},
		{type = &"lighthouse", title = "Lighthouse", biome = &"lakeland", extra = {}, seed = 404,
		 cam_off = Vector3(1.52, 0.96, 1.76), look_y = 0.46},
		{type = &"palace", title = "Royal Palace", biome = &"temperate_meadow", extra = {wealth = &"wealthy"}, seed = 505,
		 cam_off = Vector3(1.54, 1.12, 1.74), look_y = 0.36},
		{type = &"stone_circle", title = "Stone Circle", biome = &"deepwood", extra = {}, seed = 606,
		 cam_off = Vector3(1.48, 1.24, 1.62), look_y = 0.22},
		{type = &"mausoleum", title = "Mausoleum", biome = &"underdeep", extra = {gore_level = &"low"}, seed = 707,
		 cam_off = Vector3(1.48, 1.02, 1.68), look_y = 0.38},
		{type = &"wharf", title = "Harbour Wharf", biome = &"lakeland", extra = {}, seed = 808,
		 cam_off = Vector3(1.52, 1.16, 1.66), look_y = 0.20},
	]

	var tile_imgs: Array[Image] = []
	for ti in tiles.size():
		var cfg: Dictionary = tiles[ti]
		print("  [%d/8] Rendering %s (%s) ..." % [ti + 1, cfg.title, cfg.biome])
		var img := await _render_tile(cfg)
		tile_imgs.append(img)

	# Composite 4x2 contact sheet inside exact 1600x900 SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#12100e")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Header bar
	var hdr := _panel(Color("#211a13"), Color("#b88e4a"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, HDR_H)
	ui_svp.add_child(hdr)
	var hb := HBoxContainer.new()
	hdr.add_child(hb)
	hb.add_child(_lbl("REALMGDX — M8 PACK B STRUCTURES CONTACT SHEET  |  22 Port, Craft, Sacred, Fortress & Dark Types", 16, Color("#fae5b8")))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(spacer)
	hb.add_child(_lbl("Forward+ 1600x900  ·  6 Biomes  ·  0 Floaters", 13, Color("#c9b696")))

	for i in tiles.size():
		var cfg: Dictionary = tiles[i]
		var col := i % 4
		var row := i / 4
		var tx := PAD + col * (TILE_W + PAD)
		var ty := HDR_H + PAD + row * (TILE_H + PAD)

		var frame := _panel(Color("#1a1714"), Color("#6b5535"), 2, 4, 1)
		frame.position = Vector2(tx, ty)
		frame.size = Vector2(TILE_W, TILE_H)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(tile_imgs[i])
		tr.position = Vector2(tx + 2, ty + 2)
		tr.size = Vector2(TILE_W - 4, TILE_H - 4)
		ui_svp.add_child(tr)

		var badge := _panel(Color(0.08, 0.07, 0.06, 0.84), Color("#c29a54"), 6, 4, 1)
		badge.position = Vector2(tx + 8, ty + TILE_H - 46)
		badge.size = Vector2(TILE_W - 16, 38)
		ui_svp.add_child(badge)
		var bb := HBoxContainer.new()
		badge.add_child(bb)
		bb.add_child(_lbl(String(cfg.title), 15, Color("#fff0cc")))
		var bsp := Control.new()
		bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.add_child(bsp)
		var bname := String(cfg.biome).replace("_", " ")
		bb.add_child(_lbl(bname, 12, Color("#a7c8d6")))

	for _f in 6:
		await process_frame
	var final_img := ui_svp.get_texture().get_image()
	final_img.convert(Image.FORMAT_RGB8)
	var out_dir := ProjectSettings.globalize_path("res://world/structures/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var out_path := out_dir.path_join("m8_city_structures_sheet.png")
	var err := final_img.save_png(out_path)
	print("SAVED %s (%dx%d) err=%d" % [out_path, final_img.get_width(), final_img.get_height(), err])
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


func _render_tile(cfg: Dictionary) -> Image:
	var bdict: Dictionary = (cfg.extra as Dictionary).duplicate(true)
	bdict["type"] = cfg.type
	bdict["seed"] = int(cfg.seed)
	var plan := M8CityStructureBuilder.plan_for(bdict, {biome = cfg.biome})
	var lot: Vector3i = plan.lot_size
	var pad := 12
	var origin := Vector3i(pad, 16, pad)
	var vsz := Vector3i(lot.x + pad * 2, lot.y + 24, lot.z + pad * 2)
	var vol := VoxelVolume.new()
	vol.create(vsz)
	var res := M8CityStructureBuilder.build(plan, vol, origin)
	var prof := M8CityStructureBuilder.m8_profile(cfg.biome)
	var is_ug: bool = bool(prof.is_underground)
	var sky_col: Color = prof.sky_tint

	var svp := SubViewport.new()
	svp.size = Vector2i(TILE_W - 4, TILE_H - 4)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	if is_ug:
		smat.sky_top_color = Color(0.05, 0.07, 0.13)
		smat.sky_horizon_color = Color(0.11, 0.14, 0.22)
		smat.ground_bottom_color = Color(0.04, 0.05, 0.08)
		smat.ground_horizon_color = Color(0.08, 0.10, 0.16)
	else:
		smat.sky_top_color = sky_col.darkened(0.25)
		smat.sky_horizon_color = sky_col.lightened(0.18)
		smat.ground_bottom_color = sky_col.darkened(0.65)
		smat.ground_horizon_color = sky_col.darkened(0.20)
	sky.sky_material = smat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.38, 0.48, 0.66) if is_ug else Color(0.76, 0.82, 0.88)
	env.ambient_light_energy = 1.25 if is_ug else 0.74
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.18
	env_node.environment = env
	svp.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.78, 0.90, 1.0) if is_ug else Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.48 if is_ug else (1.65 if cfg.biome == &"deepwood" else 2.05)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.directional_shadow_max_distance = 60.0
	sun.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
	svp.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.50, 0.72, 0.92) if is_ug else Color(0.62, 0.76, 0.94)
	fill.light_energy = 0.52
	fill.rotation_degrees = Vector3(-24.0, -140.0, 0.0)
	svp.add_child(fill)

	# Build voxel meshes in 64x64 chunks centered around (0, 0, 0)
	var ctr_vox := Vector3(float(origin.x) + float(lot.x) * 0.5, float(origin.y), float(origin.z) + float(lot.z) * 0.5)
	var off := -ctr_vox * S
	var chunk := 64
	for cz in range(origin.z, origin.z + lot.z, chunk):
		for cx in range(origin.x, origin.x + lot.x, chunk):
			var lo := Vector2i(cx, cz)
			var hi := Vector2i(mini(cx + chunk, origin.x + lot.x), mini(cz + chunk, origin.z + lot.z))
			var mesh: ArrayMesh = vol.build_mesh(lo, hi, S, off)
			if mesh == null or mesh.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			for si in mesh.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if mesh.surface_get_name(si) == "glow" else _vox_mat)
			svp.add_child(mi)

	# Add up to 6 structure point lights for lanterns, beacons & cold lamps
	var light_count := 0
	for ld: Variant in res.get("lights", []):
		if light_count >= 6:
			break
		if ld is Dictionary and (ld as Dictionary).has("pos"):
			var lp: Vector3 = (ld as Dictionary).pos
			var kind: StringName = (ld as Dictionary).get("kind", &"LAMP")
			var om := OmniLight3D.new()
			om.position = lp * S + off
			om.light_color = Color("#9ee2cf") if kind == &"COLD" else (Color("#ff9044") if kind == &"FIRE" else Color("#ffcb78"))
			om.light_energy = 2.6 if is_ug else 1.5
			om.omni_range = 7.5
			svp.add_child(om)
			light_count += 1

	# Heroic 3/4 architectural camera scaled precisely to lot dimensions so spires/domes NEVER clip!
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.1
	cam.far = 300.0
	var span_m := maxf(float(lot.x), maxf(float(lot.z), float(lot.y) * 1.05)) * S
	var coff: Vector3 = cfg.cam_off
	cam.position = Vector3(coff.x * span_m * 0.98, coff.y * span_m * 0.96, coff.z * span_m * 1.02)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(Vector3(0.0, float(lot.y) * S * float(cfg.look_y), 0.0), Vector3.UP)

	for _f in 8:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	svp.queue_free()
	await process_frame
	return img


func _panel(bg: Color, border: Color, pad := 6, radius := 4, border_w := 1) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	return l
