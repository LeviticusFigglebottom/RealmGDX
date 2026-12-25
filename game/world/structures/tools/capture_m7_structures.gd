extends SceneTree
## Windowed Forward+ Vulkan Visual Contact Sheet Capture for M7 Civic & Seat Structures (1600 x 900).
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://world/structures/tools/capture_m7_structures.gd
##
## Produces:
##   game/world/structures/tests/results/m7_structures_sheet.png (exact 1600x900, 4x4 grid of all 16 M7
##   structure types showcased across all 6 biomes using canonical Forward+ voxel & glow shaders).

const VOX := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900
const HEADER_H := 36
const PAD := 4
const COLS := 4
const ROWS := 4
const TILE_W := 395   # 4 * 395 + 5 * 4 = 1600
const TILE_H := 211   # 36 + 4 * 211 + 5 * 4 = 900
const RENDER_W := 790 # 2x supersampled 3D render per tile
const RENDER_H := 422
const MARGIN := 12
const PAD_Y := 16

## All 16 M7 structure types distributed across all 6 biomes using authentic signature pairings.
const SHOWCASE: Array[Dictionary] = [
	{type = &"toll_house",         biome = &"mixed_forest",     title = "1. Toll House",         tag = "mixed_forest · toll_bar",      cam_x = 0.62},
	{type = &"moot_hall",          biome = &"lakeland",         title = "2. Moot Hall",          tag = "lakeland · open arcade",       cam_x = 0.56, dist_mul = 0.98},
	{type = &"courthouse",         biome = &"temperate_meadow", title = "3. Courthouse",         tag = "temperate_meadow · stocks",    cam_x = 0.58},
	{type = &"gaol",               biome = &"underdeep",        title = "4. Gaol",               tag = "underdeep · pit_prison",       cam_x = 0.58},
	{type = &"barracks",           biome = &"temperate_meadow", title = "5. Barracks",           tag = "temperate_meadow · yard",      cam_x = 0.58},
	{type = &"bakery",             biome = &"temperate_meadow", title = "6. Bakery",             tag = "temperate_meadow · oven",      cam_x = 0.64},
	{type = &"guildhall",          biome = &"mixed_forest",     title = "7. Guildhall",          tag = "mixed_forest · guild_sign",    cam_x = 0.58},
	{type = &"temple",             biome = &"temperate_meadow", title = "8. Temple",             tag = "temperate_meadow · spire",     cam_x = -0.52, dist_mul = 1.00},
	{type = &"manor_house",        biome = &"temperate_meadow", title = "9. Manor House",        tag = "temperate_meadow · garden",    cam_x = 0.58, dist_mul = 0.96},
	{type = &"fortified_manor",    biome = &"lakeland",         title = "10. Fortified Manor",   tag = "lakeland · moated",            cam_x = 0.58, dist_mul = 0.98},
	{type = &"motte_and_bailey",   biome = &"mixed_forest",     title = "11. Motte & Bailey",    tag = "mixed_forest · motte keep",    cam_x = 0.58},
	{type = &"stone_keep",         biome = &"pine_upland",      title = "12. Stone Keep",        tag = "pine_upland · granite",        cam_x = 0.58, dist_mul = 1.02},
	{type = &"hillfort",           biome = &"deepwood",         title = "13. Hillfort",          tag = "deepwood · roundhouse",        cam_x = 0.56},
	{type = &"clan_hall",          biome = &"pine_upland",      title = "14. Clan Hall",         tag = "pine_upland · mead_hall",      cam_x = 0.58},
	{type = &"council_hall",       biome = &"lakeland",         title = "15. Council Hall",      tag = "lakeland · civic tower",       cam_x = -0.52, dist_mul = 1.00},
	{type = &"execution_scaffold", biome = &"deepwood",         title = "16. Execution Scaffold",tag = "deepwood · dark (gore=low)",   cam_x = 0.56, dist_mul = 0.92},
]

const BIOME_BADGE_COLORS := {
	&"temperate_meadow": Color("#d8a84a"),
	&"mixed_forest":     Color("#7ab86c"),
	&"pine_upland":      Color("#7ea8c4"),
	&"lakeland":         Color("#5ab4b8"),
	&"deepwood":         Color("#5ca06e"),
	&"underdeep":        Color("#9e78c8"),
}

