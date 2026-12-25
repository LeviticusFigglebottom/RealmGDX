extends SceneTree
## Forward+ Vulkan 1600x900 Contact Sheet Capture for M12 Pack B Flagship Monuments & Structures.
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/structures/tools/capture_m12_grand_sacred.gd
##
## Produces: game/world/structures/tests/results/m12_grand_sacred_sheet.png
## Showcases 12 flagship M12 Pack B monuments (4x3 grid) across all 6 canonical biomes:
##   Row 1: Citadel (temperate_meadow), Temple Citadel (pine_upland), Aqueduct (temperate_meadow), Arena (mixed_forest)
##   Row 2: Library (mixed_forest), River Fort (lakeland), Khan Camp (pine_upland), Sky Altar (pine_upland)
##   Row 3: Twin Temple (temperate_meadow), Holy Well (deepwood), Columbarium (lakeland), Necropolis Quarter (underdeep)

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const HDR_H := 38
const PAD := 8
const TILE_W := 390
const TILE_H := 276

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
	print("=== M12 PACK B FORWARD+ 1600x900 12-TILE CONTACT SHEET CAPTURE ===")

	var tiles := [
		{type = &"citadel", title = "Citadel", biome = &"temperate_meadow", extra = {wealth = &"wealthy"}, seed = 101,
		 cam_off = Vector3(1.56, 1.10, 1.72), look_y = 0.40},
		{type = &"temple_citadel", title = "Temple Citadel", biome = &"pine_upland", extra = {wealth = &"wealthy"}, seed = 202,
		 cam_off = Vector3(1.52, 1.08, 1.68), look_y = 0.38},
		{type = &"aqueduct", title = "Imperial Aqueduct", biome = &"temperate_meadow", extra = {}, seed = 303,
		 cam_off = Vector3(1.44, 0.96, 1.66), look_y = 0.35},
		{type = &"arena", title = "Grand Arena", biome = &"mixed_forest", extra = {}, seed = 404,
		 cam_off = Vector3(1.32, 1.24, 1.46), look_y = 0.20},
		{type = &"library", title = "Great Library", biome = &"mixed_forest", extra = {wealth = &"wealthy"}, seed = 505,
		 cam_off = Vector3(1.52, 1.04, 1.72), look_y = 0.41},
		{type = &"river_fort", title = "River Fort", biome = &"lakeland", extra = {}, seed = 606,
		 cam_off = Vector3(1.34, 1.12, 1.94), look_y = 0.40},
		{type = &"khan_camp", title = "Khan Camp", biome = &"pine_upland", extra = {}, seed = 707,
		 cam_off = Vector3(1.24, 1.00, 1.38), look_y = 0.16},
		{type = &"sky_altar", title = "Sky Altar", biome = &"pine_upland", extra = {}, seed = 808,
		 cam_off = Vector3(1.26, 0.94, 1.40), look_y = 0.18},
		{type = &"twin_temple", title = "Twin Temple", biome = &"temperate_meadow", extra = {wealth = &"wealthy"}, seed = 909,
		 cam_off = Vector3(1.58, 1.08, 1.76), look_y = 0.43},
		{type = &"holy_well", title = "Holy Well", biome = &"deepwood", extra = {}, seed = 1010,
		 cam_off = Vector3(1.26, 1.00, 1.40), look_y = 0.19},
		{type = &"columbarium", title = "Columbarium", biome = &"lakeland", extra = {}, seed = 1111,
		 cam_off = Vector3(1.24, 0.94, 1.38), look_y = 0.24},
		{type = &"necropolis_quarter", title = "Necropolis Quarter", biome = &"underdeep", extra = {gore_level = &"low"}, seed = 1212,
		 cam_off = Vector3(1.32, 1.02, 1.46), look_y = 0.27},
	]

	var tile_imgs: Array[Image] = []
	for ti in tiles.size():
		var cfg: Dictionary = tiles[ti]
		print("  [%d/12] Rendering %s (%s) ..." % [ti + 1, cfg.title, cfg.biome])
		var img := await _render_tile(cfg)
		tile_imgs.append(img)

	# Composite 4x3 contact sheet inside exact 1600x900 SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#12100e")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Header bar
	var hdr := _panel(Color("#211a13"), Color("#b88e4a"), 7, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, HDR_H)
	ui_svp.add_child(hdr)
	var hb := HBoxContainer.new()
	hdr.add_child(hb)
	hb.add_child(_lbl("REALMGDX — M12 PACK B GRAND CIVIC, SEATS, INFRA, RELIGIOUS & DARK STRUCTURES  |  18 Native Types", 15, Color("#fae5b8")))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(spacer)
	hb.add_child(_lbl("Forward+ 1600x900 MSAA 4x  ·  6 Biomes  ·  0 Floaters", 12, Color("#c9b696")))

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

		var badge := _panel(Color(0.08, 0.07, 0.06, 0.84), Color("#c29a54"), 4, 4, 1)
		badge.position = Vector2(tx + 6, ty + TILE_H - 34)
		badge.size = Vector2(TILE_W - 12, 28)
		ui_svp.add_child(badge)
		var bb := HBoxContainer.new()
		badge.add_child(bb)
		bb.add_child(_lbl(String(cfg.title), 13, Color("#fff0cc")))
		var bsp := Control.new()
		bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.add_child(bsp)
		var bname := String(cfg.biome).replace("_", " ")
		bb.add_child(_lbl(bname, 11, Color("#a7c8d6")))

	for _f in 6:
		await process_frame
	var final_img := ui_svp.get_texture().get_image()
	final_img.convert(Image.FORMAT_RGB8)
	var out_dir := ProjectSettings.globalize_path("res://world/structures/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var out_path := out_dir.path_join("m12_grand_sacred_sheet.png")
	var err := final_img.save_png(out_path)
	print("SAVED %s (%dx%d) err=%d" % [out_path, final_img.get_width(), final_img.get_height(), err])
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


func _render_tile(cfg: Dictionary) -> Image:
	var bdict: Dictionary = (cfg.extra as Dictionary).duplicate(true)
	bdict["type"] = cfg.type
	bdict["seed"] = int(cfg.seed)
	var plan := M12GrandSacredBuilder.plan_for(bdict, {biome = cfg.biome})
	var lot: Vector3i = plan.lot_size
	var pad := 12
	var origin := Vector3i(pad, 16, pad)
	var vsz := Vector3i(lot.x + pad * 2, lot.y + 24, lot.z + pad * 2)
	var vol := VoxelVolume.new()
	vol.create(vsz)
	var res := M12GrandSacredBuilder.build(plan, vol, origin)
	var prof := M12GrandSacredBuilder.m12_profile(cfg.biome)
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
		smat.sky_top_color = Color(0.08, 0.11, 0.20)
		smat.sky_horizon_color = Color(0.20, 0.26, 0.38)
		smat.ground_bottom_color = Color(0.06, 0.08, 0.13)
		smat.ground_horizon_color = Color(0.13, 0.17, 0.25)
	elif cfg.biome == &"deepwood":
		smat.sky_top_color = Color(0.09, 0.21, 0.17)
		smat.sky_horizon_color = Color(0.24, 0.42, 0.34)
		smat.ground_bottom_color = Color(0.06, 0.12, 0.09)
		smat.ground_horizon_color = Color(0.14, 0.25, 0.19)
	else:
		smat.sky_top_color = sky_col.darkened(0.22)
		smat.sky_horizon_color = sky_col.lightened(0.18)
		smat.ground_bottom_color = sky_col.darkened(0.62)
		smat.ground_horizon_color = sky_col.darkened(0.18)
	sky.sky_material = smat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.50, 0.62, 0.80) if is_ug else Color(0.76, 0.82, 0.88)
	env.ambient_light_energy = 1.72 if is_ug else 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.18
	env_node.environment = env
	svp.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.82, 0.92, 1.0) if is_ug else Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.75 if is_ug else (1.72 if cfg.biome == &"deepwood" else 2.08)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.directional_shadow_max_distance = 64.0
	sun.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
	svp.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.54, 0.76, 0.96) if is_ug else Color(0.62, 0.76, 0.94)
	fill.light_energy = 0.62 if is_ug else 0.52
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

	# Add up to 6 structure point lights for lanterns, braziers & cold lamps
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
			om.light_energy = 2.8 if is_ug else 1.5
			om.omni_range = 7.5
			svp.add_child(om)
			light_count += 1

	# Heroic 3/4 architectural camera scaled precisely to lot dimensions so spires/domes NEVER clip!
	var cam := Camera3D.new()
	cam.fov = 39.0
	cam.near = 0.1
	cam.far = 300.0
	var span_m := maxf(float(lot.x), maxf(float(lot.z), float(lot.y) * 1.05)) * S
	var coff: Vector3 = cfg.cam_off
	cam.position = Vector3(coff.x * span_m * 0.96, coff.y * span_m * 0.96, coff.z * span_m * 1.00)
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
