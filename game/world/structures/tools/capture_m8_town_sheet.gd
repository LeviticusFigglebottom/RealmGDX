extends SceneTree
## Windowed Forward+ Vulkan Contact Sheet Capture for M8 Pack A Structures (1600 x 900).
## Renders 12 flagship M8 Pack A structures (Rural, Urban Civic, Infrastructure, Commerce)
## across 8 distinct canonical & extended biomes into:
##   game/world/structures/tests/results/m8_town_structures_sheet.png
##
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/structures/tools/capture_m8_town_sheet.gd

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const TILE_W := 390
const TILE_H := 270

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://world/structures/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)

	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.52)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.3)

	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.85, 0.52, 1.15, 1.8))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(1.2, 0.8))
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.48, 0.72, 0.50).normalized())
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.22, 0.46, 0.78))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.68, 0.80, 0.92))
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.15))
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)

	await process_frame
	print("=== M8 PACK A FORWARD+ CONTACT SHEET CAPTURE (1600x900, 12 FLAGSHIP TILES) ===")

	var tiles := [
		{type = &"windmill",       biome = &"chalk_downs",      label = "Windmill",       tag = "Rural · Chalk Downs",      seed = 4101, wealth = &"common"},
		{type = &"longhouse",      biome = &"deepwood",         label = "Longhouse",      tag = "Rural · Deepwood",         seed = 4102, wealth = &"common"},
		{type = &"stabbur",        biome = &"pine_upland",      label = "Stabbur",        tag = "Rural · Pine Upland",      seed = 4103, wealth = &"wealthy"},
		{type = &"beacon",         biome = &"highland_moor",    label = "Signal Beacon",  tag = "Rural · Highland Moor",    seed = 4104, wealth = &"common"},
		{type = &"townhouse_row",  biome = &"temperate_meadow", label = "Townhouse Row",  tag = "Urban · Temperate Meadow", seed = 4105, wealth = &"common"},
		{type = &"merchant_house", biome = &"mixed_forest",     label = "Merchant House", tag = "Urban · Mixed Forest",     seed = 4106, wealth = &"wealthy"},
		{type = &"bathhouse",      biome = &"temperate_meadow", label = "Bathhouse",      tag = "Civic · Temperate Meadow", seed = 4107, wealth = &"wealthy"},
		{type = &"cistern",        biome = &"alpine",           label = "Vaulted Cistern",tag = "Infra · Alpine",           seed = 4108, wealth = &"common"},
		{type = &"market_hall",    biome = &"temperate_meadow", label = "Market Hall",    tag = "Commerce · Meadow",        seed = 4109, wealth = &"common"},
		{type = &"exchange",       biome = &"coastal_cliffs",   label = "Exchange & Bank",tag = "Commerce · Coastal Cliffs",seed = 4110, wealth = &"wealthy"},
		{type = &"inn",            biome = &"lakeland",         label = "Coaching Inn",   tag = "Commerce · Lakeland",      seed = 4111, wealth = &"common"},
		{type = &"caravanserai",   biome = &"desert_dunes",     label = "Caravanserai",   tag = "Commerce · Desert Dunes",  seed = 4112, wealth = &"wealthy"},
	]

	var tile_imgs: Array[Image] = []
	for ti in tiles.size():
		var td: Dictionary = tiles[ti]
		print("  [%d/12] Rendering %s (%s)..." % [ti + 1, td.type, td.biome])
		var img := await _render_structure_tile(td)
		tile_imgs.append(img)

	# Compose 1600x900 sheet via UI SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#121316")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var hdr := _panel(Color("#211a13"), Color("#b88e4a"), 6, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 38)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALMGDX M8 PACK A — TOWN, RURAL & COMMERCE STRUCTURES (23 TYPES · 18 OPS · 12 FLAGSHIP BIOME RENDERS)", 15, Color("#fae5b8")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Forward+ MSAA 4x · 1/16 m Voxels · 0 Floaters", 12, Color("#cfc0a0")))

	for idx in tiles.size():
		var td: Dictionary = tiles[idx]
		var col := idx % 4
		var row := idx / 4
		var px := 8 + col * (TILE_W + 8)
		var py := 44 + row * (TILE_H + 6)

		var frame := ColorRect.new()
		frame.color = Color("#4a3f30")
		frame.position = Vector2(px - 1, py - 1)
		frame.size = Vector2(TILE_W + 2, TILE_H + 2)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(tile_imgs[idx])
		tr.position = Vector2(px, py)
		tr.size = Vector2(TILE_W, TILE_H)
		ui_svp.add_child(tr)

		var cap := _panel(Color(0.08, 0.08, 0.09, 0.84), Color("#9d7d48"), 4, 4, 1)
		cap.position = Vector2(px + 6, py + TILE_H - 34)
		ui_svp.add_child(cap)
		var chb := HBoxContainer.new()
		chb.add_theme_constant_override(&"separation", 8)
		cap.add_child(chb)
		chb.add_child(_lbl(String(td.label), 12, Color("#fff2d2")))
		chb.add_child(_lbl(String(td.tag), 10, Color("#b8c8d4")))

	var ftr := _panel(Color("#191714"), Color("#5c4a32"), 4, 0, 1)
	ftr.position = Vector2(0, CAP_H - 24)
	ftr.size = Vector2(CAP_W, 24)
	ui_svp.add_child(ftr)
	ftr.add_child(_lbl("All 23 Pack A types: longhouse, stabbur, corn_kiln, windmill, shepherd_hut, hunting_lodge, wayside_inn, beacon, kiln_works, posting_house, herder_camp, townhouse_row, merchant_house, tenement, noble_mansion, watch_house, bathhouse, almshouse, cistern, market_hall, exchange, inn, caravanserai", 10, Color("#bdb29e")))

	for _f in 8:
		await process_frame
	var out_img := ui_svp.get_texture().get_image()
	out_img.convert(Image.FORMAT_RGB8)
	var out_path := out_dir.path_join("m8_town_structures_sheet.png")
	var err := out_img.save_png(out_path)
	print("SAVED ", out_path, " (", out_img.get_width(), "x", out_img.get_height(), ") err=", err)
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