var _out_dir := ""
var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not ClassDB.class_exists(&"VoxelVolume"):
		push_error("VoxelVolume GDExtension not loaded; run --headless --import first.")
		quit(1)
		return

	_out_dir = ProjectSettings.globalize_path("res://world/structures/tests/results")
	DirAccess.make_dir_recursive_absolute(_out_dir)

	# Keep OS window compact while rendering exact SubViewports (immune to DPI/taskbar clamping).
	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.50)
	_vox_mat.set_shader_parameter(&"sway_scale", 0.0)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.3)

	await process_frame
	print("=== M7 STRUCTURES FORWARD+ CONTACT SHEET CAPTURE (1600x900) ===")

	var tile_textures: Array[ImageTexture] = []
	for i in SHOWCASE.size():
		var item: Dictionary = SHOWCASE[i]
		var stype: StringName = item.type
		var biome: StringName = item.biome
		print("  [%2d/16] Capturing %-20s (%s) ..." % [i + 1, String(stype), String(biome)])
		var img := await _render_structure_tile(stype, biome, 1000 + i * 29, item)
		img.resize(TILE_W, TILE_H, Image.INTERPOLATE_LANCZOS)
		tile_textures.append(ImageTexture.create_from_image(img))

	await _compose_and_save_sheet(tile_textures)
	print("M7 STRUCTURES CONTACT SHEET: DONE")
	quit(0)


func _set_shader_globals(is_underground: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.0)
	RenderingServer.global_shader_parameter_set(&"cloud_offset", Vector2.ZERO)
	RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
	if is_underground:
		RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.5, 0.25, 0.0))
		RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.32, 0.88, 0.35).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.14, 0.20, 0.28))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.24, 0.30, 0.38))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.85, 0.90, 0.96, 0.95))
	else:
		RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.85, 0.52, 0.5, 0.0))
		RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2.ZERO)
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.72, 0.52).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.22, 0.46, 0.78))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.68, 0.80, 0.91))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.85, 1.15))


func _top_y(vol: VoxelVolume, o: Vector3i, lot: Vector3i) -> int:
	var sz := vol.get_size()
	var data := vol.get_data()
	for y in range(mini(sz.y - 1, o.y + lot.y - 1), o.y, -1):
		var base := y * sz.z
		for z in range(o.z, o.z + lot.z, 2):
			var row := sz.x * (z + base)
			for x in range(o.x, o.x + lot.x, 2):
				if data[x + row] != 0:
					return y
	return o.y + 32


func _render_structure_tile(stype: StringName, biome: StringName, seed_val: int, cfg: Dictionary) -> Image:
	var plan := M7StructureBuilder.plan_for({type = stype, seed = seed_val, gore_level = &"low"}, {biome = biome})
	var lot: Vector3i = plan.lot_size
	var o := Vector3i(MARGIN, PAD_Y, MARGIN)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + MARGIN * 2, lot.y + PAD_Y + 8, lot.z + MARGIN * 2))
	var res := M7StructureBuilder.build(plan, vol, o)
	var prof := M7BiomeData.profile(biome)
	var is_ug := bool(prof.is_underground)

	_set_shader_globals(is_ug)

	var svp := SubViewport.new()
	svp.size = Vector2i(RENDER_W, RENDER_H)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var scene := Node3D.new()
	svp.add_child(scene)

	var env_node := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	if is_ug:
		e.background_color = Color(0.16, 0.19, 0.25)
		e.ambient_light_color = Color(0.80, 0.88, 0.96)
		e.ambient_light_energy = 0.72
	else:
		var sky_t: Color = prof.sky_tint
		e.background_color = sky_t.lerp(Color(0.62, 0.78, 0.92), 0.45)
		e.ambient_light_color = Color(0.96, 0.92, 0.84)
		e.ambient_light_energy = 0.52
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.15 if is_ug else 1.08
	env_node.environment = e
	scene.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44, 34, 0)
	sun.light_color = Color(0.84, 0.92, 1.00) if is_ug else (prof.light_tint as Color)
	sun.light_energy = 1.32 if is_ug else 1.38
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	scene.add_child(sun)

	# Build baked voxel meshes across the lot
	vol.bake_sky()
	var step := 64
	for z in range(o.z, o.z + lot.z, step):
		for x in range(o.x, o.x + lot.x, step):
			var m := vol.build_mesh(
				Vector2i(x, z),
				Vector2i(mini(x + step, o.x + lot.x), mini(z + step, o.z + lot.z)),
				VOX, Vector3.ZERO)
			if m == null or m.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if m.surface_get_name(si) == "glow" else _vox_mat)
			scene.add_child(mi)

	# Add authentic structure point lights
	var lights: Array = res.lights
	for li in mini(lights.size(), 12):
		var ld: Dictionary = lights[li]
		var l := OmniLight3D.new()
		l.position = (ld.pos as Vector3) * VOX
		match StringName(ld.get("kind", &"LAMP")):
			&"FIRE": l.light_color = Color(1.0, 0.56, 0.24)
			&"COLD": l.light_color = Color(0.68, 0.92, 0.84)
			_: l.light_color = Color(1.0, 0.82, 0.50)
		l.light_energy = float(ld.get("energy", 1.3)) * (1.25 if is_ug else 0.85)
		l.omni_range = float(ld.get("range", 6.0))
		l.omni_attenuation = 1.15
		scene.add_child(l)

	# Frame the structure tightly in a 3/4 view with zero roof/tower clipping and clear room for bottom caption bar
	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.05
	cam.far = 300.0
	scene.add_child(cam)
	cam.make_current()

	var h := float(_top_y(vol, o, lot) - o.y)
	var center := Vector3(o.x + lot.x * 0.5, o.y + h * 0.36, o.z + lot.z * 0.50)
	var radius := 0.5 * Vector3(lot.x, h * 1.15, lot.z).length()
	var dist_mul: float = float(cfg.get("dist_mul", 0.94))
	var dist := radius / sin(deg_to_rad(cam.fov * 0.5)) * dist_mul
	var cam_x: float = float(cfg.get("cam_x", 0.58))
	var dir := Vector3(cam_x, 0.42, 0.84).normalized()
	cam.position = (center + dir * dist) * VOX
	# Aim slightly lower in screen space so the whole structure sits cleanly above the bottom caption bar
	cam.look_at((center - Vector3(0.0, h * 0.06, 0.0)) * VOX, Vector3.UP)

	for _f in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	svp.queue_free()
	await process_frame
	return img


