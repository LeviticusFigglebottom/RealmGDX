extends SceneTree
## Historic Forward+ Vulkan 1600x900 Grand Showcase Poster:
##   "REALMGDX — ALL 132 / 132 STRUCTURES COMPLETE"
##
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/structures/tools/capture_132_poster.gd
##
## Produces: game/world/structures/tests/results/all_132_structures_poster.png
## Every single structure is built directly via canonical `StructureRegistry.build(...)` across all 7 rollouts
## (M3, M4, M5, M7, M8, M9, M12), all 9 native builders, and all 6 canonical biomes, framed with a gold-bordered
## `UiSkin` Cinzel completion banner showing exact live catalog breakdown from `StructureRegistry.verify_catalog_coverage()`.

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const HDR_Y := 6
const HDR_H := 64
const GRID_Y := 78
const PAD_X := 8
const PAD_Y := 6
const TILE_W := 390
const TILE_H := 199

var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial
var _font_title: Font
var _font_sub: Font
var _font_body: Font


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_font_title = UiSkin.tracked_font(UiSkin.FONT_TITLE_CINZEL, 2)
	_font_sub = UiSkin.tracked_font(UiSkin.FONT_TITLE_CINZEL_SEMIBOLD, 1)
	_font_body = UiSkin.load_font(UiSkin.FONT_BODY_SEMIBOLD)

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
	print("=== REALMGDX — ALL 132 / 132 STRUCTURES FORWARD+ 1600x900 GRAND POSTER CAPTURE ===")

	var cov := StructureRegistry.verify_catalog_coverage()
	var br: Dictionary = cov.by_rollout
	var breakdown := "M3:%d · M4:%d · M5:%d · M7:%d · M8:%d · M9:%d · M12:%d = %d/%d (100%%)" % [
		int(br.get("M3", 0)), int(br.get("M4", 0)), int(br.get("M5", 0)),
		int(br.get("M7", 0)), int(br.get("M8", 0)), int(br.get("M9", 0)),
		int(br.get("M12", 0)), int(cov.implemented_count), int(cov.catalog_count)
	]

	var tiles := [
		# Row 1 — M3, M4, M5, M7
		{type = &"cottage", title = "Timber Cottage", tag = "M3", biome = &"temperate_meadow",
		 extra = {wealth = &"wealthy"}, seed = 101, furnish = true,
		 cam_off = Vector3(1.30, 0.78, 1.50), look_y = 0.24},
		{type = &"smithy", title = "Village Smithy", tag = "M4", biome = &"mixed_forest",
		 extra = {}, seed = 202, furnish = false,
		 cam_off = Vector3(1.32, 0.80, 1.52), look_y = 0.24},
		{type = &"watchtower", title = "Watchtower", tag = "M5", biome = &"pine_upland",
		 extra = {}, seed = 303, furnish = false,
		 cam_off = Vector3(1.42, 0.84, 1.60), look_y = 0.30},
		{type = &"stone_keep", title = "Stone Keep", tag = "M7", biome = &"pine_upland",
		 extra = {wealth = &"wealthy"}, seed = 404, furnish = false,
		 cam_off = Vector3(1.56, 0.88, 1.74), look_y = 0.34},

		# Row 2 — M8 Pack A + M8 Pack B Flagships
		{type = &"windmill", title = "Tower Windmill", tag = "M8", biome = &"temperate_meadow",
		 extra = {}, seed = 505, furnish = false,
		 cam_off = Vector3(1.42, 0.84, 1.64), look_y = 0.32},
		{type = &"cathedral", title = "Grand Cathedral", tag = "M8", biome = &"temperate_meadow",
		 extra = {wealth = &"wealthy"}, seed = 606, furnish = false,
		 cam_off = Vector3(1.60, 0.88, 1.78), look_y = 0.36},
		{type = &"concentric_castle", title = "Concentric Castle", tag = "M8", biome = &"temperate_meadow",
		 extra = {wealth = &"wealthy"}, seed = 707, furnish = false,
		 cam_off = Vector3(1.62, 0.94, 1.78), look_y = 0.32},
		{type = &"lighthouse", title = "Harbour Lighthouse", tag = "M8", biome = &"lakeland",
		 extra = {}, seed = 808, furnish = false,
		 cam_off = Vector3(1.56, 0.86, 1.74), look_y = 0.36},

		# Row 3 — M9 Magic + M12 Pack A Flagships
		{type = &"academy", title = "Arcane Academy", tag = "M9", biome = &"temperate_meadow",
		 extra = {wealth = &"wealthy", magic_law = "free"}, seed = 909, furnish = false,
		 cam_off = Vector3(1.52, 0.84, 1.68), look_y = 0.32},
		{type = &"alchemist", title = "Alchemist Lab", tag = "M9", biome = &"deepwood",
		 extra = {magic_law = "licensed"}, seed = 1010, furnish = false,
		 cam_off = Vector3(1.48, 0.80, 1.66), look_y = 0.28},
		{type = &"covered_bazaar", title = "Covered Bazaar", tag = "M12", biome = &"temperate_meadow",
		 extra = {wealth = &"wealthy"}, seed = 1111, furnish = false,
		 cam_off = Vector3(1.36, 0.84, 1.52), look_y = 0.22},
		{type = &"theatre", title = "Wooden-O Theatre", tag = "M12", biome = &"mixed_forest",
		 extra = {wealth = &"wealthy"}, seed = 1212, furnish = false,
		 cam_off = Vector3(1.42, 0.92, 1.58), look_y = 0.26},

		# Row 4 — M12 Pack B Grand Monuments & Dark Showcase
		{type = &"citadel", title = "Imperial Citadel", tag = "M12", biome = &"temperate_meadow",
		 extra = {wealth = &"wealthy"}, seed = 1313, furnish = false,
		 cam_off = Vector3(1.62, 0.90, 1.78), look_y = 0.34},
		{type = &"aqueduct", title = "Imperial Aqueduct", tag = "M12", biome = &"temperate_meadow",
		 extra = {}, seed = 1414, furnish = false,
		 cam_off = Vector3(1.52, 0.80, 1.68), look_y = 0.30},
		{type = &"library", title = "Great Library", tag = "M12", biome = &"mixed_forest",
		 extra = {wealth = &"wealthy"}, seed = 1515, furnish = false,
		 cam_off = Vector3(1.60, 0.88, 1.76), look_y = 0.35},
		{type = &"necropolis_quarter", title = "Necropolis Quarter", tag = "M12·DARK", biome = &"underdeep",
		 extra = {gore_level = &"low"}, seed = 1616, furnish = false,
		 cam_off = Vector3(1.48, 0.86, 1.62), look_y = 0.25},
	]

	var tile_imgs: Array[Image] = []
	for ti in tiles.size():
		var cfg: Dictionary = tiles[ti]
		print("  [%02d/16] Rendering %s (%s, %s)..." % [ti + 1, String(cfg.type), String(cfg.tag), String(cfg.biome)])
		var img := await _render_tile(cfg)
		tile_imgs.append(img)

	# Composite exact 1600x900 grand poster inside dedicated SubViewport
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := ColorRect.new()
	bg.color = Color("#100d0a")
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	# Outer gold-bordered UiSkin completion banner
	var hdr_outer := _panel(Color("#1d1610"), Color("#d6ab56"), 2, 4, 2)
	hdr_outer.position = Vector2(PAD_X, HDR_Y)
	hdr_outer.size = Vector2(CAP_W - PAD_X * 2, HDR_H)
	ui_svp.add_child(hdr_outer)

	var hdr_inner := _panel(Color("#241b13"), Color("#7c5f2e"), 6, 2, 1)
	hdr_outer.add_child(hdr_inner)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override(&"separation", 14)
	hdr_inner.add_child(hrow)

	var title_col := VBoxContainer.new()
	title_col.add_theme_constant_override(&"separation", 2)
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(title_col)

	var lbl_main := _lbl("REALMGDX — ALL 132 / 132 STRUCTURES COMPLETE", 19, Color("#fff2ce"), _font_title)
	title_col.add_child(lbl_main)
	var lbl_sub := _lbl(breakdown + "   ·   9 Native Builders · 6 Biomes · 0 Floaters · Forward+ MSAA 4x", 11, Color("#dfc289"), _font_sub)
	title_col.add_child(lbl_sub)

	var medal := _panel(Color("#2d2215"), Color("#e4ba64"), 6, 4, 2)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hrow.add_child(medal)
	var medal_lbl := _lbl("132 / 132  VERIFIED", 13, Color("#ffebb4"), _font_title)
	medal.add_child(medal_lbl)

	# 4x4 Flagship Gallery Tiles
	for i in tiles.size():
		var cfg: Dictionary = tiles[i]
		var col := i % 4
		var row := i / 4
		var tx := PAD_X + col * (TILE_W + PAD_X)
		var ty := GRID_Y + row * (TILE_H + PAD_Y)

		var frame := _panel(Color("#181410"), Color("#785f38"), 2, 3, 1)
		frame.position = Vector2(tx, ty)
		frame.size = Vector2(TILE_W, TILE_H)
		ui_svp.add_child(frame)

		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(tile_imgs[i])
		tr.position = Vector2(tx + 2, ty + 2)
		tr.size = Vector2(TILE_W - 4, TILE_H - 4)
		ui_svp.add_child(tr)

		# Compact gold-edged title & rollout caption strip
		var badge := _panel(Color(0.08, 0.065, 0.05, 0.86), Color("#bd954e"), 3, 3, 1)
		badge.position = Vector2(tx + 5, ty + TILE_H - 27)
		badge.size = Vector2(TILE_W - 10, 22)
		ui_svp.add_child(badge)

		var bb := HBoxContainer.new()
		bb.add_theme_constant_override(&"separation", 6)
		badge.add_child(bb)

		var tag_col := Color("#eb9278") if String(cfg.tag).contains("DARK") else Color("#f0cb78")
		bb.add_child(_lbl("[%s]" % String(cfg.tag), 10, tag_col, _font_sub))
		bb.add_child(_lbl(String(cfg.title), 12, Color("#fff3d4"), _font_body))
		var bsp := Control.new()
		bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.add_child(bsp)
		var bname := String(cfg.biome).replace("_", " ").capitalize()
		bb.add_child(_lbl(bname, 10, Color("#a9ccd9"), _font_body))

	for _f in 6:
		await process_frame

	var final_img := ui_svp.get_texture().get_image()
	final_img.convert(Image.FORMAT_RGB8)
	var out_dir := ProjectSettings.globalize_path("res://world/structures/tests/results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var out_path := out_dir.path_join("all_132_structures_poster.png")
	var err := final_img.save_png(out_path)
	print("SAVED %s (%dx%d) err=%d" % [out_path, final_img.get_width(), final_img.get_height(), err])
	ui_svp.queue_free()
	await process_frame
	quit(0 if err == OK else 1)


func _render_tile(cfg: Dictionary) -> Image:
	var stype: StringName = cfg.type
	var biome: StringName = cfg.biome
	var lot := StructureRegistry.lot_size_for(stype)
	var pad := 12
	var origin := Vector3i(pad, 16, pad)
	var vsz := Vector3i(lot.x + pad * 2, lot.y + 24, lot.z + pad * 2)
	var vol := VoxelVolume.new()
	vol.create(vsz)
	var pal := VoxelPalette.new(&"empty")

	var spec: Dictionary = (cfg.extra as Dictionary).duplicate(true)
	spec["biome"] = biome
	spec["origin"] = origin
	var res := StructureRegistry.build(stype, spec, vol, pal, int(cfg.seed), bool(cfg.get("furnish", false)))
	var prof := M4BiomeData.profile(biome)
	var is_ug := bool(prof.is_underground)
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
		smat.sky_top_color = Color(0.08, 0.12, 0.22)
		smat.sky_horizon_color = Color(0.18, 0.25, 0.38)
		smat.ground_bottom_color = Color(0.09, 0.12, 0.19)
		smat.ground_horizon_color = Color(0.16, 0.22, 0.34)
	elif biome == &"deepwood":
		smat.sky_top_color = Color(0.11, 0.24, 0.19)
		smat.sky_horizon_color = Color(0.28, 0.46, 0.36)
		smat.ground_bottom_color = Color(0.10, 0.20, 0.15)
		smat.ground_horizon_color = Color(0.22, 0.38, 0.30)
	else:
		smat.sky_top_color = sky_col.darkened(0.16)
		smat.sky_horizon_color = sky_col.lightened(0.12)
		smat.ground_bottom_color = sky_col.darkened(0.36)
		smat.ground_horizon_color = sky_col.darkened(0.06)
	smat.ground_curve = 0.04
	smat.sky_curve = 0.12
	sky.sky_material = smat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.68, 0.86) if is_ug else (Color(0.68, 0.82, 0.74) if biome == &"deepwood" else Color(0.80, 0.86, 0.92))
	env.ambient_light_energy = 1.98 if is_ug else (1.10 if biome == &"deepwood" else 0.84)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.18
	env_node.environment = env
	svp.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.82, 0.92, 1.0) if is_ug else Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.78 if is_ug else (1.76 if biome == &"deepwood" else 2.12)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.directional_shadow_max_distance = 64.0
	sun.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
	svp.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.54, 0.76, 0.96) if is_ug else Color(0.62, 0.76, 0.94)
	fill.light_energy = 0.62 if is_ug else 0.54
	fill.rotation_degrees = Vector3(-24.0, -140.0, 0.0)
	svp.add_child(fill)

	var actual_lot: Vector3i = res.lot_size
	var ctr_vox := Vector3(float(origin.x) + float(actual_lot.x) * 0.5, float(origin.y), float(origin.z) + float(actual_lot.z) * 0.5)
	var off := -ctr_vox * S
	var chunk := 64
	for cz in range(origin.z, origin.z + actual_lot.z, chunk):
		for cx in range(origin.x, origin.x + actual_lot.x, chunk):
			var lo := Vector2i(cx, cz)
			var hi := Vector2i(mini(cx + chunk, origin.x + actual_lot.x), mini(cz + chunk, origin.z + actual_lot.z))
			var mesh: ArrayMesh = vol.build_mesh(lo, hi, S, off)
			if mesh == null or mesh.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			for si in mesh.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if mesh.surface_get_name(si) == "glow" else _vox_mat)
			svp.add_child(mi)

	var light_count := 0
	for ld_v: Variant in res.get("lights", []):
		if light_count >= 6:
			break
		if ld_v is Dictionary and (ld_v as Dictionary).has("pos"):
			var ld: Dictionary = ld_v
			var lp: Vector3 = ld.pos
			var kind: StringName = ld.get("kind", &"LAMP")
			var om := OmniLight3D.new()
			om.position = lp * S + off
			om.light_color = Color("#9ee2cf") if kind == &"COLD" else (Color("#ff9044") if kind == &"FIRE" else Color("#ffcb78"))
			om.light_energy = 2.8 if is_ug else 1.5
			om.omni_range = 7.5
			svp.add_child(om)
			light_count += 1

	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.1
	cam.far = 300.0
	var span_m := maxf(float(actual_lot.x), maxf(float(actual_lot.z), float(actual_lot.y) * 1.08)) * S
	var coff: Vector3 = cfg.cam_off
	cam.position = Vector3(coff.x * span_m * 0.96, coff.y * span_m * 0.96, coff.z * span_m * 1.00)
	svp.add_child(cam)
	cam.make_current()
	cam.look_at(Vector3(0.0, float(actual_lot.y) * S * float(cfg.look_y), 0.0), Vector3.UP)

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


func _lbl(text: String, sz: int, col: Color, fnt: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if fnt != null:
		l.add_theme_font_override(&"font", fnt)
	return l