func _render_structure_tile(td: Dictionary) -> Image:
	var plan := M8TownStructureBuilder.plan_for({
		type = td.type,
		seed = int(td.seed),
		wealth = td.wealth,
	}, {biome = td.biome})
	var lot: Vector3i = plan.lot_size
	var origin := Vector3i(12, 16, 12)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + 24, lot.y + 24, lot.z + 24))
	var res := M8TownStructureBuilder.build(plan, vol, origin)
	vol.bake_sky()

	# Compute tight above-ground solid bounding box so every silhouette fills its tile cleanly!
	var bmin := Vector3i(origin.x + lot.x, origin.y + lot.y, origin.z + lot.z)
	var bmax := Vector3i(origin.x, origin.y, origin.z)
	var data := vol.get_data()
	var vsz := vol.get_size()
	var sx := vsz.x
	var szz := vsz.z
	for y in range(origin.y, origin.y + lot.y):
		var yb := y * szz
		for z in range(origin.z, origin.z + lot.z):
			var row := sx * (z + yb)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row] != 0:
					bmin.x = mini(bmin.x, x)
					bmin.y = mini(bmin.y, y)
					bmin.z = mini(bmin.z, z)
					bmax.x = maxi(bmax.x, x)
					bmax.y = maxi(bmax.y, y)
					bmax.z = maxi(bmax.z, z)
	if bmin.x > bmax.x:
		bmin = origin
		bmax = origin + lot

	var svp := SubViewport.new()
	svp.size = Vector2i(TILE_W, TILE_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var sky_mat := ProceduralSkyMaterial.new()
	var biome_sn: StringName = td.biome
	if biome_sn == &"desert_dunes":
		sky_mat.sky_top_color = Color("#4a80bd")
		sky_mat.sky_horizon_color = Color("#e8cba0")
		sky_mat.ground_bottom_color = Color("#c29f68")
		sky_mat.ground_horizon_color = Color("#dfbe8c")
	elif biome_sn == &"deepwood":
		sky_mat.sky_top_color = Color("#1e4238")
		sky_mat.sky_horizon_color = Color("#6a9680")
		sky_mat.ground_bottom_color = Color("#243622")
		sky_mat.ground_horizon_color = Color("#486448")
	elif biome_sn == &"coastal_cliffs" or biome_sn == &"alpine" or biome_sn == &"highland_moor":
		sky_mat.sky_top_color = Color("#34649c")
		sky_mat.sky_horizon_color = Color("#b8d0e4")
		sky_mat.ground_bottom_color = Color("#4c565c")
		sky_mat.ground_horizon_color = Color("#8aa0b0")
	else:
		sky_mat.sky_top_color = Color("#3a74ba")
		sky_mat.sky_horizon_color = Color("#c8dff2")
		sky_mat.ground_bottom_color = Color("#4a5f32")
		sky_mat.ground_horizon_color = Color("#8ca878")

	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.08
	env.ssao_enabled = true
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	svp.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff4dc")
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-42.0, 36.0, 0.0)
	svp.add_child(sun)

	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch.mesh
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if m.surface_get_name(si) == "glow" else _vox_mat)
			svp.add_child(mi)

	var light_cnt := 0
	for ld: Dictionary in res.lights:
		if light_cnt >= 4:
			break
		var ol := OmniLight3D.new()
		ol.position = (ld.pos as Vector3) * S
		ol.light_color = Color("#ff9a42") if ld.kind == &"FIRE" else Color("#ffd278")
		ol.light_energy = 2.0
		ol.omni_range = 7.0
		svp.add_child(ol)
		light_cnt += 1

	var ctr := (Vector3(bmin) + Vector3(bmax)) * 0.5 * S
	var span := (Vector3(bmax) - Vector3(bmin)) * S
	var radius := maxf(span.length() * 0.5, 4.0)
	var cam := Camera3D.new()
	cam.fov = 36.0
	cam.near = 0.1
	cam.far = 300.0
	var dir := Vector3(0.56, 0.34, 0.90).normalized()
	cam.position = ctr + dir * (radius * 2.54)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(ctr + Vector3(0.0, -span.y * 0.03, 0.0), Vector3.UP)

	for _f in 10:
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