func _compose_and_save_sheet(tile_textures: Array[ImageTexture]) -> void:
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.transparent_bg = false
	root.add_child(svp)

	var bg := ColorRect.new()
	bg.color = Color("#12151a")
	bg.size = Vector2(CAP_W, CAP_H)
	svp.add_child(bg)

	# Top header bar
	var hdr := ColorRect.new()
	hdr.color = Color("#1a1f27")
	hdr.position = Vector2.ZERO
	hdr.size = Vector2(CAP_W, HEADER_H)
	bg.add_child(hdr)

	var hdr_accent := ColorRect.new()
	hdr_accent.color = Color("#d8a84a")
	hdr_accent.position = Vector2(0, HEADER_H - 2)
	hdr_accent.size = Vector2(CAP_W, 2)
	hdr.add_child(hdr_accent)

	var hdr_lbl := Label.new()
	hdr_lbl.text = "M7 CIVIC & SEAT STRUCTURES — ALL 16 TYPES ACROSS ALL 6 BIOMES  (Forward+ Canonical game/ Stack · 1600×900)"
	hdr_lbl.position = Vector2(14, 7)
	hdr_lbl.size = Vector2(CAP_W - 28, 24)
	hdr_lbl.add_theme_font_size_override(&"font_size", 16)
	hdr_lbl.add_theme_color_override(&"font_color", Color("#f5ebd6"))
	hdr.add_child(hdr_lbl)

	# 4x4 grid of tiles with crisp native-resolution caption strips
	for i in mini(tile_textures.size(), COLS * ROWS):
		var col := i % COLS
		var row := i / COLS
		var tx := PAD + col * (TILE_W + PAD)
		var ty := HEADER_H + PAD + row * (TILE_H + PAD)

		var tr := TextureRect.new()
		tr.texture = tile_textures[i]
		tr.position = Vector2(tx, ty)
		tr.size = Vector2(TILE_W, TILE_H)
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		bg.add_child(tr)

		var item: Dictionary = SHOWCASE[i]
		var stype: StringName = item.type
		var biome: StringName = item.biome
		var is_dark := stype in M7StructureBuilder.DARK_TYPES
		var badge_col: Color = Color("#c84a48") if is_dark else BIOME_BADGE_COLORS.get(biome, Color("#d8a84a"))

		var strip_h := 26
		var strip := ColorRect.new()
		strip.color = Color(0.06, 0.07, 0.09, 0.86)
		strip.position = Vector2(tx, ty + TILE_H - strip_h)
		strip.size = Vector2(TILE_W, strip_h)
		bg.add_child(strip)

		var bar := ColorRect.new()
		bar.color = badge_col
		bar.position = Vector2(0, 0)
		bar.size = Vector2(4, strip_h)
		strip.add_child(bar)

		var t_lbl := Label.new()
		t_lbl.text = String(item.title)
		t_lbl.position = Vector2(9, 0)
		t_lbl.size = Vector2(180, strip_h)
		t_lbl.clip_text = true
		t_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t_lbl.add_theme_font_size_override(&"font_size", 12)
		t_lbl.add_theme_color_override(&"font_color", Color("#faf3e3"))
		strip.add_child(t_lbl)

		var b_lbl := Label.new()
		b_lbl.text = String(item.tag)
		b_lbl.position = Vector2(175, 0)
		b_lbl.size = Vector2(TILE_W - 183, strip_h)
		b_lbl.clip_text = true
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b_lbl.add_theme_font_size_override(&"font_size", 10)
		b_lbl.add_theme_color_override(&"font_color", badge_col.lightened(0.28))
		strip.add_child(b_lbl)

	for _f in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var sheet_img := svp.get_texture().get_image()
	sheet_img.convert(Image.FORMAT_RGB8)
	var out_path := _out_dir.path_join("m7_structures_sheet.png")
	sheet_img.save_png(out_path)
	print("SAVED %s (%dx%d)" % [out_path, sheet_img.get_width(), sheet_img.get_height()])
	svp.queue_free()
	await process_frame
